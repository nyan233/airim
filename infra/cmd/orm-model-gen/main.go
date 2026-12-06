package main

import (
	"bytes"
	"errors"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"github.com/nyan233/airim/infra/internal/ormgen"
	"github.com/nyan233/airim/infra/internal/protoutil"
)

func main() {
	output := flag.String("out", "", "write all selected models to this Go file")
	pkg := flag.String("package", "model", "generated Go package name")
	flag.Usage = func() {
		fmt.Fprintln(flag.CommandLine.Output(), "Usage: orm-model-gen [flags] [proto file or directory]")
		flag.PrintDefaults()
	}
	flag.Parse()
	if err := run(flag.Args(), *output, *pkg); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

type target struct {
	output string
	files  []string
}

func run(args []string, output, pkg string) error {
	if len(args) > 1 {
		return fmt.Errorf("expected at most one proto file or directory")
	}
	cwd, err := os.Getwd()
	if err != nil {
		return err
	}
	root, err := protoutil.FindRoot(cwd)
	if err != nil {
		return err
	}
	var input string
	if len(args) == 0 {
		input, err = protoutil.InferTarget(root, cwd)
	} else {
		input, err = filepath.Abs(args[0])
	}
	if err != nil {
		return err
	}
	files, err := protoutil.Files(root, input)
	if err != nil {
		return err
	}
	targets := []target{{output: output, files: files}}
	if output == "" {
		targets, err = defaultTargets(root, files)
		if err != nil {
			return err
		}
	}
	var sources []string
	for _, target := range targets {
		sources = append(sources, target.files...)
	}
	slices.Sort(sources)
	set, err := protoutil.Describe(root, slices.Compact(sources))
	if err != nil {
		return err
	}
	var updates []update
	for _, target := range targets {
		data, err := ormgen.Generate(set, target.files, pkg)
		if err != nil {
			return err
		}
		if target.output == "" {
			if len(data) > 0 {
				return fmt.Errorf("models outside a service directory require -out")
			}
			continue
		}
		next, err := planUpdate(target.output, data)
		if err != nil {
			return err
		}
		if next != nil {
			updates = append(updates, *next)
		}
	}
	for _, next := range updates {
		if err := next.write(); err != nil {
			return err
		}
	}
	return nil
}

func defaultTargets(root string, files []string) ([]target, error) {
	seen := make(map[string]bool)
	var targets []target
	var unowned []string
	for _, file := range files {
		pbDir, serviceDir := owner(file)
		if serviceDir == "" {
			unowned = append(unowned, file)
			continue
		}
		if seen[serviceDir] {
			continue
		}
		seen[serviceDir] = true
		// A model package is generated as a whole even when the caller selects
		// a single source file in that package.
		sources, err := protoutil.Files(root, filepath.Join(root, pbDir))
		if err != nil {
			return nil, err
		}
		targets = append(targets, target{
			output: filepath.Join(root, serviceDir, "client", "model", "model_gen.go"),
			files:  sources,
		})
	}
	if len(unowned) > 0 {
		targets = append(targets, target{files: unowned})
	}
	return targets, nil
}

func owner(file string) (pbDir, serviceDir string) {
	parts := strings.Split(file, "/")
	if len(parts) < 2 {
		return "", ""
	}
	if parts[0] == "infra" {
		if len(parts) < 3 {
			return "", ""
		}
		return filepath.Join("pb", "infra", parts[1]), filepath.Join("infra", "service", parts[1])
	}
	return filepath.Join("pb", parts[0]), filepath.Join("service", parts[0])
}

type update struct {
	path string
	data []byte
}

func planUpdate(path string, data []byte) (*update, error) {
	old, err := os.ReadFile(path)
	if errors.Is(err, os.ErrNotExist) {
		if len(data) == 0 {
			return nil, nil
		}
		return &update{path: path, data: data}, nil
	}
	if err != nil {
		return nil, err
	}
	if bytes.Equal(old, data) {
		return nil, nil
	}
	if !bytes.HasPrefix(old, []byte(ormgen.Header+"\n")) && !bytes.HasPrefix(old, []byte(ormgen.Header+"\r\n")) {
		return nil, fmt.Errorf("refusing to replace %s because it lacks the orm-model-gen marker", path)
	}
	return &update{path: path, data: data}, nil
}

func (u update) write() error {
	if len(u.data) == 0 {
		return os.Remove(u.path)
	}
	dir := filepath.Dir(u.path)
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	temp, err := os.CreateTemp(dir, ".orm-model-*.tmp")
	if err != nil {
		return err
	}
	defer os.Remove(temp.Name())
	_, err = temp.Write(u.data)
	if err := errors.Join(err, temp.Close()); err != nil {
		return err
	}
	return os.Rename(temp.Name(), u.path)
}
