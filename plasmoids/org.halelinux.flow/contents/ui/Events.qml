/*
    The events on the page, known by their ids: what stays the same stays on the screen, however
    often the list is read again.
*/
import QtQml.Models

ListModel {
    id: events

    // Every row has `key`, the id, and `text`, the event as JSON.
    function take(list: var): void {
        for (let i = 0; i < list.length; ++i) {
            const key = list[i].id, text = JSON.stringify(list[i]);
            let at = i;
            while (at < count && get(at).key !== key) {
                at += 1;
            }
            if (at === count) {
                insert(i, { key: key, text: text });
                continue;
            }
            if (at !== i) {
                move(at, i, 1);
            }
            if (get(i).text !== text) {
                setProperty(i, "text", text);
            }
        }
        if (count > list.length) {
            remove(list.length, count - list.length);
        }
    }
}
