/*
    The mark of an application: its own icon in its own colours, because that is what people know it
    by. Who chose thin lines gets a line drawing where Hale has one, otherwise the icon without its
    colours, so that a row of them stays quiet; the marked one shows its colours.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import "Glyphs.js" as Glyphs

Item {
    id: mark

    // desktop file name or launcher address
    property string application
    property var icon
    property real size: 24
    property color color: Look.text2
    property bool lively: false
    readonly property bool lines: Look.lineMarks
    readonly property string drawing: lines ? Glyphs.forApplication(application) : ""
    readonly property bool shaders: GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown

    implicitWidth: size
    implicitHeight: size

    Loader {
        active: mark.drawing !== ""
        sourceComponent: Glyph {
            name: mark.drawing
            size: mark.size
            color: mark.color
        }
    }

    Loader {
        active: mark.drawing === ""
        sourceComponent: Kirigami.Icon {
            id: image
            width: mark.size
            height: mark.size
            source: mark.icon || "application-x-executable"
            fallback: "application-x-executable"
            // reaches only drawings that follow the colour of the text
            color: mark.color
            animated: false
            // as large as asked, not the next smaller of the usual sizes
            roundToIconSize: false
            Connections {
                target: Fresh
                function onIcons(): void {
                    image.ensurePolished();
                }
            }
            layer.enabled: mark.lines && mark.shaders && !mark.lively
            layer.effect: MultiEffect {
                saturation: -1
                brightness: Look.day ? -0.05 : 0.08
            }
        }
    }
}
