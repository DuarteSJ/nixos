import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services

// Workspace strip at the top of each screen while Super is held (Shell.peek):
// that monitor's current workspace filled, workspaces with windows bright,
// empty ones faint, urgent ones red.  Updates live, so holding Super and
// pressing a number shows where you landed.  Display only: clicks pass
// through to the windows underneath.
PanelWindow {
    id: peek

    required property var modelData
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property int activeId: monitor?.activeWorkspace?.id ?? -1
    readonly property bool shown: Shell.peek && !Shell.locked

    screen: modelData
    visible: shown || strip.opacity > 0
    anchors.top: true
    margins.top: 14
    implicitWidth: strip.width
    implicitHeight: strip.height
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}

    WlrLayershell.namespace: "qs-peek"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
        id: strip
        width: row.implicitWidth + 16
        height: 40
        radius: 12
        color: Theme.bg
        border.width: 1
        border.color: Theme.glassEdge
        opacity: peek.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: peek.shown ? 90 : 140 } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: WorkspaceList.ids

                delegate: Rectangle {
                    id: cell
                    required property int modelData
                    readonly property bool active: modelData === peek.activeId
                    readonly property bool urgent: WorkspaceList.byId(modelData)?.urgent ?? false

                    width: 28; height: 28
                    radius: 8
                    color: active ? Theme.accent : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData
                        color: cell.urgent ? Theme.red
                             : cell.active ? Theme.bg
                             : WorkspaceList.occupied(cell.modelData) ? Theme.fgBright
                             : Theme.subtle
                        font { family: Theme.font; pixelSize: 14; bold: cell.active }
                    }
                }
            }
        }
    }
}
