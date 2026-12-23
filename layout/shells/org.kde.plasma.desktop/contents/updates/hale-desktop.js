// Gives a person the desktop of Hale once, whatever look and feel is chosen. Plasma runs every
// script in this folder one time per person, for new ones right after the default layout.
//
// Somebody who arranged the desktop already keeps it: only the untouched stock panel is replaced.
function pluginsOf(container) {
    return container.widgets().map(widget => widget.type);
}

function isStock(panel) {
    const plugins = pluginsOf(panel);
    return panel.type === "org.kde.panel" && plugins.length <= 7
        && plugins.includes("org.kde.plasma.icontasks")
        && ["org.kde.plasma.kickoff", "org.kde.plasma.kicker", "org.kde.plasma.kickerdash"].some(id => plugins.includes(id));
}

function haveStrip() {
    return panels().some(panel => panel.type === "org.halelinux.strip");
}

const before = panels();
const ours = haveStrip();
const untouched = before.length === 0 || (before.length === 1 && isStock(before[0]));

if (!ours && untouched) {
    loadTemplate("org.halelinux.strip.layout");
    // The old panel goes only when the new one is there: nobody should end up without any.
    if (haveStrip()) {
        before.forEach(panel => panel.remove());
    }
}

// The sky, unless a picture was chosen. A fresh desktop has the stock picture without a path.
for (const desktop of desktops()) {
    if (desktop.wallpaperPlugin === "org.kde.image") {
        desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
        const picture = String(desktop.readConfig("Image", ""));
        if (picture === "" || !picture.startsWith("file:///home/") && !ours) {
            desktop.wallpaperPlugin = "org.halelinux.wallpaper";
        }
    }
}
