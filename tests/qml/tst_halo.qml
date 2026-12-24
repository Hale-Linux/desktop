import QtQuick
import QtTest
import "../../wallpapers/org.halelinux.wallpaper/contents/ui" as Paper

// The great ring over a picture says the same as the small one on the strip.
Item {
    width: 800
    height: 600

    Component {
        id: ring
        Paper.Halo { width: 800; height: 600 }
    }

    TestCase {
        name: "Halo"
        when: windowShown

        function test_fromRest_data() {
            return ["working", "waiting", "failed"].map(phase => ({ tag: phase }));
        }
        function test_fromRest(row) {
            const halo = createTemporaryObject(ring, parent);
            halo.phase = row.tag;
            compare(halo.said, row.tag);
            // while it fades it is still the same
            halo.phase = "idle";
            compare(halo.said, row.tag);
        }

        // It said nothing any more of the second work since the login.
        function test_again() {
            const halo = createTemporaryObject(ring, parent);
            for (const phase of ["working", "idle", "working", "waiting", "working", "failed", "idle", "waiting"]) {
                halo.phase = phase;
                if (phase !== "idle") {
                    compare(halo.said, phase);
                }
            }
        }
    }
}
