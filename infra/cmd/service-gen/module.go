package main

import (
	"fmt"
	"os/exec"
	"path"
	"slices"
	"strings"

	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/compiler/protogen"
)

func localDependencies(plugin *protogen.Plugin, service serviceDefinition) []string {
	if service.isInfra {
		return nil
	}
	serviceModule := module + "/" + service.dir
	visited := make(map[string]bool)
	dependencies := make(map[string]bool)
	var collect func(*protogen.File)
	collect = func(file *protogen.File) {
		name := file.Proto.GetName()
		if visited[name] {
			return
		}
		visited[name] = true
		importPath := string(file.GoImportPath)
		if other, ok := strings.CutPrefix(importPath, module+"/service/"); ok {
			serviceName, _, _ := strings.Cut(other, "/")
			otherModule := module + "/service/" + serviceName
			if otherModule != serviceModule {
				dependencies[otherModule] = true
			}
		}
		for _, dependency := range file.Proto.Dependency {
			collect(plugin.FilesByPath[dependency])
		}
	}
	for _, file := range plugin.Files {
		importPath := string(file.GoImportPath)
		if file.Proto.GetName() == service.protoFile || importPath == serviceModule || strings.HasPrefix(importPath, serviceModule+"/") {
			collect(file)
		}
	}
	modules := make([]string, 0, len(dependencies))
	for dependency := range dependencies {
		modules = append(modules, dependency)
	}
	slices.Sort(modules)
	return modules
}

func planBusinessModule(plan *writePlan, service serviceDefinition, dependencies []string) error {
	modPath := path.Join(service.dir, "go.mod")
	if existing, err := plan.read(modPath); err != nil || existing != nil {
		return err
	}
	cmd := exec.Command("go", "mod", "edit", "-json", plan.filename("infra/go.mod"))
	data, err := cmd.Output()
	if err != nil {
		return fmt.Errorf("read infra/go.mod using go mod edit: %w", err)
	}
	var settings struct {
		Go        string
		Toolchain string
		Require   []struct {
			Path    string
			Version string
		}
	}
	if err := jjs.Unmarshal(data, &settings); err != nil {
		return fmt.Errorf("decode infra/go.mod settings: %w", err)
	}
	var mod strings.Builder
	fmt.Fprintf(&mod, "module %s/%s\n\ngo %s\n", module, service.dir, settings.Go)
	if settings.Toolchain != "" {
		fmt.Fprintf(&mod, "\ntoolchain %s\n", settings.Toolchain)
	}
	local := append([]string{infra}, dependencies...)
	fmt.Fprintln(&mod, "\nrequire (")
	for _, dep := range local {
		fmt.Fprintf(&mod, "\t%s v0.0.0\n", dep)
	}
	for _, dep := range settings.Require {
		fmt.Fprintf(&mod, "\t%s %s", dep.Path, dep.Version)
		if dep.Path != "google.golang.org/protobuf" && dep.Path != "github.com/nyan233/littlerpc" {
			fmt.Fprint(&mod, " // indirect")
		}
		fmt.Fprintln(&mod)
	}
	fmt.Fprintln(&mod, ")\n\nreplace (")
	for _, dep := range local {
		fmt.Fprintf(&mod, "\t%s => ../../%s\n", dep, strings.TrimPrefix(dep, module+"/"))
	}
	fmt.Fprintln(&mod, ")")
	if err := plan.add(modPath, []byte(mod.String())); err != nil {
		return err
	}
	sums, err := plan.read("infra/go.sum")
	if err != nil || sums == nil {
		return err
	}
	return plan.create(path.Join(service.dir, "go.sum"), sums)
}
