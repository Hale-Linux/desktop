package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"time"

	"github.com/godbus/dbus/v5"
)

// message is one of a chat, as History hands it out.
type message struct {
	From     string   `json:"from"` // you or memo
	Text     string   `json:"text"`
	Time     int64    `json:"time"`
	Pictures []string `json:"pictures"`
	Steps    []step   `json:"steps"`
}

type chat struct {
	ID       string    `json:"id"`
	Title    string    `json:"title"`
	Helper   string    `json:"assistant"`
	Messages []message `json:"messages"`
}

func (c *chat) helper() string {
	if c.Helper == "" {
		return "memo"
	}
	return c.Helper
}

func (c *chat) last() int64 {
	if len(c.Messages) == 0 {
		return 0
	}
	return c.Messages[len(c.Messages)-1].Time
}

// patience is how long after its end a question of the field still belongs to the last request.
const patience = 2 * time.Minute

var onward = regexp.MustCompile(`(?i)^(devam|continue)([,:\s]+|$)`)

// tales are the chats of somebody who uses the computer for a while.
func tales(lang string, now time.Time) []*chat {
	at := func(ago time.Duration) int64 { return now.Add(-ago).UnixMilli() }
	say := func(tr, en string) string { return both{tr, en}.in(lang) }
	return []*chat{
		{ID: "C1", Title: say("alışveriş listesi", "shopping list"), Messages: []message{
			{From: "you", Text: say("hafta sonu için alışveriş listesi yapar mısın? dört kişiyiz", "can you make a shopping list for the weekend? we are four"), Time: at(50 * time.Minute)},
			{From: "memo", Time: at(49 * time.Minute), Text: say("Dört kişi için iki kahvaltı ve bir akşam yemeği düşündüm:\n\n- **Kahvaltı:** 12 yumurta, beyaz peynir, zeytin, domates\n- **Akşam:** 1 kg köftelik kıyma, bulgur, yoğurt\n- **Ayrıca:** çay, ekmek, meyve\n\nEvde olanları söylersen listeden çıkarırım.",
				"I planned two breakfasts and one dinner for four:\n\n- **Breakfast:** 12 eggs, white cheese, olives, tomatoes\n- **Dinner:** 1 kg of minced meat, bulgur, yoghurt\n- **Also:** tea, bread, fruit\n\nTell me what you have at home and I will take it off the list.")},
			{From: "you", Text: say("çay ve bulgur var. listeyi masaüstüne kaydet", "we have tea and bulgur. save the list on the desktop"), Time: at(48 * time.Minute)},
			{From: "memo", Time: at(47 * time.Minute), Text: say("Kaydettim: `alışveriş.txt` masaüstünde.", "Saved: `shopping.txt` is on your desktop."),
				Steps: []step{{Name: say("Dosya yazdı", "Wrote a file"), Found: say("alışveriş.txt, 9 satır", "shopping.txt, 9 lines"), State: "done"}}},
		}},
		{ID: "C2", Title: say("Wi-Fi kopuyor", "Wi-Fi drops"), Messages: []message{
			{From: "you", Text: say("wifi sürekli kopuyor bakar mısın", "the wifi keeps dropping, can you look"), Time: at(26 * time.Hour)},
			{From: "memo", Time: at(26*time.Hour - time.Minute), Text: say("Sürücü günlüğünde güç tasarrufu hatası vardı, onu kapattım. O zamandan beri kopma yok.", "The log had an error about power saving, so I turned that off. It has not dropped since."),
				Steps: []step{
					{Name: say("Günlüğe baktı", "Read the log"), Found: say("Son bir saatte 14 kopma, hepsi güç tasarrufu yüzünden.", "14 drops in the last hour, all because of power saving."), State: "done"},
					{Name: say("Ayarı değiştirdi", "Changed the setting"), Found: say("Kablosuz kartın güç tasarrufu kapatıldı.", "Wireless power saving is off."), State: "done"}}},
		}},
		{ID: "C3", Title: say("Fotoğrafları yıllara göre ayır", "Sort the photos by year"), Messages: []message{
			{From: "you", Text: say("resimler klasöründeki fotoğrafları yıllara göre ayır", "sort the photos in my pictures by year"), Time: at(4 * 24 * time.Hour)},
			{From: "memo", Time: at(4*24*time.Hour - time.Minute), Text: say("1.204 fotoğraf 6 klasöre ayrıldı.", "1,204 photos are in 6 folders now.")},
		}},
		{ID: "C4", Title: say("Yazıcı kurulumu ve iki yönlü baskı ayarlarının varsayılan olması", "Setting up the printer with printing on both sides as the default"), Messages: []message{
			{From: "you", Text: say("yazıcıyı kur", "set up the printer"), Time: at(9 * 24 * time.Hour)},
			{From: "memo", Time: at(9*24*time.Hour - time.Minute), Text: say("Yazıcın hazır.", "Your printer is ready.")},
		}},
	}
}

func (s *stage) find(id string) *chat {
	at := slices.IndexFunc(s.chats, func(c *chat) bool { return c.ID == id })
	if at < 0 {
		return nil
	}
	return s.chats[at]
}

// next is the chat that a question of the field goes on in, nil when it begins a new one.
func (s *stage) next() *chat {
	if s.goOn || s.state == "working" || s.state == "waiting" || time.Since(s.ended) < patience {
		// a new main assistant begins a new chat
		if c := s.find(s.lastChat); c != nil && (s.goOn || c.helper() == s.main()) {
			return c
		}
	}
	return nil
}

func title(text string) string {
	if r := []rune(strings.Join(strings.Fields(text), " ")); len(r) > 40 {
		return string(r[:40]) + "…"
	} else {
		return string(r)
	}
}

// begin starts a request in a chat; an empty id makes a new one with the assistant.
func (v *service) begin(assistant, id, text string, pictures []string) (string, *dbus.Error) {
	s := v.stage
	s.mu.Lock()
	defer v.tell()
	defer s.mu.Unlock()
	switch {
	// without a model of its own Memo still passes a question on to somebody else
	case !s.configured && (assistant == "memo" || !slices.ContainsFunc(s.helpers, func(h helper) bool { return h.ID == assistant && h.State == "ready" })),
		s.configured && s.state == "off":
		return "", refused("NotReady", errors.New("the assistant cannot be asked"))
	case s.state == "working" || s.state == "waiting":
		return "", refused("Busy", errors.New("something is going on already"))
	}
	in := s.find(id)
	if in == nil {
		if id != "" {
			return "", refused("Unknown", errors.New("there is no such chat"))
		}
		in = &chat{ID: fmt.Sprintf("N%d", s.turn+1), Title: title(text), Helper: assistant}
		s.chats = append(s.chats, in)
	}
	s.turn++
	turn, request_ := s.turn, fmt.Sprintf("R%d", 100+s.turn)
	in.Messages = append(in.Messages, message{From: "you", Text: text, Time: time.Now().UnixMilli(), Pictures: pictures})
	s.lastChat, s.goOn = in.ID, false
	s.state, s.word, s.detail, s.since = "working", both{"Düşünüyor", "Thinking"}, both{}, time.Now().UnixMilli()
	s.current = &request{ID: request_, Ask: text, State: "working", Chat: in.ID, Helper: in.helper()}
	go v.answer(request_, turn)
	go v.chatsChanged()
	return request_, nil
}

func (v *service) chatsChanged() { _ = v.conn.Emit(path, busName+".ChatsChanged") }

// keep puts the answer into the chat. The caller holds the lock.
func (s *stage) keep() {
	s.ended = time.Now()
	if in := s.find(s.current.Chat); in != nil {
		in.Messages = append(in.Messages, message{From: "memo", Text: s.current.Answer, Time: time.Now().UnixMilli(), Steps: s.current.Steps})
	}
}

func (v *service) Ask(text string) (string, *dbus.Error) {
	text = strings.TrimSpace(text)
	if text == "" {
		return "", refused("Invalid", errors.New("nothing was asked"))
	}
	s := v.stage
	s.mu.Lock()
	id := ""
	if c := s.next(); c != nil {
		id = c.ID
	}
	if word := onward.FindString(text); word != "" {
		if s.find(s.lastChat) != nil {
			id = s.lastChat
		}
		rest := strings.TrimSpace(text[len(word):])
		if rest == "" {
			s.goOn = true
			s.mu.Unlock()
			v.tell()
			return "", nil
		}
		if !strings.EqualFold(rest, "et") {
			text = rest
		}
	}
	main := s.main()
	s.mu.Unlock()
	return v.begin(main, id, text, nil)
}

func (v *service) AskIn(id, text string, pictures []string) (string, *dbus.Error) {
	v.stage.mu.Lock()
	main := v.stage.main()
	v.stage.mu.Unlock()
	return v.ask(main, id, strings.TrimSpace(text), pictures)
}

func (v *service) ask(assistant, id, text string, pictures []string) (string, *dbus.Error) {
	if text == "" && len(pictures) == 0 {
		return "", refused("Invalid", errors.New("nothing was asked"))
	}
	if len(pictures) > v.stage.album {
		return "", refused("Invalid", fmt.Errorf("the assistant takes %d pictures at a time", v.stage.album))
	}
	for _, p := range pictures {
		if !filepath.IsAbs(p) {
			return "", refused("Invalid", errors.New("a picture needs its whole path"))
		}
		if info, err := os.Stat(p); err != nil || !info.Mode().IsRegular() {
			return "", refused("Invalid", errors.New("a picture cannot be read"))
		}
	}
	if text == "" {
		text = both{"Bu resme bak.", "Look at this picture."}.in(v.stage.lang)
	}
	return v.begin(assistant, id, text, pictures)
}

func (v *service) Chats(limit int32) (string, *dbus.Error) {
	if limit < 1 || limit > 500 {
		return "", refused("Invalid", errors.New("the limit is between 1 and 500"))
	}
	type line struct {
		ID       string `json:"id"`
		Title    string `json:"title"`
		Time     int64  `json:"time"`
		Messages int    `json:"messages"`
		Current  bool   `json:"current"`
		Helper   string `json:"assistant"`
	}
	s := v.stage
	s.mu.Lock()
	defer s.mu.Unlock()
	all := []line{}
	for _, c := range s.chats {
		all = append(all, line{c.ID, c.Title, c.last(), len(c.Messages), c.ID == s.lastChat, s.listed(c)})
	}
	slices.SortFunc(all, func(a, b line) int { return int(b.Time - a.Time) })
	out, _ := json.Marshal(all[:min(len(all), int(limit))])
	return string(out), nil
}

func (v *service) History(id string) (string, *dbus.Error) {
	s := v.stage
	s.mu.Lock()
	defer s.mu.Unlock()
	c := s.find(id)
	if c == nil {
		return "", refused("Unknown", errors.New("there is no such chat"))
	}
	shown := *c
	shown.Helper = s.listed(c)
	if s.current != nil && s.current.Chat == id && (s.state == "working" || s.state == "waiting") {
		shown.Messages = c.Messages[:len(c.Messages)-1]
	}
	shown.Messages = shown.Messages[max(0, len(shown.Messages)-100):]
	out, _ := json.Marshal(shown)
	return string(out), nil
}

func (v *service) OpenChat(id string) *dbus.Error {
	fmt.Println("assistant", id)
	return nil
}

func (v *service) DeleteChat(id string) *dbus.Error {
	s := v.stage
	s.mu.Lock()
	before := len(s.chats)
	s.chats = slices.DeleteFunc(s.chats, func(c *chat) bool { return c.ID == id })
	gone := len(s.chats) < before
	s.mu.Unlock()
	if !gone {
		return refused("Unknown", errors.New("there is no such chat"))
	}
	v.tell()
	v.chatsChanged()
	return nil
}

// Look plays a design that the person made, look.json; empty for none.
func (c control) Look(design string) *dbus.Error {
	c.v.stage.mu.Lock()
	c.v.stage.look = design
	c.v.stage.mu.Unlock()
	c.v.tell()
	return nil
}

// Later lets so many seconds pass since the last request ended.
func (c control) Later(seconds int32) *dbus.Error {
	c.v.stage.mu.Lock()
	c.v.stage.ended = c.v.stage.ended.Add(-time.Duration(seconds) * time.Second)
	c.v.stage.mu.Unlock()
	c.v.tell()
	return nil
}

// Long makes a chat of so many messages.
func (c control) Long(count int32) *dbus.Error {
	if count < 1 || count > 2000 {
		return refused("Invalid", errors.New("between 1 and 2000"))
	}
	s := c.v.stage
	s.mu.Lock()
	long := &chat{ID: "L1", Title: both{"Uzun bir sohbet", "A long chat"}.in(s.lang)}
	for i := range int(count) {
		m := message{From: "you", Text: fmt.Sprintf("%d?", i), Time: time.Now().UnixMilli() - int64(int(count)-i)*1000}
		if i%2 == 1 {
			m.From, m.Text = "memo", strings.Repeat(fmt.Sprintf("**%d.** Bir satır, sonra bir satır daha.\n\n- bir\n- iki\n\n", i), 1+i%5)
		}
		long.Messages = append(long.Messages, m)
	}
	s.chats = append(s.chats, long)
	s.mu.Unlock()
	c.v.chatsChanged()
	return nil
}
