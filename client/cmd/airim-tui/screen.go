package main

import (
	"context"
	"regexp"
	"slices"
	"strings"
	"unicode"
	"unicode/utf8"

	"github.com/gdamore/tcell/v2"
	"github.com/rivo/uniseg"
)

type screenUpdate struct {
	marks  map[string]string
	text   string
	header bool
	prefix string
	stream bool
}

type chatScreen struct {
	screen   tcell.Screen
	header   string
	messages []string
	draft    []rune
	cursor   int
	offset   int
}

func runScreen(parent context.Context, client *terminal) error {
	screen, err := tcell.NewScreen()
	if err != nil {
		return err
	}
	if err := screen.Init(); err != nil {
		return err
	}
	defer screen.Fini()

	ctx, cancel := context.WithCancel(parent)
	keys := make(chan tcell.Event, 16)
	go screen.ChannelEvents(keys, ctx.Done())
	lines := make(chan input, 1)
	updates := make(chan screenUpdate, 32)
	publish := func(update screenUpdate) {
		select {
		case updates <- update:
		case <-ctx.Done():
		}
	}
	client.out = func(text string) { publish(screenUpdate{text: text}) }
	client.stream = func(prefix, text string) { publish(screenUpdate{prefix: prefix, text: text, stream: true}) }
	client.replace = func(prefix, text string) { publish(screenUpdate{text: text, prefix: prefix}) }
	client.applyMarks = func(changes map[string]string) { publish(screenUpdate{marks: changes}) }
	client.status = func(text string) { publish(screenUpdate{text: text, header: true}) }
	done := make(chan struct{})
	var loopError error
	go func() {
		defer close(done)
		loopError = client.loop(ctx, lines)
	}()
	defer func() {
		cancel()
		<-done
	}()

	view := chatScreen{screen: screen, header: " AirIM"}
	for {
		view.draw()
		select {
		case <-ctx.Done():
			return nil
		case <-done:
			return loopError
		case update := <-updates:
			if update.marks != nil {
				view.updateMarks(update.marks)
			} else if update.prefix != "" {
				if !view.replace(update.prefix, update.text) && update.stream {
					view.appendMessage(update.text)
				}
			} else if update.header {
				view.header = update.text
			} else {
				view.append(update.text)
			}
		case event, open := <-keys:
			if !open {
				return nil
			}
			if key, ok := event.(*tcell.EventKey); ok && view.key(key, lines) {
				return nil
			}
		}
	}
}

func (v *chatScreen) append(text string) {
	for _, line := range strings.Split(text, "\n") {
		v.appendMessage(line)
	}
}
func (v *chatScreen) appendMessage(text string) {
	const maxLines = 500
	v.messages = append(v.messages, text)
	if len(v.messages) > maxLines {
		copy(v.messages, v.messages[len(v.messages)-maxLines:])
		v.messages = v.messages[:maxLines]
	}
}

func (v *chatScreen) key(event *tcell.EventKey, lines chan<- input) bool {
	_, height := v.screen.Size()
	page := max(1, height-4)
	switch event.Key() {
	case tcell.KeyCtrlC, tcell.KeyCtrlD:
		return true
	case tcell.KeyPgUp:
		v.offset += page
	case tcell.KeyPgDn:
		v.offset = max(0, v.offset-page)
	case tcell.KeyEscape:
		v.draft, v.cursor = nil, 0
	case tcell.KeyEnter:
		line := strings.TrimSpace(string(v.draft))
		if line == "/quit" {
			return true
		}
		if line == "" {
			return false
		}
		select {
		case lines <- input{line: line}:
			v.draft, v.cursor, v.offset = nil, 0, 0
		default:
			v.append("A command is pending. Press Enter again when it completes.")
		}
	case tcell.KeyHome:
		v.cursor = 0
	case tcell.KeyEnd:
		v.cursor = len(v.draft)
	case tcell.KeyLeft:
		v.cursor = max(0, v.cursor-1)
	case tcell.KeyRight:
		v.cursor = min(len(v.draft), v.cursor+1)
	case tcell.KeyBackspace, tcell.KeyBackspace2:
		if v.cursor > 0 {
			v.draft = slices.Delete(v.draft, v.cursor-1, v.cursor)
			v.cursor--
		}
	case tcell.KeyDelete:
		if v.cursor < len(v.draft) {
			v.draft = slices.Delete(v.draft, v.cursor, v.cursor+1)
		}
	case tcell.KeyRune:
		if r := event.Rune(); !unicode.IsControl(r) && len(v.draft) < 16*1024 {
			if unicode.IsSpace(r) {
				r = ' '
			}
			v.draft = slices.Insert(v.draft, v.cursor, r)
			v.cursor++
		}
	}
	return false
}

func (v *chatScreen) draw() {
	v.screen.Clear()
	w, h := v.screen.Size()
	if w < 5 || h < 5 {
		v.screen.HideCursor()
		v.screen.Show()
		return
	}
	plain := tcell.StyleDefault
	banner := plain.Foreground(tcell.ColorWhite).Background(tcell.ColorNavy).Bold(true)
	// Keep the full title on narrow terminals. The text UI uses a one-line monogram.
	left := 0
	if w >= 9 {
		drawText(v.screen, 0, 0, 3, " a ", banner.Background(tcell.NewHexColor(0x3bc28a)).Italic(true))
		left = 3
	}
	drawText(v.screen, left, 0, w-left, v.header+strings.Repeat(" ", w-left), banner)

	area := h - 3
	rows := make([]string, 0, len(v.messages))
	for _, message := range v.messages {
		for _, line := range strings.Split(message, "\n") {
			rows = append(rows, wrap(line, w-2)...)
		}
	}
	v.offset = min(v.offset, max(0, len(rows)-area))
	end := len(rows) - v.offset
	start := max(0, end-area)
	for i, line := range rows[start:end] {
		drawText(v.screen, 1, i+1, w-2, line, plain)
	}
	drawText(v.screen, 1, h-2, w-2, "PgUp/PgDn scroll  ·  Enter send  ·  /help  ·  Ctrl+C quit", plain.Dim(true))
	draft := maskedDraft(v.draft)
	before, after := string(draft[:v.cursor]), string(draft[v.cursor:])
	before, cells := tailWithin(before, w-3)
	drawText(v.screen, 0, h-1, w, "> "+before+after, plain)
	v.screen.ShowCursor(2+cells, h-1)
	v.screen.Show()
}

var botInvitation = regexp.MustCompile(`^ */bot-invite +(\S+)`)
var credentials = regexp.MustCompile(`^ *(/login|/register) +\S+ +(\S+)(?: +(\S+))?`)

func maskedDraft(draft []rune) []rune {
	text := string(draft)
	if code := botInvitation.FindStringSubmatchIndex(text); code != nil {
		return []rune(text[:code[2]] + strings.Repeat("*", utf8.RuneCountInString(text[code[2]:code[3]])) + text[code[3]:])
	}
	match := credentials.FindStringSubmatchIndex(text)
	if match == nil {
		return draft
	}
	masked := slices.Clone(draft)
	mask := func(start, end int) {
		first := utf8.RuneCountInString(text[:start])
		length := utf8.RuneCountInString(text[start:end])
		for i := first; i < first+length; i++ {
			masked[i] = '*'
		}
	}
	mask(match[4], match[5])
	if text[match[2]:match[3]] == "/register" && match[6] != -1 {
		mask(match[6], match[7])
	}
	return masked
}

func drawText(screen tcell.Screen, x, y, width int, value string, style tcell.Style) {
	g := uniseg.NewGraphemes(value)
	for g.Next() {
		cells := g.Width()
		if cells > width {
			return
		}
		if cells > 0 {
			runes := g.Runes()
			screen.SetContent(x, y, runes[0], runes[1:], style)
			x += cells
			width -= cells
		}
	}
}

func wrap(value string, width int) []string {
	var lines []string
	g := uniseg.NewGraphemes(value)
	start, cells := 0, 0
	for g.Next() {
		position, _ := g.Positions()
		if cells+g.Width() > width && position > start {
			lines = append(lines, value[start:position])
			start, cells = position, 0
		}
		cells += g.Width()
	}
	return append(lines, value[start:])
}

func tailWithin(value string, width int) (string, int) {
	cells := uniseg.StringWidth(value)
	if cells <= width {
		return value, cells
	}
	g := uniseg.NewGraphemes(value)
	for g.Next() {
		cells -= g.Width()
		if cells <= width {
			_, end := g.Positions()
			return value[end:], cells
		}
	}
	return "", 0
}

// Apply a batch in one redraw without replacing streamed text or the draft.
func (v *chatScreen) updateMarks(changes map[string]string) {
	for i, line := range v.messages {
		header, body, ok := strings.Cut(line, ": ")
		if updated, found := changes[header]; ok && found {
			v.messages[i] = updated + ": " + body
		}
	}
}

// replace scrubs all displayed copies, including earlier /history output.
func (v *chatScreen) replace(prefix, text string) bool {
	found := false
	for i, line := range v.messages {
		if strings.HasPrefix(line, prefix) {
			v.messages[i] = text
			found = true
		}
	}
	return found
}
