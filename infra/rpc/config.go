package rpc

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"net"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"

	jsoncodec "github.com/nyan233/jjs-go"
)

const servicesFile = "services.json"

var registryName = regexp.MustCompile(`^[a-zA-Z_][a-zA-Z0-9_-]*$`)

type Service struct {
	Service string        `json:"service"`
	Ports   []ServicePort `json:"ports"`
}

type ServicePort struct {
	Kind string `json:"kind"`
	Port int    `json:"port"`
}

func ReadServices(path string) ([]Service, error) {
	body, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	body = bytes.TrimSpace(body)
	if len(body) == 0 || body[0] != '[' || !json.Valid(body) {
		return nil, fmt.Errorf("%s must contain an array of service definitions", path)
	}
	var services []Service
	if err := jsoncodec.Unmarshal(body, &services); err != nil {
		return nil, fmt.Errorf("decode %s: %w", path, err)
	}
	if err := ValidateServices(services); err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	return services, nil
}

func ValidateServices(services []Service) error {
	names := make(map[string]struct{})
	ports := make(map[int]string)
	for _, value := range services {
		if !registryName.MatchString(value.Service) {
			return fmt.Errorf("invalid service name %q", value.Service)
		}
		if _, exists := names[value.Service]; exists {
			return fmt.Errorf("service %q is defined more than once", value.Service)
		}
		names[value.Service] = struct{}{}
		kinds := make(map[string]struct{})
		for _, port := range value.Ports {
			owner := value.Service + "/" + port.Kind
			if !registryName.MatchString(port.Kind) || port.Port < 1 || port.Port > 65535 {
				return fmt.Errorf("invalid port definition %s (%d)", owner, port.Port)
			}
			if previous, exists := ports[port.Port]; exists {
				return fmt.Errorf("port %d is assigned to both %s and %s", port.Port, previous, owner)
			}
			if _, exists := kinds[port.Kind]; exists {
				return fmt.Errorf("port kind %s is defined more than once", owner)
			}
			ports[port.Port] = owner
			kinds[port.Kind] = struct{}{}
		}
	}
	return nil
}

// LoadServices reads the registry for the current process.
func LoadServices() ([]Service, error) {
	path, err := registryPath()
	if err != nil {
		return nil, err
	}
	return ReadServices(path)
}

// Port returns the assigned port for a service and listener kind.
func Port(service, kind string) (int, error) {
	path, err := registryPath()
	if err != nil {
		return 0, err
	}
	services, err := ReadServices(path)
	if err != nil {
		return 0, err
	}
	for _, value := range services {
		if value.Service != service {
			continue
		}
		for _, port := range value.Ports {
			if port.Kind == kind {
				return port.Port, nil
			}
		}
	}
	return 0, fmt.Errorf("%s: no port assigned to %s/%s", path, service, kind)
}

// Addr returns the configured bootstrap address for the service.
func Addr(service, kind string) (string, error) {
	port, err := Port(service, kind)
	if err != nil {
		return "", err
	}
	return net.JoinHostPort(serviceHost(service), strconv.Itoa(port)), nil
}

func serviceHost(service string) string {
	envName := strings.ReplaceAll(strings.ToUpper(service), "-", "_")
	if host := os.Getenv("AIRIM_" + envName + "_HOST"); host != "" {
		return host
	}
	return service
}

func registryPath() (string, error) {
	if path := os.Getenv("AIRIM_SERVICES_FILE"); path != "" {
		return path, nil
	}
	wd, err := os.Getwd()
	if err != nil {
		return "", err
	}
	for dir := wd; ; dir = filepath.Dir(dir) {
		path := filepath.Join(dir, servicesFile)
		_, err := os.Stat(path)
		if err == nil {
			return path, nil
		}
		if !errors.Is(err, fs.ErrNotExist) {
			return "", err
		}
		if filepath.Dir(dir) == dir {
			return "", fmt.Errorf("could not find %s above %s", servicesFile, wd)
		}
	}
}
