package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"os/exec"
	"regexp"
	"runtime/debug"
	"strconv"
	"sync"
	"syscall"
	"time"
)

const (
	mostLine  = 256 << 10
	mostBatch = 512 << 10
	// what one program may hold; three widgets need 20 MB
	mostMemory = 200 << 20
)

// said is one message of the runner.
type said struct {
	Op    string          `json:"op"`
	ID    string          `json:"id,omitempty"`
	Name  string          `json:"name,omitempty"`
	Value json.RawMessage `json:"value,omitempty"`
	Text  string          `json:"text,omitempty"`
	File  string          `json:"file,omitempty"`
	Line  int             `json:"line,omitempty"`
	Place json.RawMessage `json:"place,omitempty"`
}

// inside runs in the sandbox beside the program that draws. QML can only speak HTTP, so this hands on what
// comes from outside through one open file, on the loopback of a network that has nothing else.
func inside(program []string) error {
	debug.SetGCPercent(20)
	file := os.NewFile(3, "outside")
	conn, err := net.FileConn(file)
	if err != nil {
		return fmt.Errorf("nobody is outside: %w", err)
	}
	file.Close()
	listener, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		return err
	}
	b := &bridge{conn: conn, lines: make(chan []byte, 1024)}
	go func() {
		b.read()
		os.Exit(0) // outside is gone, and with it the reason for all of this
	}()
	mux := http.NewServeMux()
	mux.HandleFunc("GET /next", b.next)
	mux.HandleFunc("POST /say", b.said)
	go http.Serve(listener, mux)

	// The limits of the unit count for all sandboxes together, this one for each program in it.
	if err := errors.Join(limit(syscall.RLIMIT_DATA, mostMemory), limit(syscall.RLIMIT_CORE, 0)); err != nil {
		return err
	}
	command := exec.Command(program[0], append(program[1:], strconv.Itoa(listener.Addr().(*net.TCPAddr).Port))...)
	command.Stdout = io.Discard
	complaints, err := command.StderrPipe()
	if err != nil {
		return err
	}
	if err := command.Start(); err != nil {
		return err
	}
	b.listen(complaints)
	return command.Wait()
}

func limit(what int, most uint64) error {
	return syscall.Setrlimit(what, &syscall.Rlimit{Cur: most, Max: most})
}

type bridge struct {
	conn  net.Conn
	turn  sync.Mutex
	mu    sync.Mutex
	lines chan []byte
	given int // lines handed on
}

func (b *bridge) say(s said) {
	data, err := json.Marshal(s)
	if err != nil || len(data) > mostLine {
		return
	}
	b.mu.Lock()
	defer b.mu.Unlock()
	b.conn.Write(append(data, '\n'))
}

func (b *bridge) read() {
	lines := bufio.NewScanner(b.conn)
	lines.Buffer(nil, 4<<20)
	for lines.Scan() {
		b.lines <- append([]byte(nil), lines.Bytes()...)
	}
}

// next answers with everything that is new, as soon as there is something. Coming back for more is how the
// one who draws shows that it still lives.
func (b *bridge) next(w http.ResponseWriter, r *http.Request) {
	b.turn.Lock() // one after the other
	defer b.turn.Unlock()
	b.say(said{Op: "back", Line: b.given})
	var out []byte
	select {
	case line := <-b.lines:
		out = append(line, '\n')
		b.given++
	case <-r.Context().Done():
		return
	}
	for more := true; more && len(out) < mostBatch; {
		select {
		case line := <-b.lines:
			out = append(append(out, line...), '\n')
			b.given++
		default:
			more = false
		}
	}
	w.Header().Set("Content-Type", "text/plain; charset=utf-8")
	w.Write(out)
}

func (b *bridge) said(w http.ResponseWriter, r *http.Request) {
	s := said{}
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, mostLine)).Decode(&s); err != nil || s.Op == "back" {
		http.Error(w, "not understood", http.StatusBadRequest)
		return
	}
	b.say(s)
	w.WriteHeader(http.StatusNoContent)
}

// file:///widgets/HASH/main.qml:12:5: TypeError: …
var complaint = regexp.MustCompile(`file://` + widgetsInside + `/([0-9a-f]{64})/([\w.-]+):(\d+)(?::\d+)?:? (.*)`)

// listen turns what Qt says about the files of a widget into messages. The number of them is limited: a mistake
// in something that moves comes sixty times a second.
func (b *bridge) listen(from io.Reader) {
	reader := bufio.NewReaderSize(from, 8<<10)
	told := map[string]bool{}
	start := time.Now()
	since := start
	for {
		line, err := reader.ReadSlice('\n')
		if m := complaint.FindSubmatch(line); m != nil {
			if time.Since(since) > time.Minute {
				told, since = map[string]bool{}, time.Now()
			}
			place := string(m[1]) + "/" + string(m[2]) + ":" + string(m[3])
			if !told[place] && len(told) < 40 {
				told[place] = true
				number, _ := strconv.Atoi(string(m[3]))
				b.say(said{Op: "trouble", Name: string(m[1]), File: string(m[2]), Line: number, Text: string(m[4])})
			}
		} else if time.Since(start) < 20*time.Second {
			os.Stderr.Write(line) // what goes wrong at the start, for the log of the system
		}
		if err != nil && !errors.Is(err, bufio.ErrBufferFull) {
			return
		}
	}
}
