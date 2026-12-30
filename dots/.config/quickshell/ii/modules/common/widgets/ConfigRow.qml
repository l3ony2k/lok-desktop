import qs.modules.common
import QtQuick
import QtQuick.Layouts

RowLayout {
    property bool uniform: false
    spacing: Appearance.lok ? 32 : 4
    uniformCellSizes: uniform
}
