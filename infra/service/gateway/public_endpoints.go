package main

import (
	"bytes"
	"errors"
	"net/url"
	"regexp"
	"strings"

	jsoncodec "github.com/nyan233/jjs-go"
)

// Mixed LAN IP and public DNS deployments keep the canonical LAN URLs in
// upstream services and persisted media. Only a public HTTP response changes.
type publicEndpoints struct {
	hosts                                    map[string]bool
	mqtt, objects                            *regexp.Regexp
	fromMQTT, toMQTT, fromObjects, toObjects []byte
}

func parsePublicEndpoints(raw string) (*publicEndpoints, error) {
	if raw == "" {
		return nil, nil
	}
	var cfg struct {
		Hosts         []string `json:"hosts"`
		LANMQTT       string   `json:"lan_mqtt"`
		PublicMQTT    string   `json:"public_mqtt"`
		LANObjects    string   `json:"lan_objects"`
		PublicObjects string   `json:"public_objects"`
	}
	invalid := errors.New("invalid AIRIM_GATEWAY_PUBLIC_ENDPOINTS: expected public DNS hosts, wss MQTT URLs and https object origins")
	if jsoncodec.Unmarshal([]byte(raw), &cfg) != nil || len(cfg.Hosts) == 0 {
		return nil, invalid
	}
	validHost := regexp.MustCompile(`^[a-zA-Z0-9][a-zA-Z0-9.-]*[a-zA-Z0-9]$`)
	valid := func(raw, scheme, path string) bool {
		u, err := url.Parse(raw)
		return err == nil && validHost.MatchString(u.Hostname()) && u.User == nil &&
			raw == scheme+"://"+u.Host+path
	}
	if !valid(cfg.LANMQTT, "wss", "/mqtt") || !valid(cfg.PublicMQTT, "wss", "/mqtt") ||
		!valid(cfg.LANObjects, "https", "") || !valid(cfg.PublicObjects, "https", "") {
		return nil, invalid
	}
	p := &publicEndpoints{hosts: make(map[string]bool)}
	for _, host := range cfg.Hosts {
		if !validHost.MatchString(host) {
			return nil, invalid
		}
		p.hosts[strings.ToLower(host)] = true
	}
	// Match only the gateway's typed JSON string fields. Preserve query bytes,
	// escaping, int64 IDs, message text and link preview URLs verbatim.
	p.mqtt = regexp.MustCompile(`("mqtt_url"\s*:\s*")` + regexp.QuoteMeta(cfg.LANMQTT) + `"`)
	p.objects = regexp.MustCompile(`("(?:upload_url|file_url|thumbnail_url|avatar_url|user_avatar)"\s*:\s*")` + regexp.QuoteMeta(cfg.LANObjects) + `/`)
	p.fromMQTT, p.toMQTT = []byte(cfg.LANMQTT), []byte("${1}"+cfg.PublicMQTT+`"`)
	p.fromObjects, p.toObjects = []byte(cfg.LANObjects), []byte("${1}"+cfg.PublicObjects+"/")
	return p, nil
}

func (p *publicEndpoints) forHost(host string, data []byte) []byte {
	if p == nil || !p.hosts[strings.ToLower(strings.TrimSuffix(strings.TrimSuffix(host, ":443"), "."))] {
		return data
	}
	if bytes.Contains(data, p.fromMQTT) {
		data = p.mqtt.ReplaceAll(data, p.toMQTT)
	}
	if bytes.Contains(data, p.fromObjects) {
		data = p.objects.ReplaceAll(data, p.toObjects)
	}
	return data
}
