import QtQuick

Rectangle {
    color: "#2060a0"
    TapHandler { onTapped: hale.keep("pressed", (hale.kept.pressed ?? 0) + 1) }
}
