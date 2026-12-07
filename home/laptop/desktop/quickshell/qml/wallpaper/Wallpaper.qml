import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services

// The wallpaper: the water (Water.qml), one per monitor, on Hyprland's
// background layer.  Clicking bare desktop drops a ripple.  Super+Shift+N
// switches it to the static version and back (Shell.wallpaperStatic).
//
// It only animates when it can be seen: at 60 fps on an empty workspace or
// while ripples spread, slowly (10 fps) behind windows, not at all under a
// fullscreen window or the lock screen (which draws its own).
PanelWindow {
    id: wall

    required property var modelData
    readonly property var workspace: Hyprland.monitorFor(modelData)?.activeWorkspace ?? null

    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.bg

    WlrLayershell.namespace: "qs-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Water {
        id: water
        anchors.fill: parent
        paused: Shell.locked || (wall.workspace?.hasFullscreen ?? false)
        still: Shell.wallpaperStatic
        smooth: (wall.workspace?.toplevels?.values?.length ?? 0) === 0
    }

    MouseArea {
        anchors.fill: parent
        onPressed: m => water.ripple(m.x, m.y, 1.0)
    }
}
