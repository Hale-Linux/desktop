/*
    Running text: Inter with figures of equal width. Never interprets markup.
*/
import QtQuick

Text {
    property int size: 16
    property int weight: Font.Normal

    color: Look.text2
    textFormat: Text.PlainText
    font.family: Look.textFont
    font.pixelSize: size
    font.weight: weight
    font.features: ({ "tnum": 1 })
    lineHeight: wrapMode === Text.NoWrap ? 1 : 1.2
    Accessible.role: Accessible.StaticText
    Accessible.name: text
}
