// pragma NativeMethodBehavior: AcceptThisObject
import qs
import qs.services
import qs.modules.common
import qs.modules.common.models
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland

RippleButton {
    id: root
    property LauncherSearchResult entry
    property string query
    property bool entryShown: entry?.shown ?? true
    property string itemType: entry?.type ?? Translation.tr("App")
    property string itemName: entry?.name ?? ""
    property var iconType: entry?.iconType
    property string iconName: entry?.iconName ?? ""
    property var itemExecute: entry?.execute
    property var fontType: switch(entry?.fontType) {
        case LauncherSearchResult.FontType.Monospace:
            return "monospace"
        case LauncherSearchResult.FontType.Normal:
            return "main"
        default:
            return "main"
    }
    property string itemClickActionName: entry?.verb ?? "Open"
    property string bigText: entry?.iconType === LauncherSearchResult.IconType.Text ? entry?.iconName ?? "" : ""
    property string materialSymbol: entry.iconType === LauncherSearchResult.IconType.Material ? entry?.iconName ?? "" : ""
    property string cliphistRawString: entry?.rawValue ?? ""
    property bool blurImage: entry?.blurImage ?? false
    
    visible: root.entryShown
    property int horizontalMargin: Appearance.lok ? 6 : 10
    readonly property int iconBox: Appearance.lok ? 24 : 35 // lok: every row is 36 px, whatever its icon
    property int buttonHorizontalPadding: 10
    property int buttonVerticalPadding: 6
    property bool keyboardDown: false
    // lok: hover changes the fill only; text, match highlight and the "Open" hint follow the keyboard-current row
    readonly property bool selected: Appearance.lok ? root.focus : (root.hovered || root.focus)
    animateColor: !Appearance.lok // a fade trails behind the pointer when sweeping over the rows
    // lok: the keyboard-current row gets the selection frame; hover is only the raised fill,
    // so a hovered row never looks like a second selection
    borderWidth: (Appearance.lok && root.focus) ? 1 : 0
    borderColor: Appearance.colors.colSelectedEdge

    implicitHeight: Math.max(rowLayout.implicitHeight, Appearance.lok ? root.iconBox : 0) + root.buttonVerticalPadding * 2
    implicitWidth: rowLayout.implicitWidth + root.buttonHorizontalPadding * 2
    buttonRadius: Appearance.rounding.normal
    colBackground: Appearance.lok ? ((root.down || root.keyboardDown) ? Appearance.colors.colPrimaryActive
            : root.focus ? Appearance.colors.colLokRowOn : ColorUtils.transparentize(Appearance.colors.colLokDialogHover, 1)) // lok: shared selected fill
        : (root.down || root.keyboardDown) ? Appearance.colors.colPrimaryContainerActive : 
        (selected ? Appearance.colors.colPrimaryContainer : 
        ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 1))
    // lok: hover is one step up from the panel surface, below the keyboard-current fill
    colBackgroundHover: Appearance.lok ? (root.focus ? root.colBackground : Appearance.colors.colLokDialogHover) : Appearance.colors.colPrimaryContainer
    colRipple: Appearance.colors.colPrimaryContainerActive
    property color colForeground: selected ? Appearance.colors.colOnPrimaryContainer : Appearance.m3colors.m3onSurface

    // lok: colPrimary is a fill there; matched letters are bright and bold in a quieter name
    readonly property string highlightPrefix: Appearance.lok ? `<b><font color="${Appearance.colors.colAccent}">` : `<u><font color="${Appearance.colors.colPrimary}">`
    readonly property string highlightSuffix: Appearance.lok ? `</font></b>` : `</font></u>`
    // Note that this highlighting is independent from the search
    // It's close, but does not accurately represent how the fuzzy algorithm works
    // First match wins. English words match whole, so "News" is not "New".
    readonly property var actionIcons: [
        [/\b(private|incognito)\b|隐私|无痕/, "visibility_off"],
        [/\b(profiles?|accounts?)\b|配置文件|用户|账户/, "person"],
        [/\b(friends?|contacts?|people)\b|好友|联系人/, "people"],
        [/\bcommunity\b|社区/, "forum"],
        [/\b(store|shop)\b|商店/, "store"],
        [/\blibrary\b|库/, "games"],
        [/\bservers?\b|服务器/, "lan"],
        [/\bbig picture\b|大屏幕/, "gamepad"],
        [/\bnews\b|新闻/, "news"],
        [/\bscreenshots?\b|截图/, "screenshot"],
        [/\btabs?\b|标签/, "tab"],
        [/\b(e?mail|message|compose|chat)\b|邮件|消息|聊天/, "chat"],
        [/\bwindows?\b|窗口/, "open_in_new"],
        [/\b(settings?|preferences?|configure)\b|设置|首选项/, "settings"],
        [/\b(quit|exit|close)\b|退出|关闭/, "close"],
        [/\bdownloads?\b|下载/, "download"],
        [/\b(search|find)\b|搜索|查找/, "search"],
        [/\bhistory\b|历史/, "history"],
        [/\b(update|refresh|reload)\b|更新|刷新/, "refresh"],
        [/\bhelp\b|帮助/, "help"],
        [/\bterminal\b|终端/, "terminal"],
        [/\bpause\b|暂停/, "pause"],
        [/\bplay\b|播放/, "play_arrow"],
        [/\bnext\b|下一/, "skip_next"],
        [/\bprevious\b|上一/, "skip_previous"],
        [/\bstop\b|停止/, "stop"],
        [/\bedit\b|编辑/, "edit"],
        [/\b(new|create|add)\b|新建|添加/, "add"],
    ]
    function iconForAction(name) {
        const n = (name ?? "").toLowerCase();
        return root.actionIcons.find(([words]) => words.test(n))?.[1] ?? "arrow_forward";
    }

    function highlightContent(content, query) {
        if (!query || query.length === 0 || content == query || fontType === "monospace")
            return StringUtils.escapeHtml(content);

        let contentLower = content.toLowerCase();
        let queryLower = query.toLowerCase();

        let result = "";
        let lastIndex = 0;
        let qIndex = 0;

        for (let i = 0; i < content.length && qIndex < query.length; i++) {
            if (contentLower[i] === queryLower[qIndex]) {
                // Add non-highlighted part (escaped)
                if (i > lastIndex)
                    result += StringUtils.escapeHtml(content.slice(lastIndex, i));
                // Add highlighted character (escaped)
                result += root.highlightPrefix + StringUtils.escapeHtml(content[i]) + root.highlightSuffix;
                lastIndex = i + 1;
                qIndex++;
            }
        }
        // Add the rest of the string (escaped)
        if (lastIndex < content.length)
            result += StringUtils.escapeHtml(content.slice(lastIndex));

        return result;
    }
    property string displayContent: highlightContent(root.itemName, root.query)

    property list<string> urls: {
        if (!root.itemName) return [];
        // Regular expression to match URLs
        const urlRegex = /https?:\/\/[^\s<>"{}|\\^`[\]]+/gi;
        const matches = root.itemName?.match(urlRegex)
            ?.filter(url => !url.includes("…")) // Elided = invalid
        return matches ? matches : [];
    }
    
    PointingHandInteraction {}

    background {
        anchors.fill: root
        anchors.leftMargin: root.horizontalMargin
        anchors.rightMargin: root.horizontalMargin
    }

    onClicked: {
        GlobalStates.overviewOpen = false
        root.itemExecute()
    }
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Delete && event.modifiers === Qt.ShiftModifier) {
            const deleteAction = root.entry.actions.find(action => action.name == Translation.tr("Delete"));

            if (deleteAction) {
                deleteAction.execute()
            }
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.keyboardDown = true
            root.clicked()
            event.accepted = true;
        }
    }
    Keys.onReleased: (event) => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.keyboardDown = false
            event.accepted = true;
        }
    }

    RowLayout {
        id: rowLayout
        spacing: (!Appearance.lok && iconLoader.sourceComponent === null) ? 0 : 10
        anchors.fill: parent
        anchors.leftMargin: root.horizontalMargin + root.buttonHorizontalPadding
        anchors.rightMargin: root.horizontalMargin + root.buttonHorizontalPadding

        // Icon
        Loader {
            id: iconLoader
            active: true
            visible: !Appearance.lok || sourceComponent !== null
            // lok: one icon column for app icons, symbols and emoji, so every label starts on one line
            Layout.preferredWidth: (Appearance.lok && sourceComponent !== null) ? root.iconBox : -1
            sourceComponent: switch(root.iconType) {
                case LauncherSearchResult.IconType.Material:
                    return materialSymbolComponent
                case LauncherSearchResult.IconType.Text:
                    return bigTextComponent
                case LauncherSearchResult.IconType.System:
                    return iconImageComponent
                case LauncherSearchResult.IconType.None:
                    return null
                default:
                    return null
            }
        }

        Component {
            id: iconImageComponent
            IconImage {
                source: Quickshell.iconPath(root.iconName, "image-missing")
                width: root.iconBox
                height: root.iconBox
            }
        }

        Component {
            id: materialSymbolComponent
            MaterialSymbol {
                text: root.materialSymbol
                iconSize: Appearance.lok ? 18 : 30
                horizontalAlignment: Text.AlignHCenter
                color: Appearance.lok && !root.selected ? Appearance.colors.colSubtext : root.colForeground
            }
        }

        Component {
            id: bigTextComponent
            StyledText {
                text: root.bigText
                font.pixelSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                color: root.colForeground
            }
        }

        // Main text
        ColumnLayout {
            id: contentColumn
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0
            StyledText {
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: root.selected ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colSubtext
                visible: !Appearance.lok && root.itemType && root.itemType != Translation.tr("App") // lok: at the end of the row
                text: root.itemType
            }
            RowLayout {
                Loader { // Checkmark for copied clipboard entry
                    visible: root.itemName == Quickshell.clipboardText && root.cliphistRawString
                    active: root.itemName == Quickshell.clipboardText && root.cliphistRawString
                    sourceComponent: Rectangle {
                        implicitWidth: activeText.implicitHeight
                        implicitHeight: activeText.implicitHeight
                        radius: Appearance.rounding.full
                        color: Appearance.lok ? "transparent" : Appearance.colors.colAccent // lok: a plain check mark
                        MaterialSymbol {
                            id: activeText
                            anchors.centerIn: parent
                            text: "check"
                            font.pixelSize: Appearance.font.pixelSize.normal
                            color: Appearance.lok ? root.colForeground : Appearance.colors.colOnPrimary
                        }
                    }
                }
                Repeater { // Favicons for links
                    model: root.query == root.itemName ? [] : root.urls
                    Favicon {
                        required property var modelData
                        size: parent?.height ?? 0
                        url: modelData
                    }
                }
                StyledText { // Item name/content
                    Layout.fillWidth: true
                    id: nameText
                    textFormat: Text.StyledText // RichText also works, but StyledText ensures elide work
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.family: Appearance.font.family[root.fontType]
                    color: Appearance.lok && !root.selected ? Appearance.m3colors.m3onSurfaceVariant : root.colForeground
                    horizontalAlignment: Text.AlignLeft
                    elide: Text.ElideRight
                    text: root.selected ? StringUtils.escapeHtml(root.itemName) : root.displayContent
                }
            }
            Loader { // Clipboard image preview
                active: root.cliphistRawString && Cliphist.entryIsImage(root.cliphistRawString)
                sourceComponent: CliphistImage {
                    Layout.fillWidth: true
                    entry: root.cliphistRawString
                    maxWidth: contentColumn.width
                    maxHeight: 140
                    blur: root.blurImage
                }
            }
        }

        // Action text
        StyledText {
            Layout.fillWidth: false
            // lok: the kind of result, or what Enter does on the current row
            readonly property string kind: root.itemType != Translation.tr("App") && !root.cliphistRawString ? root.itemType : "" // a clip's type is only its number
            visible: root.selected || (Appearance.lok && kind !== "")
            id: clickAction
            font.pixelSize: Appearance.lok ? Appearance.font.pixelSize.smaller : Appearance.font.pixelSize.normal
            color: Appearance.lok ? (root.selected ? Appearance.m3colors.m3onSurfaceVariant : Appearance.colors.colSubtext) : Appearance.colors.colOnPrimaryContainer
            horizontalAlignment: Text.AlignRight
            text: root.selected ? root.itemClickActionName : kind
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            visible: actionRepeater.count > 0 // an empty row would still take the spacing
            spacing: Appearance.lok ? 2 : 4
            Repeater {
                id: actionRepeater
                model: (root.entry.actions ?? []).slice(0, 4)
                delegate: RippleButton {
                    id: actionButton
                    required property var modelData
                    property var iconType: modelData.iconType
                    property string iconName: modelData.iconName ?? ""
                    readonly property bool hasThemeIcon: !Appearance.lok && iconType === LauncherSearchResult.IconType.System && iconName !== "" && Quickshell.iconPath(iconName, true).length > 0 // else a symbol, never the magenta squares; lok: always, so all look alike
                    implicitHeight: Appearance.lok ? 24 : 34
                    implicitWidth: Appearance.lok ? 24 : 34

                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive

                    contentItem: Item {
                        id: actionContentItem
                        anchors.centerIn: parent
                        Loader {
                            anchors.centerIn: parent
                            active: !actionButton.hasThemeIcon
                            sourceComponent: MaterialSymbol {
                                // Desktop actions rarely ship an icon; pick one from the action name instead of one generic glyph for all
                                text: (actionButton.iconType === LauncherSearchResult.IconType.Material && actionButton.iconName) || root.iconForAction(actionButton.modelData.name)
                                font.pixelSize: Appearance.lok ? 16 : Appearance.font.pixelSize.hugeass
                                color: !Appearance.lok || actionButton.hovered ? root.colForeground
                                    : root.selected ? Appearance.m3colors.m3onSurfaceVariant : Appearance.colors.colSubtext
                            }
                        }
                        Loader {
                            anchors.centerIn: parent
                            active: actionButton.hasThemeIcon
                            sourceComponent: IconImage {
                                source: Quickshell.iconPath(actionButton.iconName)
                                implicitSize: Appearance.lok ? 16 : 20
                            }
                        }
                    }

                    onClicked: modelData.execute()

                    StyledToolTip {
                        text: modelData.name
                    }
                }
            }
        }

    }
}
