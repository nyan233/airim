// Command demo is a signed webhook that acknowledges immediately and replies via Bot RPCs.
package main

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"flag"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"
	"strconv"
	"strings"
	"sync"
	"time"

	bot "github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	json "github.com/nyan233/jjs-go"
)

func main() {
	addr := flag.String("listen", "127.0.0.1:38104", "local HTTP address")
	gateway := flag.String("gateway", "http://127.0.0.1:8080", "gateway base URL")
	name := flag.String("username", "echo_test", "new bot username")
	hook := flag.String("webhook", "http://127.0.0.1:38104/hook", "webhook URL")
	flag.Parse()
	secret, token := os.Getenv("AIRIM_DEMO_SECRET"), os.Getenv("AIRIM_DEMO_BOT_TOKEN")
	if secret == "" {
		var err error
		secret, token, err = create(*gateway, *name, *hook)
		if err != nil {
			log.Fatal(err)
		}
	}
	if token == "" {
		log.Fatal("set AIRIM_DEMO_BOT_TOKEN to reply with an existing bot")
	}
	handler := &demo{gateway: *gateway, token: token, secret: secret, seen: make(map[string]time.Time)}
	mux := http.NewServeMux()
	mux.Handle("POST /hook", handler)
	log.Printf("Serving signed demo webhook on %s", *addr)
	srv := http.Server{Addr: *addr, Handler: mux, ReadTimeout: 5 * time.Second, WriteTimeout: 30 * time.Second}
	log.Fatal(srv.ListenAndServe())
}

func request(base, method, token string, in any, out interface{ RPCError() error }) error {
	body, err := json.Marshal(in)
	if err != nil {
		return err
	}
	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, strings.TrimRight(base, "/")+"/api/bot/"+method, bytes.NewReader(body))
	if err != nil {
		return err
	}
	req.Header.Set("Content-Type", "application/json")
	if strings.HasPrefix(token, "bt_") {
		req.Header.Set("BOT_TOKEN", token)
	} else if token != "" {
		req.Header.Set("MERCHANT_SESSION_ID", token)
	}
	res, err := (&http.Client{CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}).Do(req)
	if err != nil {
		return err
	}
	defer res.Body.Close()
	raw, err := io.ReadAll(io.LimitReader(res.Body, 65536))
	if err != nil {
		return err
	}
	if res.StatusCode != 200 {
		return fmt.Errorf("%s returned %s", method, res.Status)
	}
	if err = json.Unmarshal(raw, out); err != nil {
		return err
	}
	return out.RPCError()
}

func create(base, name, hook string) (string, string, error) {
	account, password := os.Getenv("AIRIM_DEMO_MERCHANT"), os.Getenv("AIRIM_DEMO_PASSWORD")
	if account == "" || password == "" {
		return "", "", errors.New("set AIRIM_DEMO_MERCHANT and AIRIM_DEMO_PASSWORD to register a new bot, or AIRIM_DEMO_SECRET for an existing one")
	}
	auth := &bot.CredentialResponse{}
	if err := request(base, "MerchantLogin", "", &bot.MerchantLoginRequest{Account: account, Password: password}, auth); err != nil {
		return "", "", err
	}
	b := &bot.BotResponse{}
	if err := request(base, "CreateBot", auth.SessionToken, &bot.CreateBotRequest{
		Username:    name,
		Name:        "小雨",
		Description: "分块回复演示",
		CanReadAll:  true,
		WebhookUrl:  hook,
	}, b); err != nil {
		return "", "", err
	}
	if err := request(base, "SetCommands", b.Token, &bot.MenuRequest{Commands: []*bot.Command{{Name: "help", Description: "查看示例"}}}, &bot.MenuResponse{}); err != nil {
		return "", "", err
	}
	if err := request(base, "SetMenu", b.Token, &bot.MenuRequest{Menu: []*bot.Button{{Title: "测试回复", Value: "demo"}}}, &bot.MenuResponse{}); err != nil {
		return "", "", err
	}
	if err := request(base, "SetListing", auth.SessionToken, &bot.ListingRequest{BotId: b.Bot.BotId, Listed: true}, &bot.BotResponse{}); err != nil {
		return "", "", err
	}
	log.Printf("In the TUI use /bot-add %s all", b.Bot.BotId)
	return b.WebhookSecret, b.Token, nil
}

type demo struct {
	gateway, token, secret string
	mu                     sync.Mutex
	seen                   map[string]time.Time
}

func (d *demo) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	raw, err := io.ReadAll(http.MaxBytesReader(w, r.Body, 65536))
	if err != nil {
		w.WriteHeader(400)
		return
	}
	ts, nonce := r.Header.Get("X-AirIM-Timestamp"), r.Header.Get("X-AirIM-Nonce")
	seconds, err := strconv.ParseInt(ts, 10, 64)
	mac := hmac.New(sha256.New, []byte(d.secret))
	fmt.Fprintf(mac, "%s\n%s\n", ts, nonce)
	mac.Write(raw)
	sig, _ := hex.DecodeString(r.Header.Get("X-AirIM-Signature"))
	now := time.Now()
	if err != nil || nonce == "" || seconds < now.Unix()-300 || seconds > now.Unix()+300 || !hmac.Equal(sig, mac.Sum(nil)) {
		w.WriteHeader(403)
		return
	}
	var event struct {
		ID   string `json:"event_id"`
		Type string `json:"event_type"`
		Data struct {
			Content    *msg.MessageContent `json:"content"`
			ReplyToken string              `json:"reply_token"`
		} `json:"data"`
	}
	if err = json.Unmarshal(raw, &event); err != nil || event.ID == "" {
		w.WriteHeader(400)
		return
	}
	d.mu.Lock()
	for key, until := range d.seen {
		if now.After(until) {
			delete(d.seen, key)
		}
	}
	duplicate := !d.seen[nonce].IsZero() || !d.seen[event.ID].IsZero()
	d.seen[nonce] = now.Add(10 * time.Minute)
	d.seen[event.ID] = now.Add(10 * time.Minute)
	d.mu.Unlock()
	if duplicate {
		w.WriteHeader(204)
		return
	}
	log.Printf("Received %s", event.Type)
	w.WriteHeader(http.StatusNoContent)
	if (event.Type != "message.received" && event.Type != "message.mentioned") || event.Data.ReplyToken == "" {
		return
	}
	text := event.Data.Content.GetText().GetText()
	if text == "" {
		text = "一条消息"
	}
	go func() {
		if err := d.reply(event.ID, event.Data.ReplyToken, text); err != nil {
			log.Printf("Bot reply stopped: %v", err)
		}
	}()
}

// Each part represents a chunk produced by the merchant's own upstream SSE reader.
func (d *demo) reply(id, token, text string) error {
	var stream string
	for n, part := range []string{"收到", "了！", "\n你发的是", "「", text, "」", "\n这条消息", "由多个块", "组成。"} {
		content := &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: part}}}
		var response bot.SentResponse
		if n == 0 {
			start := &bot.SendRequest{ReplyToken: token, ClientMsgId: id, Kind: msg.Kind_KIND_TEXT, Content: content}
			if err := request(d.gateway, "StartStream", d.token, start, &response); err != nil {
				return err
			}
			stream = response.StreamId
			continue
		}
		time.Sleep(320 * time.Millisecond)
		next := &bot.AppendRequest{ReplyToken: token, StreamId: stream, ClientBlockId: strconv.Itoa(n), Kind: msg.Kind_KIND_TEXT, Content: content}
		if err := request(d.gateway, "AppendStream", d.token, next, &response); err != nil {
			return err
		}
	}
	return request(d.gateway, "FinishStream", d.token, &bot.FinishRequest{ReplyToken: token, StreamId: stream}, &bot.SentResponse{})
}
