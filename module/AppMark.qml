/*
    The mark of an application: a thin line drawing where Hale has one, otherwise its own icon
    without its colours, so that a row of them stays quiet. The marked one shows its colours.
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
    readonly property string drawing: Glyphs.forApplication(application)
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
            width: mark.size
            height: mark.size
            source: mark.icon || "application-x-executable"
            fallback: "application-x-executable"
            // reaches only drawings that follow the colour of the text
            color: mark.color
            animated: false
            layer.enabled: mark.shaders && !mark.lively
            layer.effect: MultiEffect {
                saturation: -1
                brightness: Look.day ? -0.05 : 0.08
            }
        }
    }
}
