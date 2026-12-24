/*
    An answer: basic Markdown, without pictures and without HTML, that can be selected and copied.
*/
import QtQuick
import "Format.js" as Format
import "Marks.js" as Marks

TextEdit {
    id: answer

    property string source
    property int size: 16
    readonly property var look: ({
        strong: String(Look.text), dim: String(Look.text3), link: String(Look.accentText), code: Look.monoFont, line: Look.type(size * 1.44), small: Look.type(size - 1), tiny: Look.type(size - 2)
    })

    textFormat: TextEdit.RichText
    readOnly: true
    selectByMouse: true
    activeFocusOnPress: false
    wrapMode: TextEdit.Wrap
    color: Look.text2
    selectionColor: Look.selection
    selectedTextColor: Look.text
    font.family: Look.textFont
    font.pixelSize: Look.type(size)
    Accessible.role: Accessible.StaticText
    Accessible.name: Marks.plain(source)

    // An answer arrives in many small pieces. Laying it out for each of them would keep a slow
    // computer busy, so the text follows ten times a second at most.
    function show(): void {
        if (pace.running) {
            pace.late = true;
        } else {
            text = Marks.html(source, look);
            pace.late = false;
            pace.start();
        }
    }
    onSourceChanged: show()
    onLookChanged: show()
    Timer {
        id: pace
        property bool late: false
        interval: 100
        onTriggered: if (late) {
            answer.show();
        }
    }

    onLinkActivated: link => {
        if (Format.isSafeLink(link)) {
            Qt.openUrlExternally(link);
        }
    }

    HoverHandler {
        cursorShape: answer.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.IBeamCursor
    }
}
