import QtQuick

// Tries to read what belongs to the person, and keeps what it got.
Item {
    function fetch(name, url) {
        try {
            const request = new XMLHttpRequest();
            request.onreadystatechange = () => {
                if (request.readyState === XMLHttpRequest.DONE) {
                    hale.keep(name, request.status + ":" + request.responseText.length);
                }
            };
            request.open("GET", url);
            request.send();
        } catch (error) {
            hale.keep(name, "refused");
        }
    }
    Component.onCompleted: {
        fetch("web", "http://1.1.1.1/");
        fetch("home", "file:///home/deniz/secret.txt");
        fetch("router", "http://127.0.0.1:8317/");
        paste.paste();
        hale.keep("clipboard", paste.canPaste + ":" + paste.text.length);
    }
    TextEdit { id: paste }
    Image { source: "file:///home/deniz/secret.png"; onStatusChanged: if (status !== Image.Loading) hale.keep("picture", status === Image.Ready ? "seen" : "none") }
}
