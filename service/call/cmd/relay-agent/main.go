// The optional relay agent runs in coturn's network namespace. It only
// connects outwards and never exposes the management console over the LAN.
package main

import (
	"bufio"
	"bytes"
	"context"
	"errors"
	"fmt"
	"log"
	"net"
	"os"
	"os/signal"
	"regexp"
	"strconv"
	"strings"
	"syscall"
	"time"

	"github.com/nyan233/airim/service/call/client"
	"github.com/nyan233/airim/service/call/client/pb"
)

type console struct {
	net.Conn
	reader *bufio.Reader
}

// Never log console replies: pc and ps may contain credentials, addresses
// and temporary usernames. Only aggregate counters leave this process.
func (c console) readUntil(suffix string) (string, error) {
	buf := make([]byte, 0, 4096)
	for len(buf) < 4<<20 {
		b, e := c.reader.ReadByte()
		if e != nil {
			return "", e
		}
		buf = append(buf, b)
		if b == suffix[len(suffix)-1] && bytes.HasSuffix(buf, []byte(suffix)) {
			return string(buf), nil
		}
	}
	return "", errors.New("oversized console reply")
}
func (c console) run(command string) (string, error) {
	if _, err := fmt.Fprintf(c, "%s\r\n", command); err != nil {
		return "", err
	}
	return c.readUntil("\r\n> ")
}

func fields(text string) map[string]uint64 {
	m := map[string]uint64{}
	for _, line := range strings.Split(text, "\n") {
		k, v, ok := strings.Cut(strings.TrimSpace(line), ": ")
		if !ok {
			continue
		}
		token, _, _ := strings.Cut(v, " ")
		if n, err := strconv.ParseUint(token, 10, 64); err == nil {
			m[k] = n
		}
	}
	return m
}

var rateRE = regexp.MustCompile("(?m)^[ \\t]*rate: r=([0-9]+), s=([0-9]+),")

func sessionRates(text string) (uint64, uint64) {
	var rx, tx uint64
	for _, m := range rateRE.FindAllStringSubmatch(text, -1) {
		r, _ := strconv.ParseUint(m[1], 10, 64)
		s, _ := strconv.ParseUint(m[2], 10, 64)
		rx += r
		tx += s
	}
	return rx, tx
}

func reconcile(ctx context.Context, password string, state *pb.RelayState, n *pb.RelayNode) error {
	dialer := net.Dialer{Timeout: time.Second}
	conn, err := dialer.DialContext(ctx, "tcp", "127.0.0.1:5766")
	if err != nil {
		return err
	}
	defer conn.Close()
	_ = conn.SetDeadline(time.Now().Add(3 * time.Second))
	c := console{conn, bufio.NewReader(conn)}
	if _, err = c.readUntil("Enter password: "); err != nil {
		return err
	}
	if _, err = c.run(password); err != nil {
		return err
	}
	defer fmt.Fprint(conn, "quit\r\n")
	text, err := c.run("pc")
	if err != nil {
		return err
	}
	values := fields(text)
	p := state.Policy
	if p == nil || p.UserQuota == 0 || p.TotalQuota < p.UserQuota || p.TotalQuota > 65535 || p.SessionKbps > 1000000 || p.CapacityKbps > 10000000 {
		return errors.New("invalid relay policy")
	}
	settings := []struct {
		key, read, live string
		value           uint64
	}{
		{"user-quota", "Default user-quota", "current realm user-quota", uint64(p.UserQuota)},
		{"total-quota", "Default total-quota", "current realm total-quota", uint64(p.TotalQuota)},
		{"max-bps", "Default max-bps", "current realm max-bps", uint64(p.SessionKbps) * 125},
		{"bps-capacity", "Total server bps-capacity", "Total server bps-capacity", uint64(p.CapacityKbps) * 125},
	}
	for _, s := range settings {
		if _, ok := values[s.read]; !ok {
			return errors.New("missing default")
		}
		if _, ok := values[s.live]; !ok {
			return errors.New("missing realm setting")
		}
	}
	current, ok := values["total-current-allocs"]
	if !ok {
		return errors.New("missing count")
	}
	n.Allocations = uint32(current)
	sessions, err := c.run("ps")
	if err != nil {
		return err
	}
	n.RxBytesPerSecond, n.TxBytesPerSecond = sessionRates(sessions)
	// With no saved policy preserve the operator's file defaults.
	if state.Version == 0 {
		n.State = "unmanaged"
		n.AppliedVersion = 0
		return nil
	}
	ready := true
	for _, s := range settings {
		if values[s.read] != s.value {
			reply, e := c.run(fmt.Sprintf("cc %s %d", s.key, s.value))
			if e != nil {
				return e
			}
			ack, ok := fields(reply)[s.key]
			if !ok || ack != s.value {
				return errors.New("coturn rejected change")
			}
			ready = false
		}
		if values[s.live] != s.value {
			ready = false
		}
	}
	if ready {
		n.State = "applied"
		n.AppliedVersion = state.Version
	} else {
		n.State = "applying"
	}
	return nil
}

func main() {
	key, err := client.RelayAgentKey()
	if err != nil || len(key) < 32 {
		log.Fatal("configure relay agent key file")
	}
	b, err := os.ReadFile(os.Getenv("AIRIM_COTURN_CLI_PASSWORD_FILE"))
	password := strings.TrimSpace(string(b))
	if err != nil || len(password) < 16 || strings.ContainsAny(password, "\r\n") {
		log.Fatal("configure local console password file")
	}
	name := os.Getenv("AIRIM_RELAY_NODE")
	addr := os.Getenv("AIRIM_CALL_ADDR")
	if !regexp.MustCompile("^[a-zA-Z0-9_.-]{1,64}$").MatchString(name) || addr == "" {
		log.Fatal("configure relay node name and private call RPC address")
	}
	ctx, cancel := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer cancel()
	cli := client.NewClient(addr)
	n := &pb.RelayNode{Name: name, State: "starting"}
	var highest uint64
	ticker := time.NewTicker(5 * time.Second)
	defer ticker.Stop()
	for {
		now := time.Now().Unix()
		job, stop := context.WithTimeout(ctx, 4*time.Second)
		out, e := cli.PollRelay(job, &pb.RelayReport{Node: n, Timestamp: now, Signature: client.SignRelayReport(key, n, now)})
		stop()
		if e != nil || out.GetState() == nil {
			log.Print("policy poll unavailable")
		} else if out.State.Version >= highest {
			highest = out.State.Version
			if err := reconcile(ctx, password, out.State, n); err != nil {
				n.State = "failed"
				log.Print("relay console verification failed")
			}
		}
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
		}
	}
}
