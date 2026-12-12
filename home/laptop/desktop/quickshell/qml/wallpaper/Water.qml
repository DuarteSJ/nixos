import QtQuick
import qs.services

// Still water (shaders/water.frag) in the colours of the old minimal-mountain
// image: slate water, its blue sky reflected along the top.  Used as the
// wallpaper (Wallpaper.qml) and as the lock screen's background
// (LockContent.qml).
//
// Animates at 60 fps while `smooth`, otherwise at 10 fps; not at all while
// `paused`.  `still` is the static version: frozen.
Item {
    id: root

    property bool paused: false
    property bool smooth: true
    property bool still: false

    // Time follows the clock, so a late tick doesn't slow the water down.
    property real lastTick: 0
    Timer {
        running: root.visible && !root.paused && !root.still
        interval: root.smooth ? 16 : 100
        repeat: true
        onRunningChanged: root.lastTick = Date.now()
        onTriggered: {
            const now = Date.now();
            water.time += Math.min(0.15, (now - root.lastTick) / 1000);
            root.lastTick = now;
        }
    }

    ShaderEffect {
        id: water
        anchors.fill: parent

        property vector2d res: Qt.vector2d(width, height)
        property real time: 0
        // Slate water (base03) with base01 shadows, the sky (base0F)
        // reflected across the top.
        property color deep: Theme.surface
        property color shallow: Theme.subtle
        property color sky: Theme.sky
        property color light: Qt.lighter(Theme.sky, 1.35)

        fragmentShader: Qt.resolvedUrl("shaders/water.frag.qsb")
        onStatusChanged: if (status === ShaderEffect.Error) console.warn("Water: shader failed:", log)
    }
}
