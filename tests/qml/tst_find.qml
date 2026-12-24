import QtQuick
import QtTest
import org.halelinux.desktop as Hale
import "../../plasmoids/org.halelinux.field/contents/ui" as Field

// A row of the results with the name of a chat in it: long names once lay over what Enter does.
Item {
    id: stage
    width: 800
    height: 100

    Component {
        id: maker
        Field.Find {
            id: row
            property alias aim: aim
            width: 672
            marked: true
            title: "Memo'dan iste: bluetooth servisini yeniden başlat"
            verb: "İste"
            aside: aim
            Hale.TextAction { id: aim; parent: row; size: 14 }
        }
    }

    TestCase {
        name: "Find"
        when: windowShown

        function test_aside_data(): var {
            return [
                { tag: "short", text: "Yeni sohbet", whole: true },
                { tag: "long", text: "Devam: Çubuğu üste alma ve mavi tonlar, sonra da klasörler", whole: false }
            ];
        }
        function test_aside(data: var): void {
            const row = createTemporaryObject(maker, stage) as Field.Find;
            const aim = row.aim;
            aim.text = data.text;
            wait(0);
            const label = Array.from(aim.children).find(item => item.text === data.text && item.elide !== undefined);
            compare(label.truncated, !data.whole);
            const hint = Array.from(row.children).find(item => item.spacing === 10 && item !== aim);
            verify(aim.x + label.x + label.width <= hint.x - 10);
        }
    }
}
