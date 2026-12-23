// The first desktop of a new user, for the shell package that the theme repository installs. Plasma
// runs it when the look and feel package has no layout of its own.
loadTemplate("org.halelinux.strip.layout");
if (panels().length === 0) {
    // The strip could not be loaded. Nobody should end up without a menu.
    loadTemplate("org.kde.plasma.desktop.defaultPanel");
}
for (const desktop of desktops()) {
    desktop.wallpaperPlugin = "org.halelinux.wallpaper";
}
