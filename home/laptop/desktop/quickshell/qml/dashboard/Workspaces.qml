import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

// Workspaces of one monitor (what the bar's left group used to show):
// numbered tiles, the active one filled, occupied ones with a dot, urgent
// ones outlined red; click to go there.  Under them: the focused window's
// title on that monitor, and REC while recording.
Column {
    id: root

    required property var monitor   // HyprlandMonitor
    readonly property int activeId: monitor?.activeWorkspace?.id ?? -1

    spacing: 12

    Flow {
        width: parent.width
        spacing: 6

        Repeater {
            model: WorkspaceList.ids

            delegate: Rectangle {
                id: cell
                required property int modelData
                readonly property bool active: modelData === root.activeId
                readonly property bool occupied: WorkspaceList.occupied(modelData)
                readonly property bool urgent: WorkspaceList.byId(modelData)?.urgent ?? false

                width: 36; height: 36
                radius: 10
                color: active ? Theme.accent
                     : mouse.containsMouse ? Theme.glassFillStrong
                     : Theme.glassFill
                border.width: urgent ? 1 : 0
                border.color: Theme.red
                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: cell.occupied && !cell.active ? -2 : 0
                    text: cell.modelData
                    color: cell.urgent ? Theme.red
                         : cell.active ? Theme.bg
                         : cell.occupied ? Theme.fgBright
                         : Theme.subtle
                    font { family: Theme.font; pixelSize: 14; bold: cell.active }
                }
                Rectangle {
                    visible: cell.occupied && !cell.active
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
                    width: 4; height: 4; radius: 2
                    color: Theme.accent
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WorkspaceList.goTo(cell.modelData)
                }
            }
        }
    }

    // Focused window on this monitor.
    Text {
        readonly property var win: Hyprland.activeToplevel
        readonly property bool here: win !== null && win.monitor === root.monitor
        width: parent.width
        visible: here && (win.title ?? "") !== ""
        text: here ? win.title : ""
        elide: Text.ElideRight
        color: Theme.muted
        font { family: Theme.font; pixelSize: 13 }
    }

    // Recording: click to stop.
    Rectangle {
        visible: Shell.recording
        width: rec.implicitWidth + 20
        height: 26
        radius: 6
        color: Theme.red
        Text {
            id: rec
            anchors.centerIn: parent
            text: "■ REC  ·  click to stop"
            color: Theme.bg
            font { family: Theme.font; pixelSize: 12; bold: true }
        }
        SequentialAnimation on opacity {
            running: Shell.recording
            loops: Animation.Infinite
            NumberAnimation { to: 0.55; duration: 800; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutSine }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Quickshell.execDetached(["screenrec"])
        }
    }
}
