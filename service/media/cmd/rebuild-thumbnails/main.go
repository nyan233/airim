package main

import (
	"flag"
	"os"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/media"
)

func main() {
	var batch media.ThumbnailBatch
	flag.StringVar(&batch.ID, "id", "", "select a single image file ID")
	flag.StringVar(&batch.After, "after", "", "start after this file ID (exclusive)")
	flag.IntVar(&batch.Limit, "limit", 32, "maximum images in this batch (1-256)")
	flag.BoolVar(&batch.Apply, "apply", false, "rebuild thumbnails instead of listing candidates")
	flag.Parse()
	flag.Visit(func(f *flag.Flag) {
		if (f.Name == "id" || f.Name == "after") && f.Value.String() == "" {
			flag.Usage()
			os.Exit(2)
		}
	})
	if flag.NArg() != 0 {
		flag.Usage()
		os.Exit(2)
	}
	rpc.Main(media.ServiceName, batch.Run)
}
