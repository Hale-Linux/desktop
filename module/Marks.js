// Basic Markdown, turned into the small part of HTML that Qt can lay out. Answers may come from the
// network, so nothing in them is passed on as it is: pictures would be fetched without asking and HTML
// could draw anything. While an answer is still arriving its last mark is often open; an open mark
// stays visible as what it is, only an open block of code counts as one.
.pragma library
.import "Format.js" as Format

function escape(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

// The marks inside a paragraph. `look` has the colours and the family for code.
function inline(text, look) {
    // finished pieces wait here, so that no later step looks for marks in them
    const kept = [];
    const keep = html => "\uE000" + (kept.push(html) - 1) + "\uE001";
    const link = (label, address) => Format.isSafeLink(address)
        ? keep(`<a href="${escape(address)}" style="color:${look.link}; text-decoration:none">`) + label + keep("</a>") : label;
    let s = String(text).replace(/[\uE000\uE001]/g, "");

    s = s.replace(/(`+)([^`]|[^`][\s\S]*?[^`])\1(?!`)/g, (m, ticks, code) =>
        keep(`<span style="font-family:'${look.code}'; font-size:${look.small}px; color:${look.strong}">${escape(code.trim())}</span>`));
    s = s.replace(/\\([\\`*_{}\[\]()#+\-.!~>|])/g, (m, sign) => keep(escape(sign)));
    s = s.replace(/!\[([^\]]*)\]\([^)]*\)/g, "$1");
    s = s.replace(/\[([^\]]+)\]\(\s*<?((?:[^()\s>]|\([^()\s]*\))+)>?[^)]*\)/g, (m, label, address) => link(label, address));
    s = s.replace(/<(https?:\/\/[^\s>]+)>/g, (m, address) => link(keep(escape(address)), address));
    s = s.replace(/(^|[\s(])(https?:\/\/[^\s<>()]*[^\s<>().,;:!?'"*_])/g, (m, before, address) => before + link(keep(escape(address)), address));
    s = escape(s);
    s = s.replace(/\*\*(?=\S)([\s\S]*?\S)\*\*/g, `<b style="color:${look.strong}">$1</b>`);
    s = s.replace(/(^|[\s(])__(?=\S)([\s\S]*?\S)__(?=$|[\s.,;:!?)])/g, `$1<b style="color:${look.strong}">$2</b>`);
    s = s.replace(/~~(?=\S)([\s\S]*?\S)~~/g, "<s>$1</s>");
    s = s.replace(/(^|[\s("'“>])\*(?=[^\s*])([^*]*[^\s*])\*(?!\*)/g, "$1<i>$2</i>");
    s = s.replace(/(^|[\s("'“>])_(?=[^\s_])([^_]*[^\s_])_(?=$|[\s.,;:!?)"'”<])/g, "$1<i>$2</i>");
    s = s.replace(/\n/g, "<br/>");
    return s.replace(/\uE000(\d+)\uE001/g, (m, i) => kept[i]);
}

// The paragraphs, list items, tables and blocks of code of a text, in their order.
function blocks(text) {
    const found = [];
    let open = null;
    const start = block => {
        found.push(block);
        open = block;
    };
    for (const line of String(text).replace(/\r\n?/g, "\n").split("\n")) {
        let m;
        if (open && open.kind === "code" && !open.closed) {
            if (/^\s*(```|~~~)\s*$/.test(line)) {
                open.closed = true;
                open = null;
            } else {
                open.lines.push(line);
            }
        } else if (/^\s*(```|~~~)/.test(line)) {
            start({ kind: "code", lines: [] });
        } else if (/^\s*$/.test(line) || /^\s{0,3}([-*_])(\s*\1){2,}\s*$/.test(line)) {
            open = null;
        } else if ((m = /^\s{0,3}(#{1,6})\s+(.*?)\s*#*\s*$/.exec(line))) {
            start({ kind: "heading", lines: [m[2]] });
            open = null;
        } else if ((m = /^(\s*)([-*+]|\d{1,3}[.)])\s+(.*)$/.exec(line))) {
            start({ kind: "item", level: Math.min(3, Math.floor(m[1].replace(/\t/g, "    ").length / 2)),
                sign: /\d/.test(m[2]) ? m[2].replace(")", ".") : "•", lines: [m[3]] });
        } else if (/^\s*\|.*\|\s*$/.test(line)) {
            if (!open || open.kind !== "table") {
                start({ kind: "table", rows: [] });
            }
            if (!/^[\s|:-]+$/.test(line)) {
                open.rows.push(line.trim().slice(1, -1).split("|").map(cell => cell.trim()));
            }
        } else if ((m = /^\s{0,3}>\s?(.*)$/.exec(line))) {
            if (open && open.kind === "quote") {
                open.lines.push(m[1]);
            } else {
                start({ kind: "quote", lines: [m[1]] });
            }
        } else if (open && open.kind !== "table") {
            open.lines.push(line.trim());
        } else {
            start({ kind: "text", lines: [line.trim()] });
        }
    }
    return found.filter(block => block.kind !== "table" || block.rows.length > 0);
}

// The words alone, for a screen reader.
function plain(text) {
    const bare = { strong: "", dim: "", link: "", code: "", line: 0 };
    const words = part => inline(part, bare).replace(/<br\/>/g, "\n").replace(/<[^>]*>/g, "")
        .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&amp;/g, "&");
    return blocks(text).map(block => block.kind === "code" ? block.lines.join("\n")
        : block.kind === "table" ? block.rows.map(row => row.map(words).join(", ")).join("\n")
        : words(block.lines.join("\n"))).join("\n");
}

function html(text, look) {
    const list = blocks(text);
    const style = above => `margin-top:${above}px; margin-bottom:0px; line-height:${look.line}px`;
    return list.map((block, i) => {
        const before = list[i - 1];
        const above = !before ? 0 : block.kind === "item" && before.kind === "item" ? 5 : before.kind === "heading" ? 4 : 11;
        const words = block.lines ? inline(block.lines.join("\n"), look) : "";
        switch (block.kind) {
        case "heading":
            return `<p style="${style(above)}; font-weight:600; color:${look.strong}">${words}</p>`;
        case "item":
            return `<table cellspacing="0" cellpadding="0" style="margin-top:${above}px"><tr>`
                + `<td width="${20 * block.level}"></td><td width="${block.sign === "•" ? 16 : 24}"><p style="${style(0)}; color:${look.dim}">${block.sign}</p></td>`
                + `<td><p style="${style(0)}">${words}</p></td></tr></table>`;
        case "quote":
            return `<p style="${style(above)}; margin-left:16px; color:${look.dim}">${words}</p>`;
        case "code":
            return `<p style="${style(above)}; margin-left:16px; white-space:pre-wrap; font-family:'${look.code}'; font-size:${look.tiny}px; color:${look.strong}">`
                + `${block.lines.map(escape).join("<br/>")}</p>`;
        case "table":
            return `<table cellspacing="0" cellpadding="0" style="margin-top:${above}px">` + block.rows.map((row, r) =>
                "<tr>" + row.map(cell => `<td style="padding-right:24px; padding-bottom:4px"><p style="${style(0)}${r === 0 ? `; color:${look.dim}` : ""}">`
                    + `${inline(cell, look)}</p></td>`).join("") + "</tr>").join("") + "</table>";
        }
        return `<p style="${style(above)}">${words}</p>`;
    }).join("");
}
