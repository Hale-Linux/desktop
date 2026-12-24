import QtTest
import org.halelinux.desktop as Hale

TestCase {
    name: "Marks"

    readonly property var look: ({ strong: "#ffffff", dim: "#999999", link: "#cc9966", code: "Mono", line: 23 })

    function plain(html) {
        return html.replace(/<[^>]*>/g, "");
    }

    function test_inline_data() {
        return [
            { tag: "bold", text: "a **b** c", want: 'a <b style="color:#ffffff">b</b> c' },
            { tag: "italic", text: "*a* _b_", want: "<i>a</i> <i>b</i>" },
            { tag: "names stay names", text: "2*3*4 snake_case_name", want: "2*3*4 snake_case_name" },
            { tag: "escaped", text: "\\*a\\*", want: "*a*" },
            { tag: "still arriving", text: "a **b", want: "a **b" },
            { tag: "strike", text: "~~a~~", want: "<s>a</s>" },
            { tag: "line", text: "a\nb", want: "a<br/>b" }
        ];
    }
    function test_inline(row) {
        compare(Hale.Marks.inline(row.text, look), row.want);
    }

    // Nothing from an answer may reach Qt as HTML, as a picture or as a link to a program.
    function test_hostile_data() {
        return [
            { tag: "html", text: '<img src="http://x/y"><b>a</b>' },
            { tag: "html in code", text: '`<img src=x>`' },
            { tag: "html in a block", text: '```\n<img src=x>\n```' },
            { tag: "html in a table", text: '| <img src=x> |' },
            { tag: "picture", text: "![a](http://x/y.png)" },
            { tag: "script", text: "[a](javascript:alert(1))" },
            { tag: "file", text: "[a](file:///etc/passwd)" },
            { tag: "break out of the address", text: '[a](https://x/"><img src=y>)' },
            { tag: "own marks", text: "\uE0000\uE001 <img src=x>" }
        ];
    }
    function test_hostile(row) {
        const html = Hale.Marks.html(row.text, look);
        verify(!/<img/i.test(html), html);
        verify(!/href="(?!https?:|mailto:)/.test(html), html);
        const tags = html.match(/<\/?[a-z]+/g) ?? [];
        for (const tag of tags) {
            verify(["p", "b", "i", "s", "a", "br", "span", "table", "tr", "td"].includes(tag.replace(/[<\/]/g, "")), tag);
        }
    }

    function test_plain_data() {
        return [
            { tag: "marks", text: "**Bitti**, `ayar` *geri* geldi", want: "Bitti, ayar geri geldi" },
            { tag: "list", text: "# Hava\n- sis\n- yağmur", want: "Hava\nsis\nyağmur" },
            { tag: "link", text: "[Hale](https://hale.example/a)", want: "Hale" },
            { tag: "signs", text: "a < b && c > \"d\"", want: "a < b && c > \"d\"" },
            { tag: "code", text: "```\nls <a>\n```", want: "ls <a>" },
            { tag: "table", text: "| a | b |\n|---|---|\n| 1 | 2 |", want: "a, b\n1, 2" }
        ];
    }
    function test_plain(row) {
        compare(Hale.Marks.plain(row.text), row.want);
    }

    function test_links() {
        const one = Hale.Marks.inline("[Hale](https://hale.example/a?b=1&c=2)", look);
        verify(one.includes('href="https://hale.example/a?b=1&amp;c=2"'), one);
        compare(plain(one), "Hale");
        const bare = Hale.Marks.inline("bak: https://hale.example/a_b_c.", look);
        verify(bare.includes('href="https://hale.example/a_b_c"'), bare);
        verify(bare.endsWith("</a>."), bare);
    }

    function test_blocks() {
        const found = Hale.Marks.blocks("# T\ngiriş\ndevamı\n\n- bir\n  sürüyor\n  - iki\n1) üç\n\n| a | b |\n|---|:-:|\n| 1 | 2 |\n---\n> söz\n```\nx  y\n\nz");
        compare(found.map(block => block.kind).join(), "heading,text,item,item,item,table,quote,code");
        compare(found[1].lines.length, 2);
        compare(found[2].lines.join(" "), "bir sürüyor");
        compare(found[3].level, 1);
        compare(found[4].sign, "1.");
        compare(found[5].rows.length, 2);
        compare(found[7].lines.join("|"), "x  y||z");
    }

    function test_whole() {
        compare(Hale.Marks.html("", look), "");
        const html = Hale.Marks.html("bir\n\n- iki", look);
        compare(plain(html), "bir•iki");
        verify(html.startsWith('<p style="margin-top:0px'), html);
    }
}
