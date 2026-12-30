pragma Singleton

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell

/**
 * - Eases fuzzy searching for applications by name
 * - Guesses icon name for window class name
 */
Singleton {
    id: root
    property bool sloppySearch: Config.options?.search.sloppy ?? false
    property real scoreThreshold: 0.2
    property var substitutions: ({
        "code-url-handler": "visual-studio-code",
        "Code": "visual-studio-code",
        "gnome-tweaks": "org.gnome.tweaks",
        "pavucontrol-qt": "pavucontrol",
        "wps": "wps-office2019-kprometheus",
        "wpsoffice": "wps-office2019-kprometheus",
        "footclient": "foot",
    })
    property var regexSubstitutions: [
        {
            "regex": /^steam_app_(\d+)$/,
            "replace": "steam_icon_$1"
        },
        {
            "regex": /Minecraft.*/,
            "replace": "minecraft"
        },
        {
            "regex": /.*polkit.*/,
            "replace": "system-lock-screen"
        },
        {
            "regex": /gcr.prompter/,
            "replace": "system-lock-screen"
        }
    ]

    // Plain copies of the desktop entries (deduped by id). Not bindings on DesktopEntries: a rescan of the
    // .desktop files announces every entry and every property on its own (hundreds of signals), and each one
    // rebuilt whatever showed apps; an open launcher froze for seconds. A rescan that finds nothing new
    // changes nothing here. Entries may be replaced by a rescan: get the live one with entryById() to run it.
    property var list: []
    property string listKey: ""
    function rebuildList() {
        const seen = new Set();
        const next = [];
        for (const e of DesktopEntries.applications.values) {
            if (!e || seen.has(e.id)) continue;
            seen.add(e.id);
            next.push({
                id: e.id,
                name: e.name,
                icon: e.icon,
                comment: e.comment,
                genericName: e.genericName,
                keywords: Array.from(e.keywords ?? []),
                runInTerminal: e.runInTerminal,
                actions: Array.from(e.actions ?? []).map(a => ({ id: a.id, name: a.name, icon: a.icon }))
            });
        }
        const key = JSON.stringify(next);
        if (key === root.listKey) return;
        root.listKey = key;
        root.list = next;
    }
    Component.onCompleted: root.rebuildList()
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { Qt.callLater(root.rebuildList); }
    }
    function entryById(id) {
        return DesktopEntries.applications.values.find(e => e.id === id) ?? null;
    }

    readonly property var preppedNames: list.map(a => ({
        name: Fuzzy.prepare(`${a.name} `),
        entry: a
    }))

    // What the launcher offers: `list` minus Config.options.search.excludedApps. Only the launcher
    // uses this; icon guessing (guessIcon) keeps the full list, so hidden apps' windows keep their icons.
    readonly property list<string> excludedApps: Config.options?.search?.excludedApps ?? []
    readonly property var launcherList: list.filter(a => !root.excludedApps.includes(a.id))
    readonly property var preppedLauncherNames: launcherList.map(a => ({
        name: Fuzzy.prepare(`${a.name} `),
        entry: a
    }))

    readonly property var preppedIcons: list.map(a => ({
        name: Fuzzy.prepare(`${a.icon} `),
        entry: a
    }))

    function fuzzyQuery(search: string): var { // Idk why list<DesktopEntry> doesn't work
        if (root.sloppySearch) {
            const results = list.map(obj => ({
                entry: obj,
                score: Levendist.computeScore(obj.name.toLowerCase(), search.toLowerCase())
            })).filter(item => item.score > root.scoreThreshold)
                .sort((a, b) => b.score - a.score)
            return results
                .map(item => item.entry)
        }

        return Fuzzy.go(search, preppedNames, {
            all: true,
            key: "name"
        }).map(r => {
            return r.obj.entry
        });
    }

    function launcherQuery(search: string): var { // fuzzyQuery over launcherList
        if (root.sloppySearch) {
            return launcherList.map(obj => ({
                entry: obj,
                score: Levendist.computeScore(obj.name.toLowerCase(), search.toLowerCase())
            })).filter(item => item.score > root.scoreThreshold)
                .sort((a, b) => b.score - a.score)
                .map(item => item.entry)
        }
        const byName = Fuzzy.go(search, preppedLauncherNames, {
            all: true,
            key: "name"
        }).map(r => r.obj.entry);
        const q = search.trim().toLowerCase();
        if (q.length < 2) return byName;
        // Order: a word of the name starts with the query, then what the app is ("terminal", "files",
        // "browser": generic name and keywords, most used first), then the looser fuzzy matches.
        const startsWord = text => (" " + (text ?? "").toLowerCase().replace(/[-_.;,/()]/g, " ")).includes(" " + q);
        const strong = byName.filter(e => startsWord(e.name));
        const byKind = launcherList.filter(e => !strong.includes(e) && (startsWord(e.genericName) || (e.keywords ?? []).some(k => startsWord(k))))
            .sort((a, b) => LauncherFrequency.score(b.id) - LauncherFrequency.score(a.id));
        return [...strong, ...byKind, ...byName.filter(e => !strong.includes(e) && !byKind.includes(e))];
    }
    function iconExists(iconName) {
        if (!iconName || iconName.length == 0) return false;
        return (Quickshell.iconPath(iconName, true).length > 0) 
            && !iconName.includes("image-missing");
    }

    function getReverseDomainNameAppName(str) {
        return str.split('.').slice(-1)[0]
    }

    function getKebabNormalizedAppName(str) {
        return str.toLowerCase().replace(/\s+/g, "-");
    }

    function getUndescoreToKebabAppName(str) {
        return str.toLowerCase().replace(/_/g, "-");
    }

    function guessIcon(str) {
        if (!str || str.length == 0) return "image-missing";

        // Quickshell's desktop entry lookup
        const entry = DesktopEntries.byId(str);
        if (entry) return entry.icon;

        // Normal substitutions
        if (substitutions[str]) return substitutions[str];
        if (substitutions[str.toLowerCase()]) return substitutions[str.toLowerCase()];

        // Regex substitutions
        for (let i = 0; i < regexSubstitutions.length; i++) {
            const substitution = regexSubstitutions[i];
            const replacedName = str.replace(
                substitution.regex,
                substitution.replace,
            );
            if (replacedName != str) return replacedName;
        }

        // Icon exists -> return as is
        if (iconExists(str)) return str;


        // Simple guesses
        const lowercased = str.toLowerCase();
        if (iconExists(lowercased)) return lowercased;

        const reverseDomainNameAppName = getReverseDomainNameAppName(str);
        if (iconExists(reverseDomainNameAppName)) return reverseDomainNameAppName;

        const lowercasedDomainNameAppName = reverseDomainNameAppName.toLowerCase();
        if (iconExists(lowercasedDomainNameAppName)) return lowercasedDomainNameAppName;

        const kebabNormalizedGuess = getKebabNormalizedAppName(str);
        if (iconExists(kebabNormalizedGuess)) return kebabNormalizedGuess;

        const undescoreToKebabGuess = getUndescoreToKebabAppName(str);
        if (iconExists(undescoreToKebabGuess)) return undescoreToKebabGuess;

        // Search in desktop entries
        const iconSearchResults = Fuzzy.go(str, preppedIcons, {
            all: true,
            key: "name"
        }).map(r => {
            return r.obj.entry
        });
        if (iconSearchResults.length > 0) {
            const guess = iconSearchResults[0].icon
            if (iconExists(guess)) return guess;
        }

        const nameSearchResults = root.fuzzyQuery(str);
        if (nameSearchResults.length > 0) {
            const guess = nameSearchResults[0].icon
            if (iconExists(guess)) return guess;
        }

        // Quickshell's desktop entry lookup
        const heuristicEntry = DesktopEntries.heuristicLookup(str);
        if (heuristicEntry) return heuristicEntry.icon;

        // Give up
        return "application-x-executable";
    }
}
