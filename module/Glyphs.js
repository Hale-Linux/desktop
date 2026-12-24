// Thin line drawings on a 24 x 24 grid. `line` is stroked, `fill` is filled.
.pragma library

function circle(x, y, r) {
    return "M" + (x - r) + " " + y + "a" + r + " " + r + " 0 1 1 " + 2 * r + " 0a" + r + " " + r + " 0 1 1 " + -2 * r + " 0Z";
}

const paper = "M6 4.6c0-.6.4-1 1-1h7.200L18 7.400v12c0 .6-.4 1-1 1H7c-.6 0-1-.4-1-1z";

const all = {
    folder: { line: "M3.400 7.200c0-.9.7-1.600 1.600-1.600h4.300l2.100 2.300H19c.9 0 1.600.7 1.600 1.600v7.900c0 .9-.7 1.600-1.600 1.600H5c-.9 0-1.600-.7-1.600-1.600z" },
    text: { line: paper + "M9 11.200h6M9 14.200h6M9 17.200h3.600" },
    document: { line: paper, fill: "M6.200 13h11.600v4H6.200z" },
    table: { line: paper + "M8.800 11.500h6.400v5.800H8.800zM12 11.500v5.800M8.800 14.400h6.400" },
    globe: { line: circle(12, 12, 8.4) + "M3.600 12h16.800M12 3.600c2.400 2.300 3.600 5.100 3.600 8.400s-1.200 6.100-3.600 8.400c-2.400-2.300-3.600-5.100-3.600-8.400s1.200-6.100 3.600-8.400z" },
    terminal: { line: "M4.600 5.500h14.800c.6 0 1.100.5 1.100 1.100v10.800c0 .6-.5 1.100-1.100 1.100H4.600c-.6 0-1.100-.5-1.100-1.100V6.600c0-.6.5-1.100 1.100-1.100zM7.200 9.300l3 2.700-3 2.700M12.400 15h4.400" },
    mail: { line: "M4.600 5.800h14.800c.6 0 1.100.5 1.100 1.100v10.200c0 .6-.5 1.100-1.100 1.100H4.600c-.6 0-1.100-.5-1.100-1.100V6.900c0-.6.5-1.100 1.100-1.100zM3.900 7l8.100 6 8.100-6" },
    calendar: { line: "M5 5.800h14c.6 0 1 .4 1 1v11.700c0 .6-.4 1-1 1H5c-.6 0-1-.4-1-1V6.800c0-.6.4-1 1-1zM4 10h16M8 3.800v3.600M16 3.800v3.600" },
    image: { line: "M5 5.500h14c.6 0 1 .4 1 1v11c0 .6-.4 1-1 1H5c-.6 0-1-.4-1-1v-11c0-.6.4-1 1-1zM4 16l4.500-4.500 4 4 2.500-2.500 5 5" + circle(15.5, 9.3, 1.3) },
    music: { line: "M9 17.500V6l9.500-2v11.500" + circle(6.7, 17.5, 2.3) + circle(16.2, 15.5, 2.3) },
    video: { line: "M5 5.500h14c.6 0 1 .4 1 1v11c0 .6-.4 1-1 1H5c-.6 0-1-.4-1-1v-11c0-.6.4-1 1-1zM8 5.500v13M16 5.500v13M4 9.800h4M4 14.200h4M16 9.800h4M16 14.200h4" },
    bag: { line: "M5.600 8.300h12.800l1 10.900c.1.700-.4 1.200-1.100 1.200H5.700c-.7 0-1.200-.5-1.100-1.200zM8.600 10.800V7.400a3.400 3.400 0 0 1 6.800 0v3.400" },
    sliders: { line: "M4 8h7.300M16.300 8H20M4 16h3.700M12.700 16H20" + circle(13.8, 8, 2.4) + circle(10.2, 16, 2.4) },
    calculator: { line: "M7 3.800h10c.6 0 1 .4 1 1v14.400c0 .6-.4 1-1 1H7c-.6 0-1-.4-1-1V4.800c0-.6.4-1 1-1zM8.800 7h6.400v2.600H8.800z", fill: circle(9.300, 13, 0.9) + circle(12, 13, 0.9) + circle(14.700, 13, 0.9) + circle(9.300, 16.600, 0.9) + circle(12, 16.600, 0.9) + circle(14.700, 16.600, 0.9) },
    archive: { line: "M4.200 5.500h15.600v4H4.200zM5.400 9.500v9c0 .6.400 1 1 1h11.200c.6 0 1-.4 1-1v-9M10 13h4" },
    pulse: { line: "M3.500 12.500h4l2.300-6 4 11.500 2.500-5.500h4.200" },
    camera: { line: "M4.500 7.800h3l1.500-2.300h6l1.500 2.300h3c.6 0 1 .4 1 1v8.700c0 .6-.4 1-1 1h-15c-.6 0-1-.4-1-1V8.800c0-.6.4-1 1-1z" + circle(12, 13, 3.3) },
    chat: { line: "M5 5h14c.6 0 1 .4 1 1v9.600c0 .6-.4 1-1 1h-7.500L7.600 20v-3.400H5c-.6 0-1-.4-1-1V6c0-.6.4-1 1-1z" },
    code: { line: "M8.500 7.500 4 12l4.500 4.500M15.500 7.500 20 12l-4.500 4.500M13.500 5.500l-3 13" },
    disk: { line: "M4 14.500h16V19H4zM4 14.500l2.500-9h11l2.500 9M16.500 16.800h.8" },
    window: { line: "M4.500 5.500h15c.6 0 1 .4 1 1v11c0 .6-.4 1-1 1h-15c-.6 0-1-.4-1-1v-11c0-.6.4-1 1-1zM3.500 9.500h17" },
    hale: { line: circle(12, 11, 7.500) + "M3.500 18.500h17" },
    close: { line: "M6.500 6.500l11 11M17.500 6.500l-11 11" },
    send: { line: "M12 19V5.500M6.500 11 12 5.500 17.500 11" },
    down: { line: "M6.500 9.500 12 15l5.500-5.500" },
    plus: { line: "M12 5v14M5 12h14" },
    list: { line: "M4.500 6.500h15M4.500 12h15M4.500 17.500h9" },
    grid: { line: "M4.500 4.500h5.500v5.500H4.500zM14 4.500h5.500v5.500H14zM4.500 14h5.500v5.500H4.500zM14 14h5.500v5.500H14z" },
    lock: { line: "M6.500 10.500h11c.6 0 1 .4 1 1v7c0 .6-.4 1-1 1h-11c-.6 0-1-.4-1-1v-7c0-.6.4-1 1-1zM8.300 10.500V8a3.700 3.700 0 0 1 7.400 0v2.500" },
    moon: { line: "M19.300 14.200A8 8 0 0 1 9.800 4.700a8 8 0 1 0 9.500 9.500z" },
    leave: { line: "M13.500 4.500H6c-.6 0-1 .4-1 1v13c0 .6.4 1 1 1h7.500M10.500 12h9.500M16.500 8.500 20 12l-3.500 3.500" },
    restart: { line: "M18.900 9.500A7.500 7.500 0 1 0 19.500 12M19.500 4.800v4.900h-4.900" },
    power: { line: "M12 3.800v8M7.200 6.600a7.500 7.500 0 1 0 9.600 0" },
    bin: { line: "M4.800 7h14.400M9.300 7V4.800h5.400V7M6.500 7l.8 12.200h9.400L17.500 7M10.300 10.500v5.300M13.700 10.500v5.300" },
    stream: { fill: circle(5.7, 6.5, 1.3) + circle(5.7, 12, 1.3) + circle(5.7, 17.5, 1.3), line: "M10.500 6.500H20M10.500 12H20M10.500 17.500h6" },
    left: { line: "M14.500 5.500 8 12l6.500 6.500" },
    right: { line: "M9.500 5.500 16 12l-6.500 6.500" }
};

function has(name) {
    return Object.prototype.hasOwnProperty.call(all, name);
}

// Applications that come with Hale, or that most people install first. Everything else shows its
// own icon.
const applications = {
    "org.kde.dolphin": "folder",
    "org.gnome.nautilus": "folder",
    "firefox": "globe",
    "org.mozilla.firefox": "globe",
    "firefox-esr": "globe",
    "chromium-browser": "globe",
    "org.chromium.chromium": "globe",
    "google-chrome": "globe",
    "com.google.chrome": "globe",
    "brave-browser": "globe",
    "com.brave.browser": "globe",
    "org.kde.falkon": "globe",
    "org.kde.angelfish": "globe",
    "org.kde.kwrite": "text",
    "org.kde.kate": "text",
    "org.kde.konsole": "terminal",
    "alacritty": "terminal",
    "org.halelinux.center": "hale",
    "org.halelinux.terminal": "terminal",
    "org.kde.discover": "bag",
    "systemsettings": "sliders",
    "org.kde.gwenview": "image",
    "org.kde.koko": "image",
    "org.kde.okular": "document",
    "org.kde.kcalc": "calculator",
    "org.kde.kalk": "calculator",
    "org.kde.ark": "archive",
    "org.kde.plasma-systemmonitor": "pulse",
    "org.kde.spectacle": "camera",
    "org.kde.elisa": "music",
    "org.kde.haruna": "video",
    "org.videolan.vlc": "video",
    "vlc": "video",
    "mpv": "video",
    "org.mozilla.thunderbird": "mail",
    "thunderbird": "mail",
    "org.kde.kmail2": "mail",
    "org.kde.merkuro.calendar": "calendar",
    "org.kde.partitionmanager": "disk",
    "org.kde.khelpcenter": "text",
    "org.telegram.desktop": "chat",
    "code": "code",
    "com.visualstudio.code": "code"
};

// The drawing for an application, or "" when it has none.
function forApplication(id) {
    if (typeof id !== "string" || id === "") {
        return "";
    }
    const key = id.replace(/^applications:/, "").replace(/^.*\//, "").replace(/\.desktop$/, "").toLowerCase();
    return Object.prototype.hasOwnProperty.call(applications, key) ? applications[key] : "";
}
