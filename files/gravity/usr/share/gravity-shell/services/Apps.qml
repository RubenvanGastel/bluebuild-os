pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The installed apps and a forgiving search over them, for the launcher. As GNOME's search,
// an app is found by its name, what it is ("Web Browser"), its keywords and its id, in
// English and in Dutch (and the shell's language) whatever language the session is in, so
// "files", "bestanden", "explore" and "nautilus" all find Files. Every word typed has to
// match something; a word may match the start of a word, anywhere in a name, its letters in
// order ("ffx" for Firefox) or with a typo ("nautlius"). Apps launched often come first.
// Each app also knows where it comes from (a Flatpak, an AppImage or the system's own
// packages), for the launcher's badges.
Singleton {
    id: root

    // Visible apps (DesktopEntry), as Quickshell reads them in the session's language.
    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay)

    // Desktop file id -> { names, generic, keywords }: their Name, GenericName and Keywords in
    // English, Dutch and the shell's language, read from the desktop files themselves
    // (Quickshell only gives the session's language).
    property var extra: ({})
    // Desktop file id -> times launched from the launcher.
    property var counts: ({})
    // What search() goes through: an entry for each app with its texts, ready to compare.
    property var index: []
    // Desktop file id -> "flatpak", "appimage", "system" (installed with the distribution's
    // package manager, under /usr/share) or "" (anything else, e.g. exported from a container).
    property var sources: ({})

    // The distribution, from /etc/os-release: its logo marks system packages, as each has
    // its own package manager (rpm, deb, pacman, ...).
    property string osId: ""
    property string osLike: ""
    property string osName: ""

    FileView {
        path: "/etc/os-release"
        blockLoading: true
        printErrors: false
        onLoaded: {
            const v = {};
            for (const line of text().split("\n")) {
                const m = line.match(/^([A-Z_]+)=(.*)$/);
                if (m)
                    v[m[1]] = m[2].replace(/^["']|["']$/g, "");
            }
            root.osId = v.ID ?? "";
            root.osLike = v.ID_LIKE ?? "";
            root.osName = (v.NAME ?? "").replace(/\s*(GNU\/)?Linux$/i, "");
        }
    }

    // Symbols Nerd Font logos by os-release ID (ID_LIKE when the ID itself has none).
    readonly property var distroLogos: ({
            fedora: "\u{f30a}",
            arch: "\u{f303}",
            debian: "\u{f306}",
            ubuntu: "\u{f31b}",
            opensuse: "\u{f314}",
            "opensuse-tumbleweed": "\u{f314}",
            "opensuse-leap": "\u{f314}",
            suse: "\u{f314}",
            nixos: "\u{f313}",
            linuxmint: "\u{f30e}",
            manjaro: "\u{f312}",
            centos: "\u{f304}",
            rhel: "\u{f316}",
            alpine: "\u{f300}",
            gentoo: "\u{f30d}",
            endeavouros: "\u{f322}",
            pop: "\u{f32a}",
            almalinux: "\u{f31d}",
            rocky: "\u{f32b}",
            void: "\u{f32e}"
        })
    readonly property string distroLogo: distroLogos[osId] ?? osLike.split(" ").map(l => distroLogos[l]).find(l => l) ?? "\u{f31a}"

    // The badge for an app's source, or null (none, or badges are off in the settings).
    function badge(id: string): var {
        const s = Config.launcherBadges ? sources[id] ?? "" : "";
        if (s === "flatpak")
            return { icon: "\u{f324}", label: "Flatpak" };
        if (s === "appimage")
            return { icon: "\u{f01a7}", label: "AppImage" };
        if (s === "system")
            return { icon: distroLogo, label: osName || I18n.tr("System") };
        return null;
    }

    // Where an app comes from, by its desktop file's folder and what it runs.
    function sourceOf(entry: var, file: string, command: var): string {
        const exec = (entry.execString ?? "") + " " + command.join(" ");
        if (file.includes("/flatpak/exports/") || /(^|\/)flatpak$/.test(command[0] ?? ""))
            return "flatpak";
        if (/\.appimage\b/i.test(exec))
            return "appimage";
        if (/^\/usr\/share\/applications\//.test(file))
            return "system";
        return "";
    }

    onAppsChanged: rescan.restart()
    onExtraChanged: rebuild()
    Component.onCompleted: rescan.restart()

    // Apps come and go in bursts (an install drops several files); scan once they settle.
    Timer {
        id: rescan

        interval: 300
        onTriggered: {
            root.rebuild();
            scan.running = true;
        }
    }

    // Prints "path<TAB>key<TAB>value" for Name, GenericName, X-GNOME-FullName and Keywords
    // in the [Desktop Entry] section of every desktop file, untranslated or in en, nl or $1.
    Process {
        id: scan

        command: ["sh", "-c", `
            IFS=:
            for d in "\${XDG_DATA_HOME:-$HOME/.local/share}" \${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
                [ -d "$d/applications" ] && find -L "$d/applications" -name '*.desktop' -type f
            done | tr '\\n' '\\0' | xargs -0 -r awk -v lang="$1" '
                FNR == 1 { s = 0 }
                /^\\[/ { s = ($0 == "[Desktop Entry]"); next }
                s && match($0, /^(Name|GenericName|X-GNOME-FullName|Keywords)(\\[[^]]*\\])?=/) {
                    key = substr($0, 1, RLENGTH - 1); val = substr($0, RLENGTH + 1); loc = ""
                    i = index(key, "[")
                    if (i) { loc = substr(key, i + 1, length(key) - i - 1); key = substr(key, 1, i - 1) }
                    sub(/[_@.].*/, "", loc)
                    if (loc == "" || loc == "en" || loc == "nl" || loc == lang)
                        print FILENAME "\\t" key "\\t" val
                }'
        `, "sh", I18n.code]

        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const line of text.split("\n")) {
                    const [path, key, value] = line.split("\t");
                    if (!value)
                        continue;
                    // As the spec makes ids: the path under applications/, "/" -> "-".
                    const at = path.lastIndexOf("/applications/");
                    const id = path.slice(at + 14).replace(/\.desktop$/, "").replace(/\//g, "-");
                    // The first of two files with one id wins (XDG_DATA_HOME before the rest).
                    const e = out[id] ?? (out[id] = {
                            names: [],
                            generic: [],
                            keywords: [],
                            from: path
                        });
                    if (e.from !== path)
                        continue;
                    if (key === "Keywords")
                        e.keywords.push(...value.split(";"));
                    else
                        (key === "GenericName" ? e.generic : e.names).push(value);
                }
                root.extra = out;
            }
        }
    }

    // Words for kinds of app (their desktop categories) that people search by but apps
    // seldom list: "explorer" finds the file manager, "browser" the browser, and so on.
    readonly property var categoryWords: ({
            FileManager: "files file manager explorer finder bestanden bestandsbeheer verkenner",
            WebBrowser: "browser web internet webbrowser",
            TerminalEmulator: "terminal console shell command line prompt cmd opdrachtregel",
            TextEditor: "text editor notepad kladblok tekstverwerker",
            Settings: "settings instellingen preferences control panel configuratiescherm",
            Calculator: "calculator rekenmachine",
            Email: "mail email e-mail post",
            Music: "music muziek",
            Video: "video film movies",
            Photography: "photos foto's afbeeldingen pictures",
            Office: "office kantoor",
            Game: "games spellen",
            Monitor: "task manager taakbeheer system monitor",
            PackageManager: "software store apps winkel install installeren",
            Chat: "chat messages berichten",
            InstantMessaging: "chat messages berichten"
        })

    // Lower case without accents, so "e" finds "é".
    function norm(s: string): string {
        return (s ?? "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").trim();
    }

    function words(s: string): var {
        return s.split(/[\s\-_.,;:()\/'"!?&+]+/).filter(w => w !== "");
    }

    function rebuild(): void {
        const list = [];
        const seen = {};
        const from = {};
        for (const a of apps) {
            if (seen[a.id])
                continue;
            seen[a.id] = true;
            const x = extra[a.id] ?? { names: [], generic: [], keywords: [] };
            const uniq = arr => [...new Set(arr.map(norm).filter(s => s !== ""))];
            const idWords = words(norm(a.id));
            const command = Array.from(a.command ?? []);
            const program = norm((command[0] === "flatpak" ? "" : command[0] ?? "").split("/").pop());
            from[a.id] = sourceOf(a, x.from ?? "", command);
            const kinds = Array.from(a.categories ?? []).map(c => categoryWords[c] ?? "").join(" ");
            list.push({
                entry: a,
                id: a.id,
                sortName: norm(a.name),
                // Names: matched hardest, and with letters skipped.
                primary: uniq([a.name, ...x.names, idWords[idWords.length - 1] ?? ""]),
                // What it is and what it's for.
                secondary: uniq([a.genericName, ...x.generic, ...Array.from(a.keywords ?? []), ...x.keywords, a.startupClass, program, a.id, ...words(kinds)]),
                // Its description and categories: only plain matches, weighed lightly.
                tertiary: uniq([a.comment, ...Array.from(a.categories ?? [])])
            });
        }
        list.sort((p, q) => p.sortName.localeCompare(q.sortName));
        index = list;
        sources = from;
    }

    // Edits (insert, delete, change, swap two neighbours) to turn a into b.
    function distance(a: string, b: string): int {
        const d = [];
        for (let i = 0; i <= a.length; i++) {
            d.push([i]);
            for (let j = 1; j <= b.length; j++)
                d[i].push(i === 0 ? j : 0);
        }
        for (let i = 1; i <= a.length; i++)
            for (let j = 1; j <= b.length; j++) {
                const cost = a[i - 1] === b[j - 1] ? 0 : 1;
                d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost);
                if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1])
                    d[i][j] = Math.min(d[i][j], d[i - 2][j - 2] + 1);
            }
        return d[a.length][b.length];
    }

    // A word typed with a typo or two: the start of `w` is that close to `t`. Same first
    // letter, as people seldom get that wrong.
    function nearly(w: string, t: string): bool {
        if (w[0] !== t[0] || w.length < t.length - 1)
            return false;
        const most = t.length >= 7 ? 2 : 1;
        for (let n = t.length - 1; n <= t.length + 1; n++)
            if (n <= w.length && distance(w.slice(0, n), t) <= most)
                return true;
        return false;
    }

    // `t`'s letters in order in `s` ("ffx" in "firefox"): the closer together, the better.
    function scattered(s: string, t: string): real {
        let i = 0, first = -1, prev = -1, gaps = 0;
        for (let k = 0; k < s.length && i < t.length; k++) {
            if (s[k] !== t[i])
                continue;
            if (first < 0)
                first = k;
            else if (k > prev + 1)
                gaps++;
            prev = k;
            i++;
        }
        if (i < t.length)
            return 0;
        return Math.max(12, 45 - 3 * (prev - first + 1 - t.length) - 4 * gaps - first);
    }

    // How well the typed word `t` matches text `s` (0 = not at all).
    function score(s: string, t: string, loose: bool): real {
        if (s === t)
            return 100;
        if (s.startsWith(t))
            return 92 - Math.min(8, (s.length - t.length) * 0.25);
        const ws = words(s);
        if (ws.some(w => w.startsWith(t)))
            return 80;
        if (t.length >= 2 && s.includes(t))
            return 60;
        if (!loose)
            return 0;
        if (t.length >= 4 && ws.some(w => nearly(w, t)))
            return 35;
        return 0;
    }

    function termScore(item: var, t: string): real {
        let best = 0;
        for (const s of item.primary) {
            best = Math.max(best, score(s, t, true));
            if (t.length >= 3)
                best = Math.max(best, scattered(s, t));
        }
        if (best >= 80)
            return best;
        for (const s of item.secondary)
            best = Math.max(best, 0.75 * score(s, t, true));
        for (const s of item.tertiary)
            best = Math.max(best, 0.4 * score(s, t, false));
        return best;
    }

    function used(id: string): real {
        const c = counts[id] ?? 0;
        return c > 0 ? Math.min(12, 4 * Math.log(1 + c)) : 0;
    }

    // Apps (DesktopEntry) for what was typed, best first. Nothing typed: all of them, the
    // most used first and then by name.
    function search(query: string): var {
        const terms = norm(query).split(/\s+/).filter(t => t !== "");
        if (terms.length === 0)
            return index.slice().sort((p, q) => (counts[q.id] ?? 0) - (counts[p.id] ?? 0) || p.sortName.localeCompare(q.sortName)).map(i => i.entry);
        const found = [];
        for (const item of index) {
            let total = 0;
            for (const t of terms) {
                const s = termScore(item, t);
                if (s <= 0) {
                    total = 0;
                    break;
                }
                total += s;
            }
            if (total > 0)
                found.push({
                    item: item,
                    score: total / terms.length + used(item.id)
                });
        }
        found.sort((p, q) => q.score - p.score || p.item.sortName.localeCompare(q.item.sortName));
        return found.slice(0, 40).map(f => f.item.entry);
    }

    function launch(entry: var): void {
        const c = Object.assign({}, counts);
        c[entry.id] = (c[entry.id] ?? 0) + 1;
        counts = c;
        save.running = true;
        if (entry.runInTerminal)
            Quickshell.execDetached(["ghostty", "-e", ...Array.from(entry.command)]);
        else
            entry.execute();
    }

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/gravity-shell"

    FileView {
        path: root.stateDir + "/launcher.json"
        printErrors: false
        onLoaded: {
            try {
                root.counts = JSON.parse(text()).counts ?? {};
            } catch (e) {
                root.counts = {};
            }
        }
    }

    Process {
        id: save

        command: ["sh", "-c", 'mkdir -p "$1" && printf "%s\\n" "$2" > "$1/launcher.json.new" && mv "$1/launcher.json.new" "$1/launcher.json"', "sh", root.stateDir, JSON.stringify({
                counts: root.counts
            })]
    }
}
