import QtQuick
import QtTest
import org.halelinux.desktop as Hale
import "../../plasmoids/org.halelinux.field/contents/ui" as Field

// What Memo did so far, in two columns.
Item {
    width: 800
    height: 600

    Field.Cursor {
        id: keys
    }
    Component {
        id: maker
        Field.Steps {
            width: 716
            cursor: keys
        }
    }

    TestCase {
        name: "Steps"
        when: windowShown

        function step(name: string): var {
            return { name: name, found: "Sürüm 0.1, güncel.", state: "done" };
        }

        // the names of the steps on the screen
        function names(steps: Item): var {
            const found = [];
            for (const line of steps.children) {
                for (const item of line.children) {
                    if (item.objectName === "name") {
                        found.push(item);
                    }
                }
            }
            return found;
        }

        function test_oneLine_data(): var {
            return [
                { tag: "short", names: ["Kayıtları okudu"], width: 716, lines: 1, column: 164 },
                { tag: "restore point", names: ["Kayıtları okudu", "Geri dönüş noktası aldı", "Sistem sürümüne baktı"], width: 716, lines: 1 },
                { tag: "the longest", names: ["Yazılım yöneticisini açılıştan çıkarıyor"], width: 716, lines: 1 },
                { tag: "no room", names: ["Yazılım yöneticisini açılıştan çıkarıyor"], width: 360, lines: 2, column: 165 }
            ];
        }
        function test_oneLine(data: var): void {
            const steps = createTemporaryObject(maker, this, { width: data.width, list: data.names.map(step) }) as Field.Steps;
            const all = names(steps);
            compare(all.length, data.names.length);
            for (const name of all) {
                compare(name.lineCount, data.lines);
                compare(name.width, steps.column);
            }
            if (data.column) {
                compare(steps.column, data.column);
            }
            verify(steps.column <= data.width / 2);
        }

        // The ring once hung outside of the sheet.
        function test_ringInside(): void {
            const list = [step("Kayıtları okudu"), { name: "Bluetooth'u yeniden başlatıyor", found: "", state: "working" }, { name: "Olmadı", found: "", state: "failed" }];
            const steps = createTemporaryObject(maker, this, { list: list }) as Field.Steps;
            const phases = [];
            for (const line of steps.children) {
                const ring = Array.from(line.children).find(item => item.objectName === "ring");
                const name = Array.from(line.children).find(item => item.objectName === "name");
                if (ring) {
                    verify(ring.x >= 0 && ring.y >= 0);
                    verify(ring.x + ring.width < name.x);
                    phases.push(ring.phase);
                }
            }
            compare(phases, ["idle", "working", "failed"]);
        }
    }
}
