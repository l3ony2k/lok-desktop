pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

/**
 * Right-click menu of a dock icon: its windows, what the program itself offers, pin, minimize, close.
 */
PopupWindow {
    id: root
    property var app: null // a TaskbarApps entry; kept here because the list is rebuilt whenever a window changes
    property real centerX: 0

    readonly property var desktopEntry: root.app ? DesktopEntries.heuristicLookup(root.app.appId) : null
    readonly property var windows: root.app?.toplevels ?? []
    readonly property var entries: {
        if (!root.app) return [];
        const shown = root.windows.filter(w => !TaskbarApps.isMinimized(w));
        const minimized = root.windows.filter(w => TaskbarApps.isMinimized(w));
        const list = [];
        const separate = () => { if (list.length > 0 && !list[list.length - 1].separator) list.push({ separator: true }); };

        // checked: undefined for commands, true/false for states. note: small text at the end of the row
        for (const w of root.windows)
            list.push({ text: w.title || root.app.appId, checked: w.activated && !minimized.includes(w), note: minimized.includes(w) ? Translation.tr("minimized") : "", run: () => TaskbarApps.show([w]) });
        separate();
        if (root.desktopEntry) {
            const openText = root.windows.length > 0 ? Translation.tr("New window") : Translation.tr("Open");
            // Some programs bring their own "New Window" or "Open a New Window": the row above does that already
            const sameAsOpen = name => name.toLowerCase() === openText.toLowerCase()
                || (root.windows.length > 0 && /^(open )?(a )?new window$/i.test(name.trim()));
            list.push({ text: openText, run: () => root.desktopEntry.execute() });
            for (const action of root.desktopEntry.actions ?? [])
                if (!sameAsOpen(action.name)) list.push({ text: action.name, run: () => action.execute() });
            separate();
        }
        if (shown.length > 0)
            list.push({ text: shown.length > 1 ? Translation.tr("Minimize all") : Translation.tr("Minimize"), run: () => TaskbarApps.minimize(shown) });
        if (minimized.length > 0)
            list.push({ text: minimized.length > 1 ? Translation.tr("Restore all") : Translation.tr("Restore"), run: () => TaskbarApps.show(minimized) });
        if (root.windows.length > 0)
            list.push({ text: root.windows.length > 1 ? Translation.tr("Close all windows") : Translation.tr("Close window"), run: () => root.windows.forEach(w => w.close()) });
        separate();
        list.push({ text: root.inBar ? Translation.tr("Pinned to bar") : Translation.tr("Pinned to dock"), checked: root.app.pinned, run: () => TaskbarApps.togglePin(root.app.appId) });
        if (!root.inBar) list.push({ text: Translation.tr("Always show dock"), checked: Config.options.dock.pinned, run: () => Config.options.dock.pinned = !Config.options.dock.pinned });
        return list;
    }

    function open(app, centerX) {
        root.app = app;
        root.centerX = centerX;
        root.visible = true;
        grab.active = true;
    }
    function close() {
        grab.active = false;
        root.visible = false;
    }

    readonly property real margin: Appearance.sizes.elevationMargin
    property bool inBar: false
    property string side: "bottom" // where the dock or bar is; the menu opens away from it, 4 px off
    property real innerEdge: Appearance.sizes.elevationMargin
    readonly property bool vertical: side === "left" || side === "right"
    color: "transparent"
    implicitWidth: background.implicitWidth + margin * 2
    implicitHeight: background.implicitHeight + margin * 2
    anchor {
        adjustment: root.vertical ? PopupAdjustment.SlideY : PopupAdjustment.SlideX
        gravity: (root.side === "bottom" ? Edges.Top : Edges.Bottom) | (root.side === "right" ? Edges.Left : Edges.Right)
        edges: Edges.Top | Edges.Left
        rect.x: root.side === "left" ? root.innerEdge - root.margin + 4 : root.side === "right" ? root.innerEdge + root.margin - 4
            : root.centerX - root.implicitWidth / 2
        rect.y: root.side === "bottom" ? root.innerEdge + root.margin - 4 : root.side === "top" ? root.innerEdge - root.margin + 4
            : root.centerX - root.implicitHeight / 2
    }

    HyprlandFocusGrab {
        id: grab
        windows: [root]
        onCleared: root.close()
    }

    StyledRectangularShadow {
        target: background
    }
    Rectangle {
        id: background
        anchors.centerIn: parent
        // lok-menu: no padding, rows and dividers run from edge to edge
        readonly property real padding: Appearance.lok ? 0 : 3
        implicitWidth: column.implicitWidth + padding * 2
        implicitHeight: column.implicitHeight + padding * 2
        color: Appearance.lok ? Appearance.colors.colLokMenu : Appearance.colors.colLayer0
        radius: Appearance.rounding.windowRounding
        border.width: Appearance.lok ? 0 : 1
        border.color: Appearance.colors.colLayer0Border
        LokFrame { visible: Appearance.lok; z: 99 }
        focus: true
        Keys.onEscapePressed: root.close()

        ColumnLayout {
            id: column
            anchors.centerIn: parent
            spacing: 0
            Repeater {
                model: root.entries
                delegate: Loader {
                    id: entry
                    required property var modelData
                    Layout.fillWidth: true
                    sourceComponent: modelData.separator ? separatorComponent : buttonComponent

                    Component {
                        id: separatorComponent
                        Item {
                            id: divider
                            implicitHeight: Appearance.lok ? 1 : 7
                            Rectangle {
                                anchors.verticalCenter: Appearance.lok ? undefined : parent.verticalCenter
                                width: parent.width
                                // lok: 1 device px, like the frame
                                height: Appearance.lok ? 1 / (divider.QsWindow.window?.devicePixelRatio ?? Appearance.dpr) : 1
                                color: Appearance.lok ? Appearance.colors.colLokDivider : Appearance.colors.colOutlineVariant
                            }
                        }
                    }
                    Component {
                        id: buttonComponent
                        RippleButton {
                            implicitHeight: 28
                            implicitWidth: Math.max(180, Math.min(row.implicitWidth + 20, 320))
                            horizontalPadding: 10
                            verticalPadding: 0
                            buttonRadius: Appearance.rounding.small
                            animateColor: !Appearance.lok
                            colBackground: ColorUtils.transparentize(colBackgroundHover, 1)
                            colBackgroundHover: Appearance.lok ? Appearance.colors.colLokMenuHover : Appearance.colors.colLayer1Hover
                            colRipple: Appearance.lok ? Appearance.colors.colLokDivider : Appearance.colors.colLayer1Active
                            onClicked: {
                                root.close();
                                entry.modelData.run();
                            }
                            contentItem: RowLayout {
                                id: row
                                spacing: 8
                                MaterialSymbol { // check column, kept empty on commands so every label lines up
                                    Layout.preferredWidth: 14
                                    text: entry.modelData.checked ? "check" : ""
                                    iconSize: 14
                                    color: Appearance.colors.colOnLayer0
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: entry.modelData.text
                                    elide: Text.ElideRight
                                    font.pixelSize: Appearance.lok ? Appearance.font.pixelSize.smaller : Appearance.font.pixelSize.small
                                    color: Appearance.colors.colOnLayer0
                                }
                                StyledText {
                                    visible: text !== ""
                                    Layout.leftMargin: 8
                                    text: entry.modelData.note ?? ""
                                    font.pixelSize: Appearance.font.pixelSize.smallest
                                    color: Appearance.colors.colSubtext
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
