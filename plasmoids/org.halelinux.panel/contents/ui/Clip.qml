/*
    The clipboard, for a text that goes in and a picture that comes out.
*/
import QtQuick
import org.kde.kquickcontrolsaddons as Addons

Addons.Clipboard {
    id: self

    function put(text: string): void {
        content = text;
    }
    // A text that can also be had as a picture, as from a table, is meant as a text.
    function hasPicture(): bool {
        const all = Array.from(formats, String);
        return all.some(format => format.startsWith("image/")) && !all.includes("text/plain") && !all.includes("text/uri-list");
    }
}
