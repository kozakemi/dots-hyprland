import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    property var stats: ({"total": 0, "keys": {}})
    property string statePath: `${Directories.state}/user/keyboard_counts.json`
    property real keyWidth: 70
    property real keyHeight: 70
    property real gap: 6
    property int heatThreshold: 20
    implicitWidth: mainLayout.implicitWidth
    implicitHeight: mainLayout.implicitHeight

    function count(key) { return root.stats.keys[key] || 0 }
    function maximum() {
        let value = 1
        Object.values(root.stats.keys).forEach(count => value = Math.max(value, count))
        return value
    }
    function heat(key) {
        const value = count(key)
        const maxValue = maximum()
        if (value <= root.heatThreshold || maxValue <= root.heatThreshold)
            return 0
        return Math.log(value - root.heatThreshold + 1)
            / Math.log(maxValue - root.heatThreshold + 1)
    }

    FileView {
        id: statsFile
        path: root.statePath
        onLoaded: {
            try { root.stats = JSON.parse(statsFile.text()) }
            catch (error) { console.warn("keyboard stats:", error) }
        }
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: statsFile.reload() }

    Column {
        id: mainLayout
        anchors.centerIn: parent
        spacing: 14

        Row {
            width: parent.width
            spacing: 10
            StyledText {
                text: Translation.tr("Keyboard heatmap")
                font.pixelSize: Appearance.font.pixelSize.large
                font.weight: Font.DemiBold
            }
            Item { width: 20; height: 1 }
            StyledText {
                text: `${root.stats.total || 0} ${Translation.tr("total key presses")}`
                color: Appearance.colors.colSubtext
                font.pixelSize: Appearance.font.pixelSize.small
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Row {
            // 功能键区与主键区左边缘对齐。
            anchors.left: parent.left
            spacing: root.gap
            KeyTile { keyLabel: "ESC"; width: root.keyWidth }
            Item { width: root.keyWidth * 0.4; height: root.keyHeight }
            Repeater {
                model: ["F1", "F2", "F3", "F4"]
                delegate: KeyTile { required property string modelData; keyLabel: modelData; width: root.keyWidth }
            }
            Item { width: root.keyWidth * 0.4; height: root.keyHeight }
            Repeater {
                model: ["F5", "F6", "F7", "F8"]
                delegate: KeyTile { required property string modelData; keyLabel: modelData; width: root.keyWidth }
            }
            Item { width: root.keyWidth * 0.4; height: root.keyHeight }
            Repeater {
                model: ["F9", "F10", "F11", "F12"]
                delegate: KeyTile { required property string modelData; keyLabel: modelData; width: root.keyWidth }
            }
            // 让 PRT 与右侧导航区的 Insert 左边缘精确对齐。
            Item {
                width: bodyRow.x + mainColumn.width + root.gap
                    - (root.keyWidth * 13 + root.keyWidth * 1.2 + root.gap * 17)
                height: root.keyHeight
            }
            Repeater {
                model: ["PRT", "SCR", "PAU"]
                delegate: KeyTile { required property string modelData; keyLabel: modelData; width: root.keyWidth }
            }
        }

        Row {
            id: bodyRow
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.gap

            Column {
                id: mainColumn
                spacing: root.gap
                KeyRow { keys: ["`", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "BACKSPACE"]; wide: [{"index": 13, "units": 1.75}] }
                KeyRow { keys: ["TAB", "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "[", "]", "\\"]; wide: [{"index": 0, "units": 1.5},{"index": 13, "units": 1.1}] }
                KeyRow { keys: ["CAPS", "A", "S", "D", "F", "G", "H", "J", "K", "L", ";", "'", "ENTER"]; wide: [{"index": 0, "units": 1.75}, {"index": 12, "units": 2}] }
                KeyRow { keys: ["SHIFT", "Z", "X", "C", "V", "B", "N", "M", ",", ".", "/", "SHIFT"]; wide: [{"index": 0, "units": 2.25}, {"index": 11, "units": 2.6}] }
                KeyRow { keys: ["CTRL", "META", "ALT", "SPACE", "ALT", "META", "MENU", "CTRL"]; wide: [{"index": 0, "units": 1.2},{"index": 1, "units": 1.2},{"index": 2, "units": 1.2},{"index": 3, "units": 6.25},{"index": 4, "units": 1.2},{"index": 5, "units": 1.2},{"index": 6, "units": 1.2},{"index": 7, "units": 1.2}] }
            }

            Column {
                spacing: root.gap
                Row {
                    spacing: root.gap
                    KeyTile { keyLabel: "INS"; width: root.keyWidth }
                    KeyTile { keyLabel: "HOME"; width: root.keyWidth }
                    KeyTile { keyLabel: "PGUP"; width: root.keyWidth }
                }
                Row {
                    spacing: root.gap
                    KeyTile { keyLabel: "DEL"; width: root.keyWidth }
                    KeyTile { keyLabel: "END"; width: root.keyWidth }
                    KeyTile { keyLabel: "PGDN"; width: root.keyWidth }
                }
                // 显式设置宽度，确保 Column 不会忽略这行空白。
                Item { width: root.keyWidth; height: root.keyHeight }
                Row {
                    spacing: root.gap
                    Item { width: root.keyWidth; height: root.keyHeight }
                    KeyTile { keyLabel: "UP"; width: root.keyWidth }
                }
                Row {
                    spacing: root.gap
                    KeyTile { keyLabel: "LEFT"; width: root.keyWidth }
                    KeyTile { keyLabel: "DOWN"; width: root.keyWidth }
                    KeyTile { keyLabel: "RIGHT"; width: root.keyWidth }
                }
            }

            Item {
                width: root.keyWidth * 4 + root.gap * 3
                height: root.keyHeight * 5 + root.gap * 4

                Row {
                    spacing: root.gap
                    KeyTile { keyLabel: "NUM"; width: root.keyWidth }
                    KeyTile { keyLabel: "/"; width: root.keyWidth }
                    KeyTile { keyLabel: "*"; width: root.keyWidth }
                    KeyTile { keyLabel: "-"; width: root.keyWidth }
                }
                Row {
                    y: root.keyHeight + root.gap
                    spacing: root.gap
                    KeyTile { keyLabel: "7"; width: root.keyWidth }
                    KeyTile { keyLabel: "8"; width: root.keyWidth }
                    KeyTile { keyLabel: "9"; width: root.keyWidth }
                }
                Row {
                    y: (root.keyHeight + root.gap) * 2
                    spacing: root.gap
                    KeyTile { keyLabel: "4"; width: root.keyWidth }
                    KeyTile { keyLabel: "5"; width: root.keyWidth }
                    KeyTile { keyLabel: "6"; width: root.keyWidth }
                }
                Row {
                    y: (root.keyHeight + root.gap) * 3
                    spacing: root.gap
                    KeyTile { keyLabel: "1"; width: root.keyWidth }
                    KeyTile { keyLabel: "2"; width: root.keyWidth }
                    KeyTile { keyLabel: "3"; width: root.keyWidth }
                }
                Row {
                    y: (root.keyHeight + root.gap) * 4
                    spacing: root.gap
                    KeyTile { keyLabel: "0"; width: root.keyWidth * 2 + root.gap }
                    KeyTile { keyLabel: "."; width: root.keyWidth }
                }
                KeyTile {
                    x: (root.keyWidth + root.gap) * 3
                    y: root.keyHeight + root.gap
                    width: root.keyWidth
                    height: root.keyHeight * 2 + root.gap
                    keyLabel: "+"
                }
                KeyTile {
                    x: (root.keyWidth + root.gap) * 3
                    y: (root.keyHeight + root.gap) * 3
                    width: root.keyWidth
                    height: root.keyHeight * 2 + root.gap
                    keyLabel: "ENTER"
                }
            }
        }

    }

    component KeyRow: Row {
        id: row
        required property var keys
        property var wide: []
        property real leading: 0
        spacing: root.gap
        Item { visible: row.leading > 0; width: row.leading; height: root.keyHeight }
        Repeater {
            model: row.keys
            delegate: KeyTile {
                required property string modelData
                required property int index
                keyLabel: modelData
                property var widthSpec: row.wide.find(item => typeof item === "object" ? item.index === index : item === index)
                width: root.keyWidth * (widthSpec ? (widthSpec.units || 2) : 1) + (widthSpec ? root.gap : 0)
            }
        }
    }

    component KeyTile: Rectangle {
        required property string keyLabel
        height: root.keyHeight
        radius: 5
        color: Qt.lighter(Appearance.colors.colLayer1, 1 + root.heat(keyLabel) * 1.4)
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        Column {
            anchors.centerIn: parent
            spacing: 4
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.parent.keyLabel
                font.family: Appearance.font.family.monospace
                font.pixelSize: 20
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: `${root.count(parent.parent.keyLabel)}`
                color: Appearance.colors.colSubtext
                font.family: Appearance.font.family.monospace
                font.pixelSize: 12
                transform: Translate { y: 2 }
            }
        }
        ToolTip.visible: hoverArea.containsMouse
        ToolTip.text: `${keyLabel}: ${root.count(keyLabel)}`
        MouseArea { id: hoverArea; anchors.fill: parent; hoverEnabled: true }
    }
}
