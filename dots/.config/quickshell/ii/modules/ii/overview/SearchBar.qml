pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

RowLayout {
    id: root
    spacing: Appearance.lok ? 10 : 6
    property bool animateWidth: false
    property alias searchInput: searchInput
    property string searchingText

    function forceFocus() {
        searchInput.forceActiveFocus();
    }

    enum SearchPrefixType { Action, App, Clipboard, Emojis, Math, ShellCommand, WebSearch, DefaultSearch }

    property var searchPrefixType: {
        if (root.searchingText.startsWith(Config.options.search.prefix.action)) return SearchBar.SearchPrefixType.Action;
        if (root.searchingText.startsWith(Config.options.search.prefix.app)) return SearchBar.SearchPrefixType.App;
        if (root.searchingText.startsWith(Config.options.search.prefix.clipboard)) return SearchBar.SearchPrefixType.Clipboard;
        if (root.searchingText.startsWith(Config.options.search.prefix.emojis)) return SearchBar.SearchPrefixType.Emojis;
        if (root.searchingText.startsWith(Config.options.search.prefix.math)) return SearchBar.SearchPrefixType.Math;
        if (root.searchingText.startsWith(Config.options.search.prefix.shellCommand)) return SearchBar.SearchPrefixType.ShellCommand;
        if (root.searchingText.startsWith(Config.options.search.prefix.webSearch)) return SearchBar.SearchPrefixType.WebSearch;
        return SearchBar.SearchPrefixType.DefaultSearch;
    }
    
    // lok: the prefix icon is a plain glyph in the input line, no shape behind it
    MaterialSymbol {
        visible: Appearance.lok
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 24  // same box as result icons, so the query lines up with result names
        horizontalAlignment: Text.AlignHCenter
        iconSize: 18
        color: Appearance.colors.colSubtext
        text: searchIcon.text
    }
    MaterialShapeWrappedMaterialSymbol {
        id: searchIcon
        visible: !Appearance.lok
        Layout.alignment: Qt.AlignVCenter
        iconSize: Appearance.font.pixelSize.huge
        shape: switch(root.searchPrefixType) {
            case SearchBar.SearchPrefixType.Action: return MaterialShape.Shape.Pill;
            case SearchBar.SearchPrefixType.App: return MaterialShape.Shape.Clover4Leaf;
            case SearchBar.SearchPrefixType.Clipboard: return MaterialShape.Shape.Gem;
            case SearchBar.SearchPrefixType.Emojis: return MaterialShape.Shape.Sunny;
            case SearchBar.SearchPrefixType.Math: return MaterialShape.Shape.PuffyDiamond;
            case SearchBar.SearchPrefixType.ShellCommand: return MaterialShape.Shape.PixelCircle;
            case SearchBar.SearchPrefixType.WebSearch: return MaterialShape.Shape.SoftBurst;
            default: return MaterialShape.Shape.Cookie7Sided;
        }
        text: switch (root.searchPrefixType) {
            case SearchBar.SearchPrefixType.Action: return "settings_suggest";
            case SearchBar.SearchPrefixType.App: return "apps";
            case SearchBar.SearchPrefixType.Clipboard: return "content_paste_search";
            case SearchBar.SearchPrefixType.Emojis: return "add_reaction";
            case SearchBar.SearchPrefixType.Math: return "calculate";
            case SearchBar.SearchPrefixType.ShellCommand: return "terminal";
            case SearchBar.SearchPrefixType.WebSearch: return "travel_explore";
            case SearchBar.SearchPrefixType.DefaultSearch: return "search";
            default: return "search";
        }
    }
    ToolbarTextField { // Search box
        id: searchInput
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        Layout.fillWidth: Appearance.lok
        implicitHeight: Appearance.lok ? 32 : 40 // lok: 40 px row with the margins, as in lok-palette
        // lok: the whole bar is the field; no inner pill, text starts right after the icon
        colBackground: Appearance.lok ? "transparent" : Appearance.colors.colLayer1
        leftPadding: Appearance.lok ? 0 : 10
        focus: GlobalStates.overviewOpen
        font.pixelSize: Appearance.font.pixelSize.small
        placeholderTextColor: Appearance.lok ? Appearance.colors.colLokMuted : Appearance.colors.colSubtext
        placeholderText: Translation.tr("Search, calculate or run")
        implicitWidth: (root.searchingText == "" && !LauncherSearch.listAppsWhenEmpty) ? Appearance.sizes.searchWidthCollapsed + (Appearance.lok ? 60 : 0) : Appearance.sizes.searchWidth

        Behavior on implicitWidth {
            id: searchWidthBehavior
            enabled: root.animateWidth
            NumberAnimation {
                duration: 300
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
            }
        }

        Connections {
            target: GlobalStates
            function onOverviewOpenChanged() {
                if (GlobalStates.overviewOpen) rimeAsciiTimer.restart();
            }
        }
        Timer {
            id: rimeAsciiTimer
            interval: 120
            repeat: false
            onTriggered: Quickshell.execDetached(["busctl", "--user", "call", "org.fcitx.Fcitx5", "/rime", "org.fcitx.Fcitx.Rime1", "SetAsciiMode", "b", "true"]);
        }

        onTextChanged: LauncherSearch.query = text

        onAccepted: {
            if (appResults.count > 0) {
                // Get the first visible delegate and trigger its click
                let firstItem = appResults.itemAtIndex(0);
                if (firstItem && firstItem.clicked) {
                    firstItem.clicked();
                }
            }
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Tab) {
                if (LauncherSearch.results.length === 0) return;
                const tabbedText = LauncherSearch.results[0].name;
                LauncherSearch.query = tabbedText;
                searchInput.text = tabbedText;
                event.accepted = true;
            }
        }
    }

    // lok: which mode the prefix switched to, then the key that closes the launcher
    StyledText {
        visible: Appearance.lok && text !== ""
        Layout.alignment: Qt.AlignVCenter
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colSubtext
        text: switch (root.searchPrefixType) {
            case SearchBar.SearchPrefixType.Action: return Translation.tr("Actions");
            case SearchBar.SearchPrefixType.App: return Translation.tr("Apps");
            case SearchBar.SearchPrefixType.Clipboard: return Translation.tr("Clipboard");
            case SearchBar.SearchPrefixType.Emojis: return Translation.tr("Emoji");
            case SearchBar.SearchPrefixType.Math: return Translation.tr("Math");
            case SearchBar.SearchPrefixType.ShellCommand: return Translation.tr("Command");
            case SearchBar.SearchPrefixType.WebSearch: return Translation.tr("Web search");
            default: return "";
        }
    }
    KeyboardKey {
        visible: Appearance.lok
        Layout.alignment: Qt.AlignVCenter
        key: "Esc"
        pixelSize: 11
        horizontalPadding: 4
        verticalPadding: 1
        keyColor: "transparent"
        textColor: Appearance.colors.colSubtext
    }
}
