import QtQuick
import QtQuick.Shapes

Item {
    id: load

    property var past: []
    readonly property var cpu: hale.data.cpu
    onCpuChanged: {
        if (cpu) {
            past = past.concat(cpu.percent).slice(-40);
        }
    }

    function percent(value) {
        const whole = Math.round(value ?? 0);
        return hale.words("%" + whole, whole + "%");
    }

    Text {
        id: words
        x: 16
        y: 12
        text: hale.words("İşlemci ", "Processor ") + load.percent(load.cpu?.percent)
            + hale.words("   Bellek ", "   Memory ") + load.percent(hale.data.memory?.percent)
        color: hale.look.text
        font { family: hale.look.textFont; pixelSize: hale.size(13) }
    }
    Shape {
        id: chart
        anchors { left: parent.left; right: parent.right; top: words.bottom; bottom: parent.bottom; margins: 16 }
        ShapePath {
            strokeColor: hale.look.accent
            strokeWidth: 2
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: load.past.map((value, at) => Qt.point(chart.width * at / 39, chart.height * (1 - value / 100)))
            }
        }
    }
}
