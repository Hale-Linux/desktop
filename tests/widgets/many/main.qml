import QtQuick

Item {
    id: many
    Component { id: window; Window { visible: true; width: 40; height: 40 } }
    Component.onCompleted: { for (let i = 0; i < 80; ++i) { window.createObject(null); } }
}
