# The desktop of Hale: QML packages for Plasma. See README.md.
PREFIX  ?= /usr
DESTDIR ?=
# where Qt looks for QML modules, below PREFIX
QMLDIR  ?= lib64/qt6/qml

OUT    := build/root
MODULE := $(OUT)/$(QMLDIR)/org/halelinux/desktop
SHARE  := $(OUT)/share
SKY    := $(SHARE)/plasma/wallpapers/org.halelinux.wallpaper/contents

.PHONY: build check lint test install clean

build:
	rm -rf $(OUT)
	mkdir -p $(MODULE) $(SHARE)/plasma/plasmoids $(SHARE)/plasma/wallpapers
	cp module/* $(MODULE)/
	go run ./tools/tokens < tokens/tokens.json > $(MODULE)/Tokens.js
	cp -r plasmoids/. $(SHARE)/plasma/plasmoids/
	cp -r wallpapers/. $(SHARE)/plasma/wallpapers/
	mkdir -p $(SKY)/images
	go run ./tools/cloud > $(SKY)/images/cloud.png
	cp -r layout/. $(SHARE)/plasma/

check: build lint test

lint:
	test -z "$$(gofmt -l tools tests cmd 2>/dev/null)" || { gofmt -l tools tests cmd; exit 1; }
	go vet ./...
	bash tests/lint.sh

test:
	go test ./...
	bash tests/qml.sh

install: build
	mkdir -p $(DESTDIR)$(PREFIX)
	cp -r $(OUT)/. $(DESTDIR)$(PREFIX)/

clean:
	rm -rf build
