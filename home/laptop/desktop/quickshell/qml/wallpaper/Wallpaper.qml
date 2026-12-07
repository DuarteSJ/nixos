import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services

// The wallpaper: still water (shaders/water.frag) in the colours of the old
// minimal-mountain image -- slate water, its blue sky reflected along the
// top -- one per monitor, on Hyprland's background layer.  Moving the mouse over
// bare desktop trails small ripples; a click drops a bigger one.
//
// It only animates when it can be seen: smoothly on an empty workspace or
// while ripples spread, slowly (10 fps) behind windows, not at all under a
// fullscreen window or the lock screen.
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

    // ── ripples: a ring of eight (x, y, start time, strength) ───────────
    property int next: 0
    property real lastRipple: -100
    function ripple(x, y, strength) {
        water["r" + next] = Qt.vector4d(x, y, water.time, strength);
        next = (next + 1) % 8;
        lastRipple = water.time;
    }

    // ── when to animate ─────────────────────────────────────────────────
    readonly property bool paused: Shell.locked || (workspace?.hasFullscreen ?? false)
    readonly property bool empty: (workspace?.toplevels?.values?.length ?? 0) === 0
    readonly property bool rippling: water.time - lastRipple < 3.5
    FrameAnimation {
        running: !wall.paused && (wall.empty || wall.rippling)
        onTriggered: water.time += Math.min(frameTime, 0.05)
    }
    Timer {
        running: !wall.paused && !wall.empty && !wall.rippling
        interval: 100
        repeat: true
        onTriggered: water.time += 0.1
    }

    ShaderEffect {
        id: water
        anchors.fill: parent

        property vector2d res: Qt.vector2d(width, height)
        property real time: 0
        // After the old minimal-mountain wallpaper: slate water (base03)
        // with base01 shadows, its blue sky reflected across the top.
        property color deep: Theme.surface
        property color shallow: Theme.subtle
        property color sky: Theme.sky
        property color light: Qt.lighter(Theme.sky, 1.35)
        property color crest: Theme.fgBright
        property vector4d r0; property vector4d r1; property vector4d r2; property vector4d r3
        property vector4d r4; property vector4d r5; property vector4d r6; property vector4d r7

        fragmentShader: Qt.resolvedUrl("shaders/water.frag.qsb")
        onStatusChanged: if (status === ShaderEffect.Error) console.warn("Wallpaper: water shader failed:", log)
    }

    // Mouse on bare desktop: a small ripple every ~70 px of travel; a click
    // drops a big one.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        property real lx: -1e4
        property real ly: -1e4
        onPositionChanged: m => {
            if (Math.hypot(m.x - lx, m.y - ly) < 70) return;
            lx = m.x; ly = m.y;
            wall.ripple(m.x, m.y, 0.35);
        }
        onPressed: m => wall.ripple(m.x, m.y, 1.0)
    }
}
