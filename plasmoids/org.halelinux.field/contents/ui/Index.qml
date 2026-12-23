/*
    All applications, set like the index of a book: the groups on the left, their members beside.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Hale.Rolls {
    id: all

    required property Library library
    required property Cursor cursor
    signal opened

    Component.onCompleted: if (library.groups.count === 0) {
        library.groups.refresh();
    }

    Column {
        width: all.width
        spacing: 16

        Repeater {
            model: all.library.groups
            delegate: Section {
                id: group

                required property int index
                required property var model
                readonly property var members: model.hasChildren ? all.library.groups.modelForRow(index) : null

                width: parent?.width ?? 0
                title: String(model.display ?? "")
                Flow {
                    width: parent.width
                    Repeater {
                        model: group.members
                        delegate: Tile {
                            source: group.members
                            library: all.library
                            cursor: all.cursor
                            onOpened: all.opened()
                        }
                    }
                }
            }
        }
    }
}
