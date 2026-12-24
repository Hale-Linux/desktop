/*
    Running text: Inter, with figures of equal width where there are figures. Without any the hyphen
    would only stand in too much room. Never interprets markup.
*/
import QtQuick

Text {
    property int size: 16
    property int weight: Font.Normal
    // stands on the strip, which has only so much room
    property bool onStrip: false

    color: Look.text2
    textFormat: Text.PlainText
    font.family: Look.textFont
    font.pixelSize: onStrip ? Math.round(size * Look.stripScale) : Look.type(size)
    font.weight: weight
    font.features: /[0-9]/.test(text) ? { "tnum": 1 } : {}
    lineHeight: wrapMode === Text.NoWrap ? 1 : 1.2
    Accessible.role: Accessible.StaticText
    Accessible.name: text
}
