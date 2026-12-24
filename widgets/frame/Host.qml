/*
    One widget: its surface, what it stands on, and what a person does with it. Dragging moves it, its
    lower right corner makes it larger, a right click opens the menu. A widget with something to press is
    moved after "Move and resize" in the menu, so that its own buttons and sliders stay its own.
*/
pragma ComponentBehavior: Bound

import QtQuick
import "Form.js" as Form
import "Place.js" as Place

Surface {
    id: host

    required property var placed
    required property var frame

    readonly property var form: Form.read(placed.form, frame.design, frame.day)
    readonly property var look: Form.look(placed.form, frame.design, frame.day)
    readonly property bool turkish: Qt.locale().name.startsWith("tr")
    readonly property var area: Place.area(Screen.width, Screen.height, frame.design.strip)
    readonly property bool large: placed.width > 900 || placed.height > 700
    readonly property bool clicks: placed.manifest.clicks === true
    readonly property var least: ({ width: Math.max(40, placed.manifest.size?.least?.width ?? 0), height: Math.max(24, placed.manifest.size?.least?.height ?? 0) })
    // The shadow needs room, as far as a surface may be that large.
    readonly property int around: large ? 0 : Math.max(0, Math.min(Form.reach(form.shadow), Math.floor((900 - box.width) / 2), Math.floor((700 - box.height) / 2)))
    readonly property string heading: (turkish ? placed.manifest.title?.tr : placed.manifest.title?.en) || placed.id

    // where it stands, and where it is being taken
    readonly property var box: Place.rect(placed, area)
    property var goal: null
    property bool arranging: false
    property string trouble: placed.stopped === true ? "stopped" : ""
    property Item content: null
    property string loaded: ""
    property var ghost: null
    property var menu: null

    above: placed.layer === "above"
    passes: large && !clicks && !arranging && trouble === ""
    at: Qt.point(box.x - around, box.y - around)
    width: box.width + 2 * around
    height: box.height + 2 * around
    visible: true

    function say(message: var): void {
        message.id = placed.id;
        frame.say(message);
    }
    function receive(message: var): void {
        if (message.kept !== undefined) {
            hale.kept = message.kept;
        }
        if (message.data !== undefined) {
            hale.data = Object.assign({}, hale.data, message.data);
        }
        if (loaded !== placed.hash && placed.stopped !== true) {
            load();
        }
    }
    // The first data and the kept values are there before the widget is.
    function load(): void {
        content?.destroy();
        content = null;
        loaded = placed.hash;
        trouble = "";
        const report = { op: "loaded", name: placed.hash };
        const component = Qt.createComponent("file:///widgets/" + placed.hash + "/main.qml", Component.PreferSynchronous);
        const made = component.status === Component.Ready ? component.createObject(space) : null;
        if (made instanceof Item) {
            made.anchors.fill = space;
            content = made;
        } else {
            made?.destroy();
            trouble = "failed";
            Object.assign(report, Form.mistake(made ? "main.qml:1: The outermost thing of a widget has to be an Item." : component.errorString()));
        }
        say(report);
    }
    function leave(): void {
        ghost?.destroy();
        menu?.destroy();
        destroy();
    }

    function drag(to: var): void {
        goal = to;
        if (!ghost) {
            ghost = ghosts.createObject(null, { above: above, ink: look.accent, corner: form.corners[0], at: Qt.point(to.x, to.y), width: to.width, height: to.height });
        }
        ghost.at = Qt.point(to.x, to.y);
        ghost.width = to.width;
        ghost.height = to.height;
    }
    function drop(): void {
        ghost?.destroy();
        ghost = null;
        if (goal) {
            const place = Place.anchored(goal, area);
            placed = Object.assign({}, placed, place);
            say({ op: "place", place: place });
        }
        goal = null;
    }
    function openMenu(x: real, y: real): void {
        menu?.destroy();
        const word = hale.words, ask = trouble ? [word("Onar…", "Repair…"), "repair"] : [word("Değiştir…", "Change…"), "change"];
        const move = arranging ? [word("Bitti", "Done"), "done"] : [word("Taşı ve boyutlandır", "Move and resize"), "arrange"];
        menu = menus.createObject(null, { above: above, look: look, choices: [move, ask, [word("Kaldır", "Remove"), "remove"]] });
        menu.at = Qt.point(Math.max(0, Math.min(Screen.width - menu.width, host.at.x + x)), Math.max(0, Math.min(area.top + area.height - menu.height, host.at.y + y)));
    }
    function choose(what: string): void {
        menu?.destroy();
        menu = null;
        const name = heading === placed.id ? "\"" + heading + "\"" : "\"" + heading + "\" (" + placed.id + ")";
        switch (what) {
        case "arrange":
            arranging = true;
            break;
        case "done":
            arranging = false;
            break;
        case "change":
            say({ op: "ask", text: hale.words(name + " widget'ını şöyle değiştir: ", "Change the widget " + name + " like this: ") });
            break;
        case "repair":
            say({ op: "ask", text: hale.words(name + " widget'ı çalışmıyor, onar", "The widget " + name + " does not work, repair it") });
            break;
        case "remove":
            say({ op: "remove" });
            break;
        }
    }

    readonly property Component ghosts: Ghost {}
    readonly property Component menus: Menu {
        id: sheet
        onChosen: what => host.choose(what)
        onLeft: {
            host.menu = null;
            sheet.destroy();
        }
    }
    readonly property Hale hale: Hale {
        look: host.look
        turkish: host.turkish
        hours: host.frame.design.strip.clock
        seconds: host.placed.manifest.seconds === true
        send: message => host.say(message)
    }

    Item {
        id: whole
        anchors { fill: parent; margins: host.around }

        Card {
            anchors.fill: parent
            form: host.form
        }
        Item {
            id: space
            anchors.fill: parent
            clip: true
            visible: host.trouble === ""
        }
        Text {
            anchors { fill: parent; margins: 10 }
            visible: host.trouble !== ""
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: host.hale.words("Bu widget şu an çalışmıyor. Onartmak için sağ tıkla.", "This widget is not working right now. Right-click to have it repaired.")
            color: host.look.text2
            font { family: host.look.textFont; pixelSize: host.hale.size(13) }
        }
        // over the widget while it is arranged, so that nothing in it is pressed by accident
        Rectangle {
            anchors.fill: parent
            visible: host.arranging
            color: Qt.alpha(host.look.accent, 0.06)
            border { width: 2; color: host.look.accent }
            radius: Math.min(host.form.corners[0], height / 2)
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton }
        }

        HoverHandler { id: over }
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: point => host.openMenu(point.scenePosition.x, point.scenePosition.y)
        }
        DragHandler {
            target: null
            enabled: !host.clicks || host.arranging || host.trouble !== ""
            onActiveTranslationChanged: {
                if (active) {
                    host.drag({ x: Math.round(host.box.x + activeTranslation.x), y: Math.round(host.box.y + activeTranslation.y), width: host.box.width, height: host.box.height });
                }
            }
            onActiveChanged: {
                if (!active) {
                    host.drop();
                }
            }
        }
        Item {
            anchors { right: parent.right; bottom: parent.bottom }
            width: 20
            height: 20
            visible: (over.hovered || pull.active) && (!host.clicks || host.arranging)
            Rectangle { x: 5; y: 13; width: 10; height: 2; color: host.look.text3 }
            Rectangle { x: 13; y: 5; width: 2; height: 10; color: host.look.text3 }
            HoverHandler { cursorShape: Qt.SizeFDiagCursor }
            DragHandler {
                id: pull
                target: null
                onActiveTranslationChanged: {
                    if (active) {
                        host.drag(Place.resized(host.box, activeTranslation, host.least, host.area));
                    }
                }
                onActiveChanged: {
                    if (!active) {
                        host.drop();
                    }
                }
            }
        }
    }
}
