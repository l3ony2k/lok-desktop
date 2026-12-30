import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

/**
 * An editable list of programs (window classes) for the settings pages: click an entry to remove it, type a
 * name to add one, or click one of the open windows. Give it `values`, and store what `edited` hands back.
 */
ContentSubsection {
    id: root
    property var values: []
    property string placeholderText: Translation.tr("Add by window class, * matches anything")
    signal edited(var newValues)

    readonly property var openApps: {
        const known = root.values.map(v => v.toLowerCase());
        const classes = HyprlandData.windowList.map(w => w.class).filter(c => c && !known.includes(c.toLowerCase()));
        return [...new Set(classes)].sort();
    }

    function add(name) {
        const entry = name.trim();
        if (entry.length > 0 && !root.values.some(v => v.toLowerCase() === entry.toLowerCase()))
            root.edited([...root.values, entry]);
    }

    Flow {
        Layout.fillWidth: true
        visible: root.values.length > 0
        spacing: 4
        Repeater {
            model: root.values
            delegate: RippleButtonWithIcon {
                required property string modelData
                materialIcon: "close"
                mainText: modelData
                onClicked: root.edited(root.values.filter(v => v !== modelData))
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        MaterialTextField {
            id: field
            Layout.fillWidth: true
            placeholderText: root.placeholderText
            onAccepted: addButton.clicked()
        }
        RippleButtonWithIcon {
            id: addButton
            Layout.fillHeight: true
            enabled: field.text.trim().length > 0
            materialIcon: "add"
            mainText: Translation.tr("Add")
            onClicked: {
                root.add(field.text);
                field.text = "";
            }
        }
    }

    StyledText {
        visible: root.openApps.length > 0
        Layout.topMargin: 4
        text: Translation.tr("Open now, click to add")
        color: Appearance.colors.colSubtext
        font.pixelSize: Appearance.font.pixelSize.smaller
    }
    Flow {
        Layout.fillWidth: true
        visible: root.openApps.length > 0
        spacing: 4
        Repeater {
            model: root.openApps
            delegate: RippleButtonWithIcon {
                required property string modelData
                materialIcon: "add"
                mainText: modelData
                onClicked: root.add(modelData)
            }
        }
    }
}
