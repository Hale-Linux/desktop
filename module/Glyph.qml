/*
    One thin line drawing. The line keeps its width at every size.
*/
import QtQuick
import QtQuick.Shapes
import "Glyphs.js" as Glyphs

Item {
    id: glyph

    property string name
    property real size: 24
    property real stroke: 1.5
    property color color: Look.text2
    readonly property var drawing: Glyphs.has(name) ? Glyphs.all[name] : ({})

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: glyph.size
        height: glyph.size
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            scale: Qt.size(glyph.size / 24, glyph.size / 24)
            strokeColor: glyph.color
            strokeWidth: glyph.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: glyph.drawing.line ?? "" }
        }
        ShapePath {
            scale: Qt.size(glyph.size / 24, glyph.size / 24)
            strokeWidth: -1
            fillColor: glyph.color
            PathSvg { path: glyph.drawing.fill ?? "" }
        }
    }
}
