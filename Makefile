# The desktop of Hale: QML packages for Plasma. See README.md.
PREFIX  ?= /usr
DESTDIR ?=
# where Qt looks for QML modules, below PREFIX
QMLDIR  ?= lib64/qt6/qml

OUT    := build/root
MODULE := $(OUT)/$(QMLDIR)/org/halelinux/desktop
SHARE  := $(OUT)/share
SKY    := $(SHARE)/plasma/wallpapers/org.halelinux.wallpaper/contents

.PHONY: build check lint test session install clean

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
	install -D -m644 -t $(OUT)/lib/systemd/user systemd/hale-strip.service
	mkdir -p $(OUT)/lib/systemd/user/plasma-workspace.target.wants
	ln -sf ../hale-strip.service $(OUT)/lib/systemd/user/plasma-workspace.target.wants/hale-strip.service
	install -D -m644 -t $(SHARE)/hale/xdg defaults/xdg/*
	@# These two packages belong to the theme repository, which knows nothing about the sky.
	for mood in gece gunduz; do \
		install -D -m644 layout/look-and-feel/org.kde.plasma.folder.js \
			$(SHARE)/plasma/look-and-feel/org.halelinux.$$mood.desktop/contents/plasmoidsetupscripts/org.kde.plasma.folder.js || exit 1; \
	done

check: build lint test session

lint:
	test -z "$$(gofmt -l cmd tools tests)" || { gofmt -d cmd tools tests; exit 1; }
	go vet ./...
	bash tests/lint.sh
	bash tools/shaders.sh --check

test:
	go test ./...
	CGO_ENABLED=0 go build -o build/fake-session ./tests/fake-session
	bash tests/qml.sh

# A whole session of Plasma without a screen. Where it cannot be played, "make session" fails, because it was asked for, and
# "make check" ends with a word about it.
SESSION := bash tests/session/run.sh
session: build
	@status=0; $(SESSION) -s 1024x768 buttons seat grown keys panel helpers ground look month parts wallpaper || status=$$?; \
	if [ $$status != 77 ] || [ -n "$(filter session,$(MAKECMDGOALS))" ]; then exit $$status; fi; \
	echo "make check: the rest is fine, but the scenes in tests/session were NOT played. What a person sees and uses is NOT tested."

install: build
	mkdir -p $(DESTDIR)$(PREFIX)
	cp -r $(OUT)/. $(DESTDIR)$(PREFIX)/

clean:
	rm -rf build
