package protoutil

import (
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"

	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/descriptorpb"
)

const RepositoryModule = "github.com/nyan233/airim"

func FindRoot(cwd string) (string, error) {
	for dir := cwd; ; dir = filepath.Dir(dir) {
		module, err := os.Stat(filepath.Join(dir, "infra", "go.mod"))
		if err == nil && module.Mode().IsRegular() && isDir(filepath.Join(dir, "pb")) {
			return dir, nil
		}
		if filepath.Dir(dir) == dir {
			return "", fmt.Errorf("cannot locate airim repository above %s", cwd)
		}
	}
}

func isDir(path string) bool {
	info, err := os.Stat(path)
	return err == nil && info.IsDir()
}

func InferTarget(root, cwd string) (string, error) {
	rel, err := filepath.Rel(root, cwd)
	if err != nil {
		return "", err
	}
	parts := strings.Split(filepath.ToSlash(rel), "/")
	switch {
	case rel == ".":
		return filepath.Join(root, "pb"), nil
	case parts[0] == "pb":
		return cwd, nil
	case parts[0] == "service" && len(parts) >= 2:
		return filepath.Join(root, "pb", parts[1]), nil
	case len(parts) >= 3 && parts[0] == "infra" && parts[1] == "service":
		return filepath.Join(root, "pb", "infra", parts[2]), nil
	default:
		return "", fmt.Errorf("cannot determine proto input for %s; specify a path in pb/", cwd)
	}
}

// Files returns input names relative to the public pb include directory.
func Files(root, target string) ([]string, error) {
	if !filepath.IsAbs(target) {
		target = filepath.Join(root, target)
	}
	target, err := filepath.EvalSymlinks(target)
	if err != nil {
		return nil, err
	}
	base := filepath.Join(root, "pb")
	rel, err := filepath.Rel(base, target)
	if err != nil || rel == ".." || strings.HasPrefix(rel, ".."+string(filepath.Separator)) {
		return nil, fmt.Errorf("proto input %s must be within %s", target, base)
	}
	var files []string
	err = filepath.WalkDir(target, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if entry.Type().IsRegular() && filepath.Ext(path) == ".proto" {
			name, err := filepath.Rel(base, path)
			if err != nil {
				return err
			}
			files = append(files, filepath.ToSlash(name))
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	if len(files) == 0 {
		return nil, fmt.Errorf("no .proto files under %s", target)
	}
	slices.Sort(files)
	return files, nil
}

func Describe(root string, files []string) (*descriptorpb.FileDescriptorSet, error) {
	dir, err := os.MkdirTemp("", "airim-descriptors-*")
	if err != nil {
		return nil, err
	}
	defer os.RemoveAll(dir)
	output := filepath.Join(dir, "descriptor.pb")
	if err := Protoc(root, append([]string{"--descriptor_set_out=" + output, "--include_imports", "--include_source_info"}, files...)...); err != nil {
		return nil, err
	}
	data, err := os.ReadFile(output)
	if err != nil {
		return nil, err
	}
	set := new(descriptorpb.FileDescriptorSet)
	if err := proto.Unmarshal(data, set); err != nil {
		return nil, fmt.Errorf("read protoc descriptors: %w", err)
	}
	return set, nil
}

func Protoc(root string, flags ...string) error {
	cmd := exec.Command("protoc", append([]string{"--proto_path=."}, flags...)...)
	cmd.Dir = filepath.Join(root, "pb")
	if output, err := cmd.CombinedOutput(); err != nil {
		return fmt.Errorf("protoc: %w\n%s", err, strings.TrimSpace(string(output)))
	}
	return nil
}
