import QtTest
import "../../wallpapers/org.halelinux.wallpaper/contents/ui/Pictures.js" as Pictures

TestCase {
    name: "Pictures"

    function test_best_data() {
        const all = ["1920x1080.jxl", "3840x2160.jxl", "2560x1600.jxl", "1080x1920.jxl"];
        return [
            { tag: "same", files: all, w: 1920, h: 1080, want: "1920x1080.jxl" },
            { tag: "between", files: all, w: 2560, h: 1440, want: "3840x2160.jxl" },
            { tag: "small", files: all, w: 1366, h: 768, want: "1920x1080.jxl" },
            { tag: "upright", files: all, w: 1440, h: 2560, want: "1080x1920.jxl" },
            { tag: "no sizes", files: ["photo.png"], w: 1920, h: 1080, want: "photo.png" },
            { tag: "none", files: [], w: 1920, h: 1080, want: "" }
        ];
    }
    function test_best(row) {
        compare(Pictures.best(row.files, row.w, row.h), row.want);
    }

    function test_address() {
        compare(Pictures.address("/a b/ç.png"), "file:///a%20b/%C3%A7.png");
        compare(Pictures.address("/usr/share/wallpapers/HaleSea/"), "file:///usr/share/wallpapers/HaleSea");
        compare(Pictures.address("https://example.org/a.png"), "");
        compare(Pictures.address(""), "");
        compare(Pictures.folderOf("/usr/share/wallpapers/HaleSea/"), "HaleSea");
        compare(Pictures.folderOf("/home/a/x.png"), "");
    }
}
