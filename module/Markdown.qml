/*
    An answer: basic Markdown, without pictures and without HTML.
*/
import QtQuick
import "Format.js" as Format

TextEdit {
    id: answer

    property string source

    text: Format.safeMarkdown(source)
    textFormat: TextEdit.MarkdownText
    readOnly: true
    selectByMouse: true
    activeFocusOnPress: false
    wrapMode: TextEdit.Wrap
    color: Look.text2
    selectionColor: Look.selection
    selectedTextColor: Look.text
    font.family: Look.textFont
    font.pixelSize: 16
    font.features: ({ "tnum": 1 })
    palette.link: Look.accentText
    Accessible.role: Accessible.StaticText
    Accessible.name: source

    onLinkActivated: link => {
        if (Format.isSafeLink(link)) {
            Qt.openUrlExternally(link);
        }
    }

    HoverHandler {
        cursorShape: answer.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.IBeamCursor
    }
}
