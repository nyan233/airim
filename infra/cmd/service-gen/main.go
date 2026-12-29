package main

import (
	"cmp"
	"errors"
	"fmt"
	"go/token"
	"io/fs"
	"os"
	"path"
	"path/filepath"
	"slices"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/internal/ormgen"
	"github.com/nyan233/airim/infra/internal/protoutil"
	"github.com/nyan233/airim/infra/pb/options"
	"google.golang.org/protobuf/compiler/protogen"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/descriptorpb"
	"google.golang.org/protobuf/types/pluginpb"
)

const (
	module = protoutil.RepositoryModule
	infra  = module + "/infra"
)

type serviceDefinition struct {
	name        string
	protoFile   string
	dir         string // Repository relative, slash separated.
	packageName string
	isInfra     bool
	mapErrors   bool
	kind        options.ServiceKind
	methods     []method
}

type method struct {
	name           string
	location       string
	implFile       string
	input          goType
	output         goType
	visibility     options.MethodVisibility
	credential     string
	allowAnonymous bool
	rawHTTP        bool
	serverStream   bool
	rate           uint32
	burst          uint32
}

type goType struct {
	name        string
	importPath  string
	packageName string
}

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "service-gen:", err)
		os.Exit(1)
	}
}

func run(args []string) error {
	if len(args) > 1 {
		return errors.New("usage: service-gen [proto-file-or-directory]")
	}
	cwd, err := os.Getwd()
	if err != nil {
		return err
	}
	root, err := protoutil.FindRoot(cwd)
	if err != nil {
		return err
	}
	var target string
	if len(args) == 1 {
		target, err = filepath.Abs(args[0])
	} else {
		target, err = protoutil.InferTarget(root, cwd)
	}
	if err != nil {
		return err
	}
	files, err := protoutil.Files(root, target)
	if err != nil {
		return err
	}
	unlock, err := lockRepository(root)
	if err != nil {
		return err
	}
	defer unlock()
	return generate(root, files)
}

func lockRepository(root string) (func(), error) {
	path := filepath.Join(root, ".airim-service-gen.lock")
	deadline := time.Now().Add(30 * time.Second)
	for {
		file, err := os.OpenFile(path, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0600)
		if err == nil {
			fmt.Fprintln(file, os.Getpid())
			file.Close()
			return func() { _ = os.Remove(path) }, nil
		}
		if !errors.Is(err, fs.ErrExist) {
			return nil, err
		}
		if time.Now().After(deadline) {
			return nil, fmt.Errorf("timed out waiting for %s; remove it if its owning process has exited", path)
		}
		time.Sleep(100 * time.Millisecond)
	}
}

func generate(root string, files []string) error {
	// Client bindings are generated against the client-only schema by
	// client/web/scripts/build-core.mjs, even for a full pb/ rebuild.
	files = slices.DeleteFunc(slices.Clone(files), func(name string) bool {
		return strings.HasPrefix(name, "client/")
	})
	if len(files) == 0 {
		return errors.New("use node client/web/scripts/build-core.mjs go for pb/client")
	}
	set, err := protoutil.Describe(root, files)
	if err != nil {
		return err
	}
	goFiles, mappings := goPackageMappings(root, set)
	plugin, err := (protogen.Options{}).New(&pluginpb.CodeGeneratorRequest{
		FileToGenerate: goFiles,
		ProtoFile:      set.File,
		Parameter:      proto.String(strings.Join(mappings, ",")),
	})
	if err != nil {
		return err
	}
	definitions, err := identifyServices(plugin, files)
	if err != nil {
		return err
	}
	plan := newWritePlan(root)
	if err := planRegistry(plan, definitions); err != nil {
		return err
	}
	packages := make(map[string]string)
	for _, file := range plugin.Files {
		packages[string(file.GoImportPath)] = string(file.GoPackageName)
	}
	for _, def := range definitions {
		if err := planService(plan, def, packages, localDependencies(plugin, def)); err != nil {
			return err
		}
	}
	if err := planModels(plan, root, files, set, definitions); err != nil {
		return err
	}
	if err := planGoFiles(plan, root, goFiles, mappings); err != nil {
		return err
	}
	return plan.apply()
}

func goPackageMappings(root string, set *descriptorpb.FileDescriptorSet) ([]string, []string) {
	var files, mappings []string
	serviceDirs := make(map[string]string)
	for _, file := range set.File {
		if len(file.Service) == 1 {
			dir, _ := serviceDir(file.GetName(), file.Service[0].GetName())
			protoDir := path.Dir(file.GetName())
			if previous, exists := serviceDirs[protoDir]; exists && previous != dir {
				serviceDirs[protoDir] = ""
			} else {
				serviceDirs[protoDir] = dir
			}
		}
	}
	for _, file := range set.File {
		name := file.GetName()
		if _, err := os.Stat(filepath.Join(root, "pb", filepath.FromSlash(name))); err != nil {
			continue // An include supplied by protoc, such as descriptor.proto.
		}
		files = append(files, name)
		if file.GetOptions().GetGoPackage() != "" {
			continue
		}
		dir := path.Dir(name)
		service := serviceDirs[dir]
		if len(file.Service) == 1 {
			service, _ = serviceDir(name, file.Service[0].GetName())
		}
		if service != "" {
			mappings = append(mappings, "M"+name+"="+module+"/"+service+"/client/pb;pb")
		} else {
			mappings = append(mappings, "M"+name+"="+infra+"/"+path.Join("pb", dir))
		}
	}
	return files, mappings
}

func serviceDir(protoFile, serviceName string) (string, bool) {
	if strings.HasPrefix(protoFile, "infra/") {
		return path.Join("infra", "service", serviceName), true
	}
	return path.Join("service", serviceName), false
}

func identifyServices(plugin *protogen.Plugin, selected []string) ([]serviceDefinition, error) {
	owners := make(map[string]string)
	var definitions []serviceDefinition
	for _, file := range plugin.Files {
		name := file.Proto.GetName()
		if !file.Generate || len(file.Services) == 0 {
			continue
		}
		if len(file.Services) > 1 {
			return nil, fmt.Errorf("pb/%s declares %d services; at most one is permitted", name, len(file.Services))
		}
		s := file.Services[0]
		service := string(s.Desc.Name())
		if previous, ok := owners[service]; ok {
			return nil, fmt.Errorf("service %q declared in both pb/%s and pb/%s", service, previous, name)
		}
		owners[service] = name
		if !slices.Contains(selected, name) {
			continue
		}
		dir, isInfra := serviceDir(name, service)
		pkg := strings.ToLower(service)
		if isInfra {
			pkg = "main"
		} else if !token.IsIdentifier(pkg) || pkg == "main" || pkg == "_" {
			pkg = "service_" + pkg
		}
		def := serviceDefinition{name: service, protoFile: name, dir: dir, packageName: pkg, isInfra: isInfra}
		opts, _ := s.Desc.Options().(*descriptorpb.ServiceOptions)
		def.mapErrors = proto.GetExtension(opts, options.E_MapStatusErrors).(bool)
		def.kind = proto.GetExtension(opts, options.E_ServiceKind).(options.ServiceKind)
		switch def.kind {
		case options.ServiceKind_SERVICE_KIND_INFRA, options.ServiceKind_SERVICE_KIND_BIZ:
		default:
			return nil, fmt.Errorf("pb/%s: service %q must declare a valid airim.service_kind", name, service)
		}
		defaultRate := cmp.Or(proto.GetExtension(opts, options.E_DefaultRatePerSecond).(uint32), uint32(100))
		names := make(map[string]string)
		for _, m := range s.Methods {
			location := file.Desc.SourceLocations().ByDescriptor(m.Desc)
			where := fmt.Sprintf("pb/%s:%d:%d (%s)", name, location.StartLine+1, location.StartColumn+1, m.Desc.FullName())
			if m.Desc.IsStreamingClient() {
				return nil, fmt.Errorf("%s: client streaming is not supported", where)
			}
			if !token.IsExported(m.GoName) {
				return nil, fmt.Errorf("%s: Go method name %q must be exported", where, m.GoName)
			}
			if previous, ok := names[m.GoName]; ok {
				return nil, fmt.Errorf("%s and %s both map to Go method %s", previous, where, m.GoName)
			}
			names[m.GoName] = where
			methodOpts, _ := m.Desc.Options().(*descriptorpb.MethodOptions)
			impl := "server.go"
			if proto.HasExtension(methodOpts, options.E_ImplFile) {
				impl = proto.GetExtension(methodOpts, options.E_ImplFile).(string)
			}
			if !validImplFile(impl) {
				return nil, fmt.Errorf("%s: impl_file %q must name a Go source file in the service package", where, impl)
			}
			visibility := proto.GetExtension(methodOpts, options.E_Visibility).(options.MethodVisibility)
			switch visibility {
			case options.MethodVisibility_METHOD_VISIBILITY_INTERNAL:
			case options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL:
				if def.kind == options.ServiceKind_SERVICE_KIND_INFRA {
					return nil, fmt.Errorf("%s: infrastructure service methods must be internal", where)
				}
			default:
				return nil, fmt.Errorf("%s: method must declare a valid airim.visibility", where)
			}
			if m.Desc.IsStreamingServer() {
				if visibility != options.MethodVisibility_METHOD_VISIBILITY_INTERNAL {
					return nil, fmt.Errorf("%s: server streams must be internal", where)
				}
				if def.mapErrors {
					return nil, fmt.Errorf("%s: airim.map_status_errors requires unary responses", where)
				}
			}
			rawHTTP := proto.GetExtension(methodOpts, options.E_RawHttp).(bool)
			rawIn := m.Input.Desc.FullName() == "airim.common.RawReq"
			rawOut := m.Output.Desc.FullName() == "airim.common.RawRsp"
			if rawHTTP && (def.kind != options.ServiceKind_SERVICE_KIND_BIZ || visibility != options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL || !rawIn || !rawOut) {
				return nil, fmt.Errorf("%s: airim.raw_http requires an external business method with airim.common.RawReq and airim.common.RawRsp", where)
			}
			if !rawHTTP && (rawIn || rawOut) {
				return nil, fmt.Errorf("%s: raw HTTP messages require airim.raw_http", where)
			}
			anonymous := proto.GetExtension(methodOpts, options.E_AllowAnonymous).(bool)
			credential := proto.GetExtension(methodOpts, options.E_Credential).(string)
			if anonymous && visibility != options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL {
				return nil, fmt.Errorf("%s: airim.allow_anonymous requires an external business method", where)
			}
			if credential != "" && (credential == "anonymous") != anonymous {
				return nil, fmt.Errorf("%s: credential domain conflicts with airim.allow_anonymous", where)
			}
			rate := cmp.Or(proto.GetExtension(methodOpts, options.E_RatePerSecond).(uint32), defaultRate)
			burst := cmp.Or(proto.GetExtension(methodOpts, options.E_Burst).(uint32), rate)
			def.methods = append(def.methods, method{
				name: m.GoName, location: where, implFile: impl,
				input: typeOf(plugin, m.Input), output: typeOf(plugin, m.Output),
				serverStream: m.Desc.IsStreamingServer(),
				credential:   credential, allowAnonymous: anonymous, rawHTTP: rawHTTP, visibility: visibility, rate: rate, burst: burst,
			})
		}
		definitions = append(definitions, def)
	}
	return definitions, nil
}

func typeOf(plugin *protogen.Plugin, msg *protogen.Message) goType {
	file := plugin.FilesByPath[msg.Desc.ParentFile().Path()]
	return goType{msg.GoIdent.GoName, string(msg.GoIdent.GoImportPath), string(file.GoPackageName)}
}

func validImplFile(name string) bool {
	return strings.HasSuffix(name, ".go") && !strings.HasSuffix(name, "_test.go") &&
		!strings.HasPrefix(name, ".") && !strings.HasPrefix(name, "_") &&
		!strings.ContainsAny(name, `/\:*?"<>|`) && name != "registration_gen.go"
}

func planGoFiles(plan *writePlan, root string, files, mappings []string) error {
	tmp, err := os.MkdirTemp("", "airim-protobuf-*")
	if err != nil {
		return err
	}
	defer os.RemoveAll(tmp)
	args := []string{"--go_out=" + tmp, "--go_opt=module=" + module}
	for _, mapping := range mappings {
		args = append(args, "--go_opt="+mapping)
	}
	if err := protoutil.Protoc(root, append(args, files...)...); err != nil {
		return err
	}
	dirs := make(map[string]bool)
	err = filepath.WalkDir(tmp, func(filename string, entry fs.DirEntry, err error) error {
		if err != nil || entry.IsDir() {
			return err
		}
		data, err := os.ReadFile(filename)
		if err != nil {
			return err
		}
		relative, err := filepath.Rel(tmp, filename)
		if err != nil {
			return err
		}
		name := filepath.ToSlash(relative)
		dirs[path.Dir(name)] = true
		return plan.generated(name, data, "// Code generated by protoc-gen-go. DO NOT EDIT.")
	})
	if err != nil {
		return err
	}
	for dir := range dirs {
		if err := plan.removeStalePB(dir); err != nil {
			return err
		}
	}
	return nil
}

func planModels(plan *writePlan, root string, selected []string, set *descriptorpb.FileDescriptorSet, services []serviceDefinition) error {
	byProtoDir := make(map[string]string)
	for _, def := range services {
		byProtoDir[path.Dir(def.protoFile)] = def.dir
	}
	// Describe the entire service model folder to keep sibling model files when the input was a single service proto.
	for protoDir, service := range byProtoDir {
		files, err := protoutil.Files(root, filepath.Join("pb", filepath.FromSlash(protoDir)))
		if err != nil {
			return err
		}
		modelSet := set
		for _, file := range files {
			if !slices.Contains(selected, file) {
				modelSet, err = protoutil.Describe(root, files)
				if err != nil {
					return err
				}
				break
			}
		}
		data, err := ormgen.Generate(modelSet, files, "model")
		if err != nil {
			return err
		}
		if err := plan.generated(path.Join(service, "client/model/model_gen.go"), data, ormgen.Header); err != nil {
			return err
		}
	}
	return nil
}
