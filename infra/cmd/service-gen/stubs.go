package main

import (
	"bytes"
	"errors"
	"fmt"
	"go/ast"
	"go/format"
	"go/parser"
	"go/token"
	"io/fs"
	"os"
	"path"
	"strconv"
	"strings"
)

type sourceFile struct {
	name string
	data []byte
	ast  *ast.File
}

type declaration struct {
	file     *sourceFile
	funcDecl *ast.FuncDecl
}

func planStubs(plan *writePlan, service serviceDefinition, packages map[string]string) error {
	fset := token.NewFileSet()
	files := make(map[string]*sourceFile)
	methods := make(map[string]declaration)
	names := make(map[string]bool)
	entries, err := os.ReadDir(plan.filename(service.dir))
	if err != nil && !errors.Is(err, fs.ErrNotExist) {
		return err
	}
	for _, entry := range entries {
		name := entry.Name()
		if entry.IsDir() || !validImplFile(name) {
			continue
		}
		relative := path.Join(service.dir, name)
		data, err := plan.read(relative)
		if err != nil {
			return err
		}
		file, err := parser.ParseFile(fset, relative, data, parser.ParseComments|parser.SkipObjectResolution)
		if err != nil {
			return err
		}
		if file.Name.Name != service.packageName {
			return fmt.Errorf("%s uses package %s; expected %s", relative, file.Name.Name, service.packageName)
		}
		source := &sourceFile{name: relative, data: data, ast: file}
		files[name] = source
		for _, decl := range file.Decls {
			switch decl := decl.(type) {
			case *ast.FuncDecl:
				if decl.Recv == nil {
					names[decl.Name.Name] = true
				} else if isServerReceiver(decl) {
					if previous, ok := methods[decl.Name.Name]; ok {
						return fmt.Errorf("Server.%s declared at both %v and %v", decl.Name.Name, fset.Position(previous.funcDecl.Pos()), fset.Position(decl.Pos()))
					}
					methods[decl.Name.Name] = declaration{source, decl}
				}
			case *ast.GenDecl:
				for _, spec := range decl.Specs {
					switch spec := spec.(type) {
					case *ast.TypeSpec:
						names[spec.Name.Name] = true
					case *ast.ValueSpec:
						for _, name := range spec.Names {
							names[name.Name] = true
						}
					}
				}
			}
		}
	}

	missing := map[string][]method{"server.go": nil}
	for _, m := range service.methods {
		if existing, ok := methods[m.name]; ok {
			if !matchingSignature(existing, m, packages) {
				if m.serverStream {
					return fmt.Errorf("%s conflicts with Server.%s at %v; expected func(context.Context, *%s.%s, func(*%s.%s) error) error",
						m.location, m.name, fset.Position(existing.funcDecl.Pos()), m.input.packageName, m.input.name, m.output.packageName, m.output.name)
				}
				return fmt.Errorf("%s conflicts with Server.%s at %v; expected func(context.Context, *%s.%s) (*%s.%s, error)",
					m.location, m.name, fset.Position(existing.funcDecl.Pos()), m.input.packageName, m.input.name, m.output.packageName, m.output.name)
			}
			continue
		}
		missing[m.implFile] = append(missing[m.implFile], m)
	}
	for name, methods := range missing {
		file, exists := files[name]
		serverType := name == "server.go" && !names["Server"]
		if exists && !serverType && len(methods) == 0 {
			continue
		}
		if !exists {
			file = &sourceFile{name: path.Join(service.dir, name), data: []byte("package " + service.packageName + "\n")}
		} else if ast.IsGenerated(file.ast) {
			return fmt.Errorf("cannot append to generated file %s", file.name)
		}
		if err := appendStubs(plan, fset, file, names, packages, serverType, methods); err != nil {
			return err
		}
	}
	return nil
}

func isServerReceiver(decl *ast.FuncDecl) bool {
	if len(decl.Recv.List) != 1 {
		return false
	}
	return exprName(dereference(decl.Recv.List[0].Type)) == "Server"
}

func dereference(expr ast.Expr) ast.Expr {
	if ptr, ok := expr.(*ast.StarExpr); ok {
		return ptr.X
	}
	return expr
}

func exprName(expr ast.Expr) string {
	if name, ok := expr.(*ast.Ident); ok {
		return name.Name
	}
	return ""
}

func matchingSignature(decl declaration, m method, packages map[string]string) bool {
	aliases := importAliases(decl.file.ast, packages)
	params := flattenFields(decl.funcDecl.Type.Params)
	results := flattenFields(decl.funcDecl.Type.Results)
	if len(params) < 2 || !matchesType(params[0], goType{"Context", "context", "context"}, aliases) ||
		!matchesPointer(params[1], m.input, aliases) {
		return false
	}
	if !m.serverStream {
		return len(params) == 2 && len(results) == 2 &&
			matchesPointer(results[0], m.output, aliases) && exprName(results[1]) == "error"
	}
	if len(params) != 3 || len(results) != 1 || exprName(results[0]) != "error" {
		return false
	}
	send, ok := params[2].(*ast.FuncType)
	if !ok {
		return false
	}
	in, out := flattenFields(send.Params), flattenFields(send.Results)
	return len(in) == 1 && matchesPointer(in[0], m.output, aliases) && len(out) == 1 && exprName(out[0]) == "error"
}

func importAliases(file *ast.File, packages map[string]string) map[string]string {
	aliases := make(map[string]string)
	if file == nil {
		return aliases
	}
	for _, spec := range file.Imports {
		importPath, _ := strconv.Unquote(spec.Path.Value)
		alias := packages[importPath]
		if spec.Name != nil {
			alias = spec.Name.Name
		} else if alias == "" {
			alias = path.Base(importPath)
		}
		aliases[importPath] = alias
	}
	return aliases
}

func flattenFields(fields *ast.FieldList) []ast.Expr {
	var types []ast.Expr
	if fields != nil {
		for _, field := range fields.List {
			for range max(len(field.Names), 1) {
				types = append(types, field.Type)
			}
		}
	}
	return types
}

func matchesPointer(expr ast.Expr, typ goType, aliases map[string]string) bool {
	ptr, ok := expr.(*ast.StarExpr)
	return ok && matchesType(ptr.X, typ, aliases)
}

func matchesType(expr ast.Expr, typ goType, aliases map[string]string) bool {
	alias := aliases[typ.importPath]
	if alias == "." {
		return exprName(expr) == typ.name
	}
	selector, ok := expr.(*ast.SelectorExpr)
	return ok && alias != "" && exprName(selector.X) == alias && selector.Sel.Name == typ.name
}

func appendStubs(plan *writePlan, fset *token.FileSet, file *sourceFile, names map[string]bool, packages map[string]string, serverType bool, methods []method) error {
	imports := newImports()
	for name := range names {
		imports.used[name] = true
	}
	for importPath, alias := range importAliases(file.ast, packages) {
		imports.aliases[importPath] = alias
		imports.used[alias] = true
	}
	var body bytes.Buffer
	if serverType {
		body.WriteString("// Server implements the service RPC methods.\ntype Server struct{}\n")
	}
	for _, m := range methods {
		ctx, err := stubType(imports, goType{"Context", "context", "context"})
		if err != nil {
			return fmt.Errorf("%s: %w", file.name, err)
		}
		input, err := stubType(imports, m.input)
		if err != nil {
			return fmt.Errorf("%s: %w", file.name, err)
		}
		output, err := stubType(imports, m.output)
		if err != nil {
			return fmt.Errorf("%s: %w", file.name, err)
		}
		if m.serverStream {
			fmt.Fprintf(&body, "\nfunc (s *Server) %s(ctx %s, req *%s, send func(*%s) error) error {\n\treturn ErrUnimplemented\n}\n", m.name, ctx, input, output)
		} else {
			fmt.Fprintf(&body, "\nfunc (s *Server) %s(ctx %s, req *%s) (*%s, error) {\n\treturn nil, ErrUnimplemented\n}\n", m.name, ctx, input, output)
		}
	}
	data := file.data
	if block := imports.block(); block != "" {
		insert := importInsertion(fset, file)
		var amended bytes.Buffer
		amended.Write(data[:insert])
		amended.WriteString("\n\n")
		amended.WriteString(block)
		amended.Write(data[insert:])
		data = amended.Bytes()
	}
	if body.Len() > 0 {
		fragment, err := format.Source(body.Bytes())
		if err != nil {
			return fmt.Errorf("format new stubs for %s: %w", file.name, err)
		}
		data = append([]byte(nil), data...)
		if !bytes.HasSuffix(data, []byte("\n")) {
			data = append(data, '\n')
		}
		if !bytes.HasSuffix(data, []byte("\n\n")) && !bytes.HasSuffix(data, []byte("\r\n\r\n")) {
			data = append(data, '\n')
		}
		data = append(data, bytes.TrimLeft(fragment, "\n")...)
	}
	if _, err := parser.ParseFile(token.NewFileSet(), file.name, data, parser.SkipObjectResolution); err != nil {
		return err
	}
	return plan.add(file.name, data)
}

func stubType(imports *importSet, typ goType) (string, error) {
	switch alias := imports.use(typ.importPath, typ.packageName); alias {
	case "_":
		return "", fmt.Errorf("blank import %q cannot be used by a new stub", typ.importPath)
	case ".":
		return typ.name, nil
	default:
		return alias + "." + typ.name, nil
	}
}

func importInsertion(fset *token.FileSet, file *sourceFile) int {
	if file.ast == nil {
		return len(bytes.TrimRight(file.data, "\r\n"))
	}
	end := file.ast.Name.End()
	for _, decl := range file.ast.Decls {
		imports, ok := decl.(*ast.GenDecl)
		if !ok || imports.Tok != token.IMPORT {
			break
		}
		end = decl.End()
	}
	insert := fset.Position(end).Offset
	if newline := bytes.IndexByte(file.data[insert:], '\n'); newline >= 0 {
		rest := strings.TrimSpace(string(file.data[insert : insert+newline]))
		if rest == "" || strings.HasPrefix(rest, "//") {
			insert += newline
		}
	}
	return insert
}
