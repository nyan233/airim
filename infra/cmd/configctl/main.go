package main

import (
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"math"
	"os"
	"strings"

	"github.com/nyan233/airim/infra/config"
	"github.com/nyan233/airim/infra/rpc"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

func main() {
	rpc.Main("configctl", func(ctx context.Context) error {
		err := run(ctx, os.Args[1:], os.Stdin, os.Stdout, os.Stderr)
		if errors.Is(err, flag.ErrHelp) {
			return nil
		}
		return err
	})
}

func run(ctx context.Context, args []string, in io.Reader, out, stderr io.Writer) error {
	global := flag.NewFlagSet("configctl", flag.ContinueOnError)
	global.SetOutput(stderr)
	addr := global.String("addr", "", "metakv RPC address; empty uses the configured metakv address")
	global.Usage = func() {
		fmt.Fprintln(stderr, "Usage: configctl [-addr HOST:PORT] get SERVICE/NAME")
		fmt.Fprintln(stderr, "       configctl [-addr HOST:PORT] put [-expected-version N] SERVICE/NAME FILE|-")
		fmt.Fprintln(stderr, "       configctl [-addr HOST:PORT] delete [-expected-version N] SERVICE/NAME")
	}
	if err := global.Parse(args); err != nil {
		return err
	}
	if global.NArg() == 0 {
		global.Usage()
		return errors.New("command is required")
	}
	command := global.Arg(0)
	flags := flag.NewFlagSet(command, flag.ContinueOnError)
	flags.SetOutput(stderr)
	flags.Usage = global.Usage
	var expected uint64
	argCount := 1
	switch command {
	case "get":
	case "put", "delete":
		flags.Uint64Var(&expected, "expected-version", 0, "current version observed by the operator")
		if command == "put" {
			argCount = 2
		}
	default:
		return fmt.Errorf("unknown command %q", command)
	}
	if err := flags.Parse(global.Args()[1:]); err != nil {
		return err
	}
	if flags.NArg() != argCount {
		global.Usage()
		return fmt.Errorf("invalid arguments for %s", command)
	}
	key := flags.Arg(0)
	serviceName, name, ok := strings.Cut(key, "/")
	if !ok {
		return errors.New("config key must use SERVICE/NAME")
	}
	path, err := config.JSONConfigPath(serviceName, name)
	if err != nil {
		return err
	}
	client := metakv.NewClient(*addr)
	if command == "get" {
		result, err := client.Get(ctx, &pb.GetRequest{Key: path})
		if err != nil {
			return err
		}
		var value json.RawMessage
		if result.Exists {
			if err := config.ValidateJSON(result.Value); err != nil {
				return fmt.Errorf("config %q at version %d: %w", key, result.Version, err)
			}
			value = result.Value
		}
		return printJSON(out, struct {
			Key     string          `json:"key"`
			Exists  bool            `json:"exists"`
			Version uint64          `json:"version"`
			Value   json.RawMessage `json:"value"`
		}{key, result.Exists, result.Version, value})
	}

	var data []byte
	if command == "put" {
		data, err = readDocument(flags.Arg(1), in)
		if err != nil {
			return err
		}
	}
	explicitVersion := false
	flags.Visit(func(f *flag.Flag) {
		explicitVersion = explicitVersion || f.Name == "expected-version"
	})
	if !explicitVersion {
		current, err := client.Get(ctx, &pb.GetRequest{Key: path})
		if err != nil {
			return err
		}
		if command == "delete" && !current.Exists {
			return fmt.Errorf("config %q does not exist (version %d)", key, current.Version)
		}
		expected = current.Version
	}
	if expected == math.MaxUint64 {
		return errors.New("config version exhausted")
	}
	next := expected + 1
	var result *pb.WriteResponse
	if command == "put" {
		result, err = client.Put(ctx, &pb.PutRequest{Key: path, Value: data, Version: &next})
	} else {
		result, err = client.Delete(ctx, &pb.DeleteRequest{Key: path, Version: &next})
	}
	if err != nil {
		return err
	}
	if result.Conflict {
		return fmt.Errorf("config %q version conflict: expected %d, current %d", key, expected, result.Version)
	}
	return printJSON(out, struct {
		Key     string `json:"key"`
		Version uint64 `json:"version"`
	}{key, result.Version})
}

func readDocument(path string, in io.Reader) ([]byte, error) {
	if path != "-" {
		file, err := os.Open(path)
		if err != nil {
			return nil, err
		}
		defer file.Close()
		in = file
	}
	data, err := io.ReadAll(io.LimitReader(in, config.MaxDocumentBytes+1))
	if err != nil {
		return nil, err
	}
	if err := config.ValidateJSON(data); err != nil {
		return nil, err
	}
	return data, nil
}

func printJSON(w io.Writer, value any) error {
	data, err := jjs.Marshal(value)
	if err != nil {
		return err
	}
	_, err = w.Write(append(data, '\n'))
	return err
}
