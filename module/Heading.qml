/*
    Headings: Schibsted Grotesk, slightly tight, a little lighter when very large.
*/
import QtQuick

Text {
    property int size: 26

    color: Look.text
    textFormat: Text.PlainText
    font.family: Look.headingFont
    font.pixelSize: Look.type(size)
    font.weight: size > 60 ? Font.Medium : Font.DemiBold
    font.letterSpacing: Look.type(size) * Look.tracking
    lineHeight: 0.95
    Accessible.role: Accessible.Heading
    Accessible.name: text
}
