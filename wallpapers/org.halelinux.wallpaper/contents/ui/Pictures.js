// Which file of a wallpaper fits a screen, and what the pictures of Hale are called.
.pragma library

const names = {
    Hale: ["Hale", "Hale"],
    HaleSky: ["Halkasız gökyüzü", "Sky without the ring"],
    HaleEclipse: ["Tutulma", "Eclipse"],
    HaleSea: ["Ufuk", "Horizon"],
    HaleRidges: ["Sırtlar", "Ridges"],
    HaleTrails: ["Yıldız izi", "Star trails"],
    HaleFrost: ["Ayaz", "Frost"]
};

function isFile(place) {
    return /\.(jxl|png|jpe?g|webp|avif|svgz?|heic|bmp|gif)$/i.test(String(place));
}

// An address of a file on this computer. Nothing is fetched from elsewhere.
function address(place) {
    const text = String(place).replace(/\/+$/, "");
    return text.startsWith("file:///") ? text : text.startsWith("/") ? "file://" + text.split("/").map(encodeURIComponent).join("/") : "";
}

// The names are sizes: 1920x1080.jxl. The form of the screen comes first, then enough pixels.
function best(files, width, height) {
    const form = Math.log(width / height);
    let found = "", least = Infinity;
    for (const file of files) {
        const size = /^(\d+)x(\d+)\./.exec(file);
        const w = size ? Number(size[1]) : 1, h = size ? Number(size[2]) : 1;
        const short = Math.max(0, Math.log(Math.max(width / w, height / h)));
        const wasted = Math.max(0, Math.log(Math.min(w / width, h / height)));
        const cost = (size ? 0 : 50) + 4 * Math.abs(Math.log(w / h) - form) + 6 * short + wasted;
        if (cost < least) {
            least = cost;
            found = file;
        }
    }
    return found;
}

// The plain name of what was chosen, to compare it with the folders that are offered.
function folderOf(place) {
    return isFile(place) ? "" : String(place).replace(/\/+$/, "").replace(/^.*\//, "");
}
