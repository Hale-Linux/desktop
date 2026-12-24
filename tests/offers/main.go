// Command offers lists what a window manager offers at a socket, one interface on a line.
//
//	offers /run/user/1000/wayland-0
package main

import (
	"encoding/binary"
	"fmt"
	"net"
	"os"
	"time"
)

func main() {
	if err := list(os.Args[1]); err != nil {
		fmt.Fprintln(os.Stderr, "offers:", err)
		os.Exit(1)
	}
}

func list(path string) error {
	conn, err := net.Dial("unix", path)
	if err != nil {
		return err
	}
	defer conn.Close()
	conn.SetDeadline(time.Now().Add(5 * time.Second))
	le := binary.LittleEndian
	var ask []byte
	for _, v := range []uint32{1, 12<<16 | 1, 2, 1, 12 << 16, 3} { // get_registry as 2, sync as 3
		ask = le.AppendUint32(ask, v)
	}
	if _, err := conn.Write(ask); err != nil {
		return err
	}
	var buf []byte
	data := make([]byte, 16<<10)
	for {
		for len(buf) >= 8 && len(buf) >= int(le.Uint32(buf[4:])>>16) {
			size := int(le.Uint32(buf[4:]) >> 16)
			if le.Uint32(buf) == 3 {
				return nil
			}
			if le.Uint32(buf) == 2 {
				fmt.Println(string(buf[16 : 16+le.Uint32(buf[12:])-1]))
			}
			buf = buf[size:]
		}
		n, err := conn.Read(data)
		if err != nil {
			return err
		}
		buf = append(buf, data[:n]...)
	}
}
