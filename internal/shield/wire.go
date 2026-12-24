// Package shield stands between a program that nobody trusts and the window manager. The program may
// draw surfaces on the desktop, of a limited size and number, and receive the pointer. It never gets the
// keyboard, the clipboard, normal windows or anything that acts on other programs.
//
// Two things work together. KWin itself holds the connection for sandboxed (security context), and the
// filter in here hides every interface that is not needed and corrects what is asked of the layers.
package shield

import (
	"encoding/binary"
	"errors"
)

// The wire of Wayland: object, length and number of the message, then its arguments in steps of 4 bytes.
const head = 8

var (
	order    = binary.LittleEndian
	errBroke = errors.New("a broken Wayland message")
)

type message []byte

func (m message) object() uint32 { return order.Uint32(m) }
func (m message) opcode() uint32 { return order.Uint32(m[4:]) & 0xffff }
func (m message) args() []byte   { return m[head:] }

// cut takes the next whole message from the front of buf; nil when there is none yet.
func cut(buf []byte) (message, []byte, error) {
	if len(buf) < head {
		return nil, buf, nil
	}
	length := int(order.Uint32(buf[4:]) >> 16)
	if length < head || length%4 != 0 {
		return nil, nil, errBroke
	}
	if len(buf) < length {
		return nil, buf, nil
	}
	return message(buf[:length]), buf[length:], nil
}

// text reads a string argument and says how many bytes it takes.
func text(args []byte) (string, int, error) {
	if len(args) < 4 {
		return "", 0, errBroke
	}
	length := int(order.Uint32(args))
	size := 4 + (length+3)/4*4
	if length < 1 || length > 1<<16 || len(args) < size {
		return "", 0, errBroke
	}
	return string(args[4 : 4+length-1]), size, nil
}

func number(v uint32) []byte { return order.AppendUint32(nil, v) }

func written(s string) []byte {
	b := append(number(uint32(len(s)+1)), s...)
	return append(b, make([]byte, 4-len(s)%4)...)
}

func build(object, opcode uint32, parts ...[]byte) []byte {
	length := head
	for _, p := range parts {
		length += len(p)
	}
	b := append(number(object), number(uint32(length)<<16|opcode)...)
	for _, p := range parts {
		b = append(b, p...)
	}
	return b
}
