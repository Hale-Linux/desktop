# What scenes about widgets share. A folder of widgets lies under /src, a stand-in plays hale-design.
store=~/.local/share/hale/design/widgets state=~/.local/state/hale
mkdir -p "$store" ~/.config/hale ~/bin /tmp/list
echo secret > ~/secret.txt
cp /src/tests/widgets/secret.png ~/secret.png 2>/dev/null
cat > ~/bin/hale-design <<'EOF'
#!/bin/bash
cat >> /logs/design.log; echo >> /logs/design.log
EOF
chmod +x ~/bin/hale-design
export PATH=$HOME/bin:$PATH
: > /logs/design.log

# put NAME FOLDER ANCHOR X Y WIDTH HEIGHT [LAYER] [FORM]: a widget comes into the design
put() {
    local hash; hash=$(cat /src/"$2"/* | sha256sum | cut -d' ' -f1)
    [[ -d $store/$hash ]] || cp -r /src/"$2" "$store/$hash"
    printf '{"id": "%s", "hash": "%s", "path": "%s", "anchor": "%s", "x": %d, "y": %d, "width": %d, "height": %d, "layer": "%s", "form": %s}' \
        "$1" "$hash" "$store/$hash" "$3" "$4" "$5" "$6" "$7" "${8:-desktop}" "${9:-"{}"}" > "/tmp/list/$1"
}
drop() { rm -f "/tmp/list/$1"; }
# the design is written in one step, as hale-design does it
write() {
    local all; all=$(for one in /tmp/list/*; do [[ ! -f $one ]] || { cat "$one"; echo; }; done | paste -sd,)
    printf '{"version": 1, "widgets": [%s]}' "$all" > ~/.config/hale/.look && mv ~/.config/hale/.look ~/.config/hale/look.json
}
runner() { /usr/libexec/hale/hale-widgets >>/logs/widgets.log 2>&1 & widgets=$!; }
said() { [[ $(entry "$state/widgets.json" "$1") == *$2* ]]; }
# the state of one widget as a line; the file has two blanks for each step
entry() { sed -n "/^  \"$2\": {/,/^  }/p" "$1" 2>/dev/null | tr -d '\n'; }
kept() { grep -qF "$2" "$state/widget-values/$1.json" 2>/dev/null; }
# megabytes of the programs that draw, and how many there are
drawing() { pgrep -f '^[^ ]*qml[^ ]* /frame/Main.qml'; }
