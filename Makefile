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
	cp -r layout/layout-templates layout/shells $(SHARE)/plasma/
	CGO_ENABLED=0 go build -trimpath -ldflags='-s -w' -o $(OUT)/libexec/hale-field ./cmd/hale-field
	install -D -m644 -t $(OUT)/lib/systemd/user/plasma-krunner.service.d systemd/plasma-krunner.service.d/*
	install -D -m644 -t $(SHARE)/hale/xdg defaults/xdg/*
	@# These two packages belong to the theme repository, which knows nothing about the sky.
	for mood in gece gunduz; do \
		install -D -m644 layout/look-and-feel/org.kde.plasma.folder.js \
			$(SHARE)/plasma/look-and-feel/org.halelinux.$$mood.desktop/contents/plasmoidsetupscripts/org.kde.plasma.folder.js || exit 1; \
	done

check: build lint test

lint:
	test -z "$$(gofmt -l cmd tools tests)" || { gofmt -d cmd tools tests; exit 1; }
	go vet ./...
	bash tests/lint.sh
	bash tools/shaders.sh --check

test:
	go test ./...
	CGO_ENABLED=0 go build -o build/fake-session ./tests/fake-session
	bash tests/qml.sh

install: build
	mkdir -p $(DESTDIR)$(PREFIX)
	cp -r $(OUT)/. $(DESTDIR)$(PREFIX)/

clean:
	rm -rf build
