// Command load measures persistent HTTP/1.1 gateway traffic from another host.
// Feed the synthetic sessions from the echo fixture to standard input in order.
package main

import (
	"bufio"
	"bytes"
	"flag"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"os"
	"slices"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/session"
	jjs "github.com/nyan233/jjs-go"
)

type peer struct {
	conn  *net.TCPConn
	token string
	seq   int
}

type worker struct {
	reader  *bufio.Reader
	request []byte
}

func (w *worker) exchange(p *peer, i int, padding string) string {
	p.seq++
	w.request = fmt.Appendf(w.request[:0], "POST /api/bench/Echo HTTP/1.1\r\nHost: bench\r\nContent-Type: application/json\r\nIM_SESSION_ID: %s\r\nContent-Length: %d\r\n\r\n", p.token, len(padding)+36)
	offset := len(w.request)
	w.request = fmt.Appendf(w.request, "{\"value\":\"%08d%016x%s\"}", i, p.seq, padding)
	body := w.request[offset:]
	if err := p.conn.SetDeadline(time.Now().Add(15 * time.Second)); err != nil {
		return "deadline"
	}
	if _, err := p.conn.Write(w.request); err != nil {
		return "write"
	}
	w.reader.Reset(p.conn)
	rsp, err := http.ReadResponse(w.reader, nil)
	if err != nil {
		return "read"
	}
	defer rsp.Body.Close()
	if rsp.StatusCode != 200 {
		io.Copy(io.Discard, rsp.Body)
		return strconv.Itoa(rsp.StatusCode)
	}
	got, err := io.ReadAll(io.LimitReader(rsp.Body, int64(len(body)+1)))
	if err != nil || !bytes.Equal(got, body) || rsp.Header.Get("X-Request-ID") == "" || rsp.Header.Get("Cache-Control") != "no-store" {
		return "invalid"
	}
	if rsp.Close || w.reader.Buffered() != 0 {
		return "not_reusable"
	}
	return ""
}

type result struct {
	Phase                                               string
	Bytes, Connections, Workers, Covered, OK, Failed    int
	Errors                                              map[string]int
	StartMS, EndMS                                      int64
	Seconds, RPS, MiBPerSec, P50ms, P95ms, P99ms, MaxMS float64
}

func (r result) print() {
	b, err := jjs.Marshal(r)
	if err != nil {
		log.Fatal(err)
	}
	fmt.Println(string(b))
}

type load struct {
	target             string
	sources            []*net.TCPAddr
	firstPort, workers int
	peers              []peer
}

func (l *load) open(i int) (*net.TCPConn, error) {
	d := net.Dialer{Timeout: 5 * time.Second, KeepAlive: -1}
	if len(l.sources) > 0 {
		addr := *l.sources[i%len(l.sources)]
		addr.Port = l.firstPort + i/len(l.sources)
		d.LocalAddr = &addr
	}
	c, err := d.Dial("tcp", l.target)
	if err != nil {
		return nil, err
	}
	return c.(*net.TCPConn), nil
}

// Each worker walks a disjoint set of connections, with one outstanding
// exchange at a time. Never reconnect or retry a failed request.
func (l *load) run(phase string, size int, duration time.Duration) result {
	padding := strings.Repeat("x", size-36)
	r := result{Phase: phase, Bytes: size, Connections: len(l.peers), Workers: l.workers, Errors: map[string]int{}}
	var wg sync.WaitGroup
	var mu sync.Mutex
	var opened atomic.Int64
	var dialErr sync.Once
	var latency []int64
	begin := time.Now()
	end := begin.Add(duration)
	for w := range l.workers {
		wg.Go(func() {
			client := worker{reader: bufio.NewReader(nil)}
			var times []int64
			failed := map[string]int{}
			covered := 0
			for pass := 0; ; pass++ {
				for i := w; i < len(l.peers); i += l.workers {
					p := &l.peers[i]
					if duration == 0 && p.conn == nil {
						c, err := l.open(i)
						if err != nil {
							dialErr.Do(func() { log.Print(err) })
							failed["dial"]++
							continue
						}
						p.conn = c
					} else if duration > 0 && !time.Now().Before(end) {
						break
					}
					if pass == 0 {
						covered++
					}
					t := time.Now()
					if reason := client.exchange(p, i, padding); reason != "" {
						failed[reason]++
					} else {
						times = append(times, time.Since(t).Nanoseconds())
						if duration == 0 {
							if n := opened.Add(1); n%10000 == 0 {
								log.Printf("validated %d", n)
							}
						}
					}
				}
				if duration == 0 || !time.Now().Before(end) {
					break
				}
			}
			mu.Lock()
			latency = append(latency, times...)
			r.Covered += covered
			for k, n := range failed {
				r.Errors[k] += n
				r.Failed += n
			}
			mu.Unlock()
		})
	}
	wg.Wait()
	stop := time.Now()
	r.StartMS, r.EndMS = begin.UnixMilli(), stop.UnixMilli()
	r.Seconds = stop.Sub(begin).Seconds()
	r.OK = len(latency)
	r.RPS = float64(r.OK) / r.Seconds
	r.MiBPerSec = r.RPS * float64(2*size) / (1 << 20)
	if r.OK > 0 {
		slices.Sort(latency)
		percentile := func(q int) float64 { return float64(latency[(q*r.OK-1)/100]) / 1e6 }
		r.P50ms, r.P95ms, r.P99ms, r.MaxMS = percentile(50), percentile(95), percentile(99), percentile(100)
	}
	r.print()
	return r
}

func main() {
	target := flag.String("addr", "127.0.0.1:8080", "isolated gateway host:port")
	source := flag.String("sources", "", "comma-separated local IPs for explicit port binding")
	first := flag.Int("first-port", 16000, "first local port on each source IP")
	n := flag.Int("n", 100000, "persistent connections")
	workers := flag.Int("workers", 256, "concurrent closed-loop exchanges")
	warm := flag.Duration("warm", 5*time.Second, "warm-up per size")
	duration := flag.Duration("duration", 30*time.Second, "measurement per size")
	sizes := flag.String("sizes", "256,8192", "JSON body bytes, same length in both directions")
	flag.Parse()
	if *n < 1 || *n > 99999999 || *workers < 1 || *workers > *n || *duration <= 0 || *warm <= 0 {
		log.Fatal("invalid run parameters")
	}
	l := load{target: *target, firstPort: *first, workers: *workers, peers: make([]peer, *n)}
	if *source != "" {
		for _, ip := range strings.Split(*source, ",") {
			a, err := net.ResolveTCPAddr("tcp", net.JoinHostPort(ip, "0"))
			if err != nil {
				log.Fatal(err)
			}
			l.sources = append(l.sources, a)
		}
		if *first < 1 || *first+(*n-1)/len(l.sources) > 65535 {
			log.Fatal("insufficient source ports")
		}
	}
	var payloads []int
	for _, s := range strings.Split(*sizes, ",") {
		size, err := strconv.Atoi(s)
		if err != nil || size < 36 || size > 1<<20 {
			log.Fatal("invalid body size")
		}
		payloads = append(payloads, size)
	}
	input := bufio.NewScanner(os.Stdin)
	for i := range l.peers {
		if !input.Scan() || !session.ValidID(input.Text()) {
			log.Fatalf("missing session at index %d", i)
		}
		l.peers[i].token = input.Text()
	}
	// Explicit port binding slows as the Windows socket table fills. Check
	// the first two thirds again before opening the final third so early
	// sockets do not expire during a long ramp. Use the same split every run.
	firstBatch := l
	firstBatch.peers = l.peers[:2*len(l.peers)/3]
	ok := firstBatch.run("ramp", 256, 0).OK == len(firstBatch.peers)
	if ok {
		ok = l.run("connect", 256, 0).OK == *n
	}
	if ok {
		for _, size := range payloads {
			if l.run("warm", size, *warm).Failed != 0 {
				ok = false
				break
			}
			r := l.run("measure", size, *duration)
			if r.Failed != 0 || r.Covered != *n {
				ok = false
				break
			}
		}
	}
	// Release the port set only after all samples have been recorded.
	for i := range l.peers {
		if c := l.peers[i].conn; c != nil {
			c.SetLinger(0)
			c.Close()
		}
	}
	if !ok {
		os.Exit(1)
	}
}
