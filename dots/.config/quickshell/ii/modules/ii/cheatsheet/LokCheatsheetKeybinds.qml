pragma ComponentBehavior: Bound

import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell

/**
 * lok keybind sheet (2026-12-27): as many columns as fit the screen, sections in order, and vertical
 * scrolling (which a mouse wheel can do) only when even that is not enough. The upstream sheet is a
 * fixed 70 % box that scrolls sideways, so on the laptop panel most sections were cut off.
 */
Item {
    id: root
    readonly property real maxWidth: (QsWindow.window?.screen?.width ?? 1600) * 0.92 - 40
    readonly property real maxHeight: (QsWindow.window?.screen?.height ?? 1000) * 0.92 - 130
    readonly property int shrink: (QsWindow.window?.screen?.width ?? 1600) < 1900 ? 2 : 0
    readonly property real gapX: shrink > 0 ? 24 : 32
    readonly property real gapY: shrink > 0 ? 12 : 16
    property real sheetWidth: 600
    property real sheetHeight: 400
    implicitWidth: Math.min(sheetWidth, maxWidth)
    implicitHeight: Math.min(sheetHeight, maxHeight)

    // In-order fill of columns no taller than `limit`
    function fill(items, limit) {
        const cols = [];
        let h = Infinity;
        for (const it of items) {
            if (h + gapY + it.implicitHeight > limit) {
                cols.push({ items: [], bind: 0, text: 0, height: 0 });
                h = -gapY;
            }
            const c = cols[cols.length - 1];
            c.items.push(it);
            c.bind = Math.max(c.bind, it.maxBindWidth);
            c.text = Math.max(c.text, it.maxTextWidth, it.titleWidth - it.maxBindWidth);
            h += gapY + it.implicitHeight;
            c.height = h;
        }
        return cols;
    }
    function relayout() {
        const items = [];
        for (let i = 0; i < repeater.count; i++) {
            const it = repeater.itemAt(i);
            if (it && it.visible) items.push(it);
        }
        if (items.length === 0) return;
        // Shortest sheet whose columns still fit the width
        const widthOf = cols => cols.reduce((w, c) => w + c.bind + 16 + c.text + gapX, -gapX);
        let limit = Math.max(...items.map(it => it.implicitHeight));
        let cols = fill(items, limit);
        while (cols.length > 1 && widthOf(cols) > maxWidth) {
            limit += 10;
            cols = fill(items, limit);
        }
        let x = 0;
        for (const c of cols) {
            let y = 0;
            for (const it of c.items) {
                it.columnBindWidth = c.bind;
                it.x = x;
                it.y = y;
                y += it.implicitHeight + gapY;
            }
            x += c.bind + 16 + c.text + gapX;
        }
        sheetWidth = Math.ceil(x - gapX);
        sheetHeight = Math.ceil(Math.max(...cols.map(c => c.height)));
    }

    StyledFlickable {
        id: flickable
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: root.sheetHeight

        Repeater {
            id: repeater
            model: [...HyprlandKeybinds.keybindCategories, ""]
            onItemAdded: Qt.callLater(root.relayout)
            delegate: CheatsheetKeybindsCategory {
                required property var modelData
                categoryName: modelData
                columnSpacing: 0
                shrink: root.shrink
                onImplicitHeightChanged: Qt.callLater(root.relayout)
                onMaxBindWidthChanged: Qt.callLater(root.relayout)
                onMaxTextWidthChanged: Qt.callLater(root.relayout)
            }
        }
    }

    ScrollEdgeFade {
        target: flickable
        color: Appearance.colors.colLayer0Base
    }
}
