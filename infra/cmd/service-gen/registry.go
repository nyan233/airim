package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"math/rand/v2"

	"github.com/nyan233/airim/infra/rpc"
	jjs "github.com/nyan233/jjs-go"
)

const registryFile = "services.json"

func planRegistry(plan *writePlan, definitions []serviceDefinition) error {
	if len(definitions) == 0 {
		return nil
	}
	data, err := plan.read(registryFile)
	if err != nil {
		return err
	}
	var entries []rpc.Service
	if data != nil {
		if !bytes.HasPrefix(bytes.TrimSpace(data), []byte("[")) || !json.Valid(data) {
			return fmt.Errorf("%s must contain a JSON array of service entries", registryFile)
		}
		if err := jjs.Unmarshal(data, &entries); err != nil {
			return fmt.Errorf("%s: %w", registryFile, err)
		}
		if err := rpc.ValidateServices(entries); err != nil {
			return fmt.Errorf("%s: %w", registryFile, err)
		}
	}
	used := make(map[int]bool)
	indexes := make(map[string]int)
	registered := make(map[string]bool)
	for i, entry := range entries {
		indexes[entry.Service] = i
		for _, port := range entry.Ports {
			used[port.Port] = true
			if port.Kind == "rpc" {
				registered[entry.Service] = true
			}
		}
	}
	var missing []string
	for _, def := range definitions {
		if !registered[def.name] {
			missing = append(missing, def.name)
		}
	}
	if len(missing) == 0 {
		return nil
	}
	var available []int
	for port := 5000; port <= 20000; port++ {
		if !used[port] {
			available = append(available, port)
		}
	}
	if len(missing) > len(available) {
		return fmt.Errorf("%s: need %d additional RPC ports in range 5000–20000", registryFile, len(missing)-len(available))
	}
	for _, service := range missing {
		index, exists := indexes[service]
		if !exists {
			index = len(entries)
			entries = append(entries, rpc.Service{Service: service})
		}
		i := rand.IntN(len(available))
		entries[index].Ports = append(entries[index].Ports, rpc.ServicePort{Kind: "rpc", Port: available[i]})
		available[i] = available[len(available)-1]
		available = available[:len(available)-1]
	}
	if err := rpc.ValidateServices(entries); err != nil {
		return fmt.Errorf("%s: %w", registryFile, err)
	}
	encoded, err := jjs.Marshal(entries)
	if err != nil {
		return err
	}
	var formatted bytes.Buffer
	if err := json.Indent(&formatted, encoded, "", "  "); err != nil {
		return err
	}
	formatted.WriteByte('\n')
	return plan.add(registryFile, formatted.Bytes())
}
