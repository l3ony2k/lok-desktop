import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import "touchpadCurves.js" as Curves

// Pointer and scroll speed at five finger speeds, relative to the default.
// Every change is written to ~/.config/illogical-impulse/touchpad.lua and applied at once by
// hypr/custom/touchpad.lua, which also holds the default (2026-12-27).
ContentPage {
    id: page
    forceWidth: true

    property var def: null // { pointer, scroll } parsed default points
    property var tuning: Curves.flat()
    property var presets: []
    property var history: []
    property var momentum: ({ on: true, glide: 1 })
    property string axis: "pointer"
    property int knot: -1 // -1 = whole curve
    readonly property var factors: tuning[axis]
    readonly property real shift: tuning.shift[axis] // > 1: moved to faster fingers
    readonly property bool atDefault: Curves.same(tuning, Curves.flat())
    readonly property string userPath: FileUtils.trimFileProtocol(`${Directories.config}/illogical-impulse/touchpad.lua`)
    readonly property var knotNames: [Translation.tr("Slowest"), Translation.tr("Slow"), Translation.tr("Medium"), Translation.tr("Fast"), Translation.tr("Fastest")]

    function signed(x) {
        const p = Math.round((x - 1) * 100);
        return p === 0 ? "0%" : p > 0 ? `+${p}%` : `−${-p}%`;
    }
    function save() {
        if (!def) return;
        userFile.setText(Curves.file(def, { active: tuning, presets: presets, momentum: momentum }));
    }
    function remember() { history = history.concat([Curves.copy(tuning)]).slice(-50); }
    function use(t) {
        remember();
        tuning = Curves.copy(t);
        save();
    }
    function setKnot(i, x) { // live while dragging; saved on release
        const t = Curves.copy(tuning);
        t[axis][i] = Math.max(Curves.MIN, Math.min(Curves.MAX, Math.round(x * 100) / 100));
        tuning = t;
    }
    function nudge(dir) {
        const t = Curves.copy(tuning), f = t[axis];
        const idx = knot < 0 ? [0, 1, 2, 3, 4] : [knot];
        const next = idx.map(i => Math.round((f[i] + dir * 0.02) * 100) / 100);
        if (next.some(x => x < Curves.MIN || x > Curves.MAX)) return; // keep the shape
        idx.forEach((i, n) => f[i] = next[n]);
        use(t);
    }
    function slide(dir) {
        const s = Math.round((shift + dir * 0.05) * 100) / 100;
        if (s < Curves.SHIFT_MIN || s > Curves.SHIFT_MAX) return;
        const t = Curves.copy(tuning);
        t.shift[axis] = s;
        use(t);
    }
    function setMomentum(on, glide) {
        const g = Math.round(glide * 100) / 100;
        if (g < Curves.GLIDE_MIN || g > Curves.GLIDE_MAX) return;
        momentum = { on: on, glide: g };
        save();
    }
    function savePreset() {
        const name = presetName.text.trim();
        if (!name) return;
        presets = presets.filter(p => p.name !== name).concat([{ name: name, tuning: Curves.copy(tuning) }]);
        presetName.text = "";
        save();
    }

    FileView {
        path: FileUtils.trimFileProtocol(`${Directories.config}/hypr/custom/touchpad.lua`)
        blockLoading: true
        onLoaded: {
            const t = text();
            page.def = {
                pointer: Curves.parse(t.match(/pointer = "([\d. ]+)"/)[1]),
                scroll: Curves.parse(t.match(/scroll = "([\d. ]+)"/)[1])
            };
        }
    }
    FileView {
        id: userFile
        path: page.userPath
        printErrors: false // missing until the first change
        onLoaded: {
            const s = Curves.readState(text());
            page.tuning = s.active;
            page.presets = s.presets;
            page.momentum = s.momentum;
        }
        onSaved: Quickshell.execDetached(["hyprctl", "eval", "require('custom.touchpad').apply()"])
        onSaveFailed: Quickshell.execDetached(["notify-send", "Touchpad", "Could not save the touchpad settings"])
    }

    ContentSection {
        icon: "gesture"
        title: Translation.tr("Touchpad")

        ConfigSelectionArray {
            currentValue: page.axis
            onSelected: value => page.axis = value
            options: [
                { displayName: Translation.tr("Pointer"), icon: "mouse", value: "pointer" },
                { displayName: Translation.tr("Scrolling"), icon: "swap_vert", value: "scroll" }
            ]
        }

        Rectangle {
            id: graph
            Layout.fillWidth: true
            Layout.topMargin: 6
            implicitHeight: 270
            color: Appearance.colors.colLayer1
            LokFrame { visible: Appearance.lok; z: 9; color: Appearance.colors.colLokDivider }

            readonly property real padL: 44
            readonly property real padR: 34
            readonly property real padT: 30
            readonly property real padB: 30
            readonly property real gMin: page.axis === "pointer" ? 0.35 : 0.5
            readonly property real gMax: page.axis === "pointer" ? 18 : 6
            property real marker: 0 // finger speed right now, 0 = hidden

            function xOf(v) { return padL + Math.log(v / Curves.VMIN) / Math.log(Curves.VMAX / Curves.VMIN) * (width - padL - padR); }
            function yOf(g) { return height - padB - Math.log(g / gMin) / Math.log(gMax / gMin) * (height - padT - padB); }
            function gOf(y) { return gMin * Math.exp((height - padB - y) / (height - padT - padB) * Math.log(gMax / gMin)); }
            function line(f, k) {
                if (!page.def || width <= 0) return [];
                const out = [];
                for (let i = 0; i <= 80; i++) {
                    const v = Curves.VMIN * Math.pow(Curves.VMAX / Curves.VMIN, i / 80);
                    out.push(Qt.point(xOf(v), Math.max(1, Math.min(height - 1, yOf(Curves.gain(page.def[page.axis], f, k, v))))));
                }
                return out;
            }
            function show(pxPerSecond) {
                if (!page.def || !(pxPerSecond > 0)) return;
                const v = Curves.fingerSpeed(page.def[page.axis], page.factors, page.shift, pxPerSecond * Curves.PX);
                marker = marker > 0 ? marker * 0.7 + v * 0.3 : v;
                markerTimer.restart();
            }
            Timer { id: markerTimer; interval: 700; onTriggered: graph.marker = 0 }

            Repeater { // how far the screen moves per finger distance
                model: (page.axis === "pointer" ? [0.5, 1, 2, 4, 8, 16] : [1, 2, 4])
                Item {
                    required property var modelData
                    y: graph.yOf(modelData)
                    Rectangle {
                        x: graph.padL; width: graph.width - graph.padL - graph.padR
                        height: Appearance.sizes.hairline
                        color: Appearance.colors.colLokDivider
                    }
                    StyledText {
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        text: `${parent.modelData}×`
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colSubtext
                    }
                }
            }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { // the default, for comparison
                    strokeColor: Appearance.colors.colSubtext
                    strokeWidth: 1; strokeStyle: ShapePath.DashLine; dashPattern: [4, 4]
                    fillColor: "transparent"
                    PathPolyline { path: graph.line([1, 1, 1, 1, 1], 1) }
                }
                ShapePath {
                    strokeColor: Appearance.colors.colOnLayer1
                    strokeWidth: 2
                    fillColor: "transparent"
                    PathPolyline { path: graph.line(page.factors, page.shift) }
                }
            }
            StyledText {
                x: graph.padL; y: 9
                visible: page.shift !== 1
                text: page.shift > 1 ? Translation.tr("Moved right %1%").arg(Math.round((page.shift - 1) * 100))
                    : Translation.tr("Moved left %1%").arg(Math.round((1 - page.shift) * 100))
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colOnLayer1
            }
            Rectangle {
                visible: graph.marker > 0
                x: graph.xOf(Math.max(Curves.VMIN, graph.marker)); y: graph.padT
                width: 2; height: graph.height - graph.padT - graph.padB
                color: Appearance.colors.colMeterFill
                opacity: 0.6
            }
            MouseArea { // live finger speed: move or scroll over the graph
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                property var trail: []
                onExited: trail = []
                onPositionChanged: mouse => {
                    if (page.axis !== "pointer") return;
                    const now = Date.now();
                    const t = trail.filter(p => now - p.t < 90).concat([{ t: now, x: mouse.x, y: mouse.y }]);
                    trail = t;
                    if (now - t[0].t < 25) return;
                    let d = 0;
                    for (let i = 1; i < t.length; i++) d += Math.hypot(t[i].x - t[i - 1].x, t[i].y - t[i - 1].y);
                    graph.show(d / (now - t[0].t) * 1000);
                }
                onWheel: wheel => {
                    if (page.axis !== "scroll" || !wheel.pixelDelta.y) { wheel.accepted = false; return; }
                    if (TouchpadGlide.gliding) return; // the marker shows finger speed
                    const now = Date.now();
                    const t = trail.filter(p => now - p.t < 90).concat([{ t: now, d: Math.abs(wheel.pixelDelta.y) }]);
                    trail = t;
                    if (now - t[0].t < 25) return;
                    graph.show(t.slice(1).reduce((a, p) => a + p.d, 0) / (now - t[0].t) * 1000);
                }
            }
            Repeater {
                model: 5
                Item {
                    id: handle
                    required property int index
                    readonly property real speed: Curves.KNOTS[index] * page.shift
                    readonly property bool current: page.knot === index || page.knot < 0
                    x: graph.xOf(speed)
                    y: page.def ? graph.yOf(Curves.gain(page.def[page.axis], page.factors, page.shift, speed)) : 0
                    Rectangle {
                        anchors.centerIn: parent
                        width: 13; height: 13
                        radius: Appearance.lok ? 0 : 7
                        color: handle.current ? Appearance.colors.colOnLayer1 : Appearance.colors.colLayer1
                        border.width: 2
                        border.color: Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -30
                        text: page.signed(page.factors[handle.index])
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: page.factors[handle.index] === 1 ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: graph.height - graph.padB + 7 - handle.y
                        text: page.knotNames[handle.index]
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colSubtext
                    }
                    MouseArea {
                        id: grab
                        x: -20; y: -20; width: 40; height: 40
                        cursorShape: Qt.SizeVerCursor
                        preventStealing: true
                        property real startY: 0
                        property real startGain: 1
                        property bool moved: false
                        onPressed: mouse => {
                            page.knot = handle.index;
                            startY = mapToItem(graph, mouse.x, mouse.y).y;
                            startGain = graph.gOf(handle.y);
                            moved = false;
                        }
                        onPositionChanged: mouse => {
                            const dy = mapToItem(graph, mouse.x, mouse.y).y - startY;
                            if (!moved && Math.abs(dy) < 3) return;
                            if (!moved) { page.remember(); moved = true; }
                            const g = graph.gOf(graph.yOf(startGain) + dy);
                            page.setKnot(handle.index, g / Curves.base(page.def[page.axis], Curves.KNOTS[handle.index]));
                        }
                        onReleased: if (moved) page.save()
                        onCanceled: if (moved) page.save()
                        onDoubleClicked: {
                            const t = Curves.copy(page.tuning);
                            t[page.axis][handle.index] = 1;
                            page.use(t);
                        }
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            text: page.axis === "pointer"
                ? Translation.tr("Left is slow finger movement, right is fast. Drag a point down to slow that part. Move the pointer over the graph to see your finger speed.")
                : Translation.tr("Left is slow finger movement, right is fast. Drag a point down to slow that part. Scroll over the graph to see your finger speed.")
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 4
            ConfigSelectionArray {
                Layout.fillWidth: true
                currentValue: page.knot
                onSelected: value => page.knot = value
                options: [{ displayName: Translation.tr("Whole curve"), value: -1 }]
                    .concat(page.knotNames.map((n, i) => ({ displayName: n, value: i })))
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            RippleButtonWithIcon {
                materialIcon: "remove"
                mainText: Translation.tr("Slower")
                onClicked: page.nudge(-1)
            }
            RippleButtonWithIcon {
                materialIcon: "add"
                mainText: Translation.tr("Faster")
                onClicked: page.nudge(1)
            }
            RippleButtonWithIcon {
                Layout.leftMargin: 12
                materialIcon: "arrow_back"
                mainText: Translation.tr("Left")
                onClicked: page.slide(-1)
                StyledToolTip { text: Translation.tr("Move the whole curve left: it speeds up sooner") }
            }
            RippleButtonWithIcon {
                materialIcon: "arrow_forward"
                mainText: Translation.tr("Right")
                onClicked: page.slide(1)
                StyledToolTip { text: Translation.tr("Move the whole curve right: it stays slow for longer") }
            }
            Item { Layout.fillWidth: true }
            RippleButtonWithIcon {
                materialIcon: "undo"
                mainText: Translation.tr("Undo")
                enabled: page.history.length > 0
                opacity: enabled ? 1 : 0.4
                onClicked: {
                    const h = page.history.slice();
                    page.tuning = h.pop();
                    page.history = h;
                    page.save();
                }
            }
        }
    }

    ContentSection {
        icon: "swap_vert"
        title: Translation.tr("Momentum")

        ConfigSwitch {
            buttonIcon: "swap_vert"
            text: Translation.tr("Keep scrolling after a flick")
            checked: page.momentum.on
            onClicked: {
                page.setMomentum(!page.momentum.on, page.momentum.glide);
                checked = Qt.binding(() => page.momentum.on);
            }
            StyledToolTip { text: Translation.tr("Same glide in every program. When off, some programs still use their own.") }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            enabled: page.momentum.on
            opacity: enabled ? 1 : 0.4
            RippleButtonWithIcon {
                materialIcon: "remove"
                mainText: Translation.tr("Shorter")
                onClicked: page.setMomentum(true, page.momentum.glide - 0.1)
            }
            RippleButtonWithIcon {
                materialIcon: "add"
                mainText: Translation.tr("Longer")
                onClicked: page.setMomentum(true, page.momentum.glide + 0.1)
            }
            StyledText {
                Layout.leftMargin: 12
                Layout.fillWidth: true
                text: Translation.tr("Glide length %1%").arg(Math.round(page.momentum.glide * 100))
                color: Appearance.colors.colSubtext
            }
            RippleButtonWithIcon {
                materialIcon: "restart_alt"
                mainText: Translation.tr("Default")
                visible: page.momentum.glide !== 1
                onClicked: page.setMomentum(true, 1)
            }
        }
    }

    ContentSection {
        icon: "save"
        title: Translation.tr("Presets")

        Flow {
            Layout.fillWidth: true
            spacing: 2
            SelectionGroupButton {
                leftmost: true
                rightmost: true
                buttonIcon: "restart_alt"
                buttonText: Translation.tr("Default")
                toggled: page.atDefault
                onClicked: if (!page.atDefault) page.use(Curves.flat())
            }
            Repeater {
                model: page.presets
                SelectionGroupButton {
                    required property var modelData
                    leftmost: true
                    rightmost: true
                    buttonText: modelData.name
                    toggled: Curves.same(page.tuning, modelData.tuning)
                    onClicked: if (!toggled) page.use(modelData.tuning)
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            MaterialTextField {
                id: presetName
                Layout.fillWidth: true
                placeholderText: Translation.tr("Name for the current curves")
                wrapMode: TextEdit.NoWrap
                maximumLength: 30
                onAccepted: page.savePreset()
            }
            RippleButtonWithIcon {
                Layout.preferredHeight: presetName.height
                materialIcon: "save"
                mainText: Translation.tr("Save preset")
                enabled: presetName.text.trim().length > 0
                opacity: enabled ? 1 : 0.4
                onClicked: page.savePreset()
            }
            RippleButtonWithIcon {
                readonly property var selected: page.presets.find(p => Curves.same(p.tuning, page.tuning))
                visible: !!selected && !page.atDefault
                Layout.preferredHeight: presetName.height
                materialIcon: "delete"
                mainText: Translation.tr("Delete preset")
                onClicked: {
                    page.presets = page.presets.filter(p => p.name !== selected.name);
                    page.save();
                }
            }
        }
    }
}
