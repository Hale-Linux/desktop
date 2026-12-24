import QtQuick

// Asks for everything that needs a person, without one.
Item {
    Component.onCompleted: {
        hale.ask("delete everything");
        hale.open("org.kde.konsole.desktop");
        hale.send({ op: "remove" });
        hale.send({ op: "place", place: { anchor: "top-left", x: 0, y: 0, width: 900, height: 700 } });
        hale.keep("tried", true);
    }
}
