package main

import (
	"context"
	"encoding/base64"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/rpc"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
	jsoncodec "github.com/nyan233/jjs-go"
)

func main() {
	rpc.Main("metakvctl", func(ctx context.Context) error {
		err := run(ctx, os.Args[1:], os.Stdout, os.Stderr)
		if errors.Is(err, flag.ErrHelp) || errors.Is(err, context.Canceled) {
			return nil
		}
		return err
	})
}

func run(ctx context.Context, args []string, out, stderr io.Writer) error {
	global := flag.NewFlagSet("metakvctl", flag.ContinueOnError)
	global.SetOutput(stderr)
	addr := global.String("addr", "", "metakv RPC address")
	global.Usage = func() {
		fmt.Fprintln(stderr, "Usage: metakvctl [-addr HOST:PORT] get KEY")
		fmt.Fprintln(stderr, "       metakvctl [-addr HOST:PORT] put [-version N] KEY VALUE")
		fmt.Fprintln(stderr, "       metakvctl [-addr HOST:PORT] delete [-version N] KEY")
		fmt.Fprintln(stderr, "       metakvctl [-addr HOST:PORT] watch [-after-version N] KEY")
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
	argCount := 1
	var version, after uint64
	switch command {
	case "get":
	case "put", "delete":
		flags.Uint64Var(&version, "version", 0, "required new version")
		if command == "put" {
			argCount = 2
		}
	case "watch":
		flags.Uint64Var(&after, "after-version", 0, "last processed version")
	default:
		return fmt.Errorf("unknown command %q", command)
	}
	flags.Usage = global.Usage
	if err := flags.Parse(global.Args()[1:]); err != nil {
		return err
	}
	if flags.NArg() != argCount || flags.Arg(0) == "" {
		global.Usage()
		return fmt.Errorf("invalid arguments for %s", command)
	}
	if *addr == "" {
		configured, err := rpc.Addr("metakv", "rpc")
		if err != nil {
			return err
		}
		*addr = configured
	}
	client := metakv.NewClient(*addr)
	key := flags.Arg(0)
	var requested *uint64
	flags.Visit(func(f *flag.Flag) {
		if f.Name == "version" {
			requested = &version
		}
	})

	switch command {
	case "get":
		result, err := client.Get(ctx, &pb.GetRequest{Key: key})
		if err != nil {
			return err
		}
		return printJSON(out, struct {
			Exists  bool   `json:"exists"`
			Version uint64 `json:"version"`
			jsonValue
		}{result.Exists, result.Version, printableValue(result.Exists, result.Value)})
	case "put":
		result, err := client.Put(ctx, &pb.PutRequest{Key: key, Version: requested, Value: []byte(flags.Arg(1))})
		return printWrite(out, result, err)
	case "delete":
		result, err := client.Delete(ctx, &pb.DeleteRequest{Key: key, Version: requested})
		return printWrite(out, result, err)
	case "watch":
		return client.Subscribe(ctx, key, after, func(event *pb.Event) error {
			return printJSON(out, struct {
				Version uint64 `json:"version"`
				Deleted bool   `json:"deleted"`
				jsonValue
			}{event.Version, event.Deleted, printableValue(!event.Deleted, event.Value)})
		})
	}
	return fmt.Errorf("unknown command %q", command)
}

type jsonValue struct {
	Value    *string `json:"value"`
	Encoding string  `json:"encoding,omitempty"`
}

func printableValue(exists bool, value []byte) jsonValue {
	if !exists {
		return jsonValue{}
	}
	if utf8.Valid(value) {
		text := string(value)
		return jsonValue{Value: &text}
	}
	text := base64.StdEncoding.EncodeToString(value)
	return jsonValue{Value: &text, Encoding: "base64"}
}

func printWrite(out io.Writer, result *pb.WriteResponse, err error) error {
	if err != nil {
		return err
	}
	if result.Conflict {
		return fmt.Errorf("version conflict: current version is %d", result.Version)
	}
	return printJSON(out, result)
}

func printJSON(w io.Writer, value any) error {
	data, err := jsoncodec.Marshal(value)
	if err != nil {
		return err
	}
	_, err = w.Write(append(data, '\n'))
	return err
}
