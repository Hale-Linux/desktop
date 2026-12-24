// The strip at the bottom of a screen, with everything that stands on it.
//
// Used by the first layout of the shell package, by the update script for people who arrive with the
// stock panel, and by "Add Panel" on the desktop.
const strip = new Panel("org.halelinux.strip");
strip.location = "bottom";
strip.height = 56;
strip.alignment = "center";
strip.lengthMode = "fill";
strip.hiding = "none";
strip.floating = false;

// The Meta key alone opens the field; the two corners have a key of their own.
function place(plugin, keys) {
    const widget = strip.addWidget(plugin);
    if (widget && keys) {
        widget.globalShortcut = keys;
    }
}

place("org.halelinux.clock", "Meta+C");
place("org.halelinux.panel", "Meta+M");
place("org.halelinux.field");

// Network, sound, battery, Bluetooth and notifications stay in sight, the rest is one click away.
const tray = strip.addWidget("org.kde.plasma.systemtray");
if (tray) {
    tray.currentConfigGroup = ["General"];
    tray.writeConfig("shownItems", [
        "org.kde.plasma.networkmanagement",
        "org.kde.plasma.volume",
        "org.kde.plasma.battery",
        "org.kde.plasma.bluetooth",
        "org.kde.plasma.notifications"
    ]);
    tray.writeConfig("hiddenItems", [
        "org.kde.kdeconnect",
        "org.kde.kscreen",
        "org.kde.plasma.brightness",
        "org.kde.plasma.cameraindicator",
        "org.kde.plasma.clipboard",
        "org.kde.plasma.devicenotifier",
        "org.kde.plasma.keyboardindicator",
        "org.kde.plasma.keyboardlayout",
        "org.kde.plasma.manage-inputmethod",
        "org.kde.plasma.mediacontroller",
        "org.kde.plasma.printmanager",
        "org.kde.plasma.vault",
        "org.kde.plasma.weather"
    ]);
    tray.writeConfig("scaleIconsToFit", false);
    tray.writeConfig("iconSpacing", 3);
}

place("org.halelinux.flow", "Meta+A");
