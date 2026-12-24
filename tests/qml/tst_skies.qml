import QtQml
import QtTest
import org.halelinux.desktop as Hale

TestCase {
    name: "Skies"

    QtObject { id: one }
    QtObject { id: two }

    function cleanup() {
        Hale.Skies.tell(one, "", false);
        Hale.Skies.tell(two, "", false);
    }
    // Without a word of a sky nobody knows what is behind the strip.
    function test_nothingKnown() {
        verify(!Hale.Skies.clear("DP-1", false));
    }
    function test_eachScreen() {
        Hale.Skies.tell(one, "DP-1", false);
        Hale.Skies.tell(two, "DP-2", true);
        verify(Hale.Skies.clear("DP-1", false));
        verify(!Hale.Skies.clear("DP-1", true));
        verify(Hale.Skies.clear("DP-2", true));
    }
    function test_changes() {
        Hale.Skies.tell(one, "DP-1", false);
        Hale.Skies.tell(one, "DP-1", true);
        compare(Hale.Skies.skies.length, 1);
        verify(!Hale.Skies.clear("DP-1", false));
        Hale.Skies.tell(one, "", true);
        verify(!Hale.Skies.clear("DP-1", true));
    }
}
