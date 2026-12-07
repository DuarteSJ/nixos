import QtQuick
import qs.services

// Still water (shaders/water.frag) in the colours of the old minimal-mountain
// image: slate water, its blue sky reflected along the top.  ripple(x, y,
// strength) drops a ripple.  Used as the wallpaper (Wallpaper.qml) and as
// the lock screen's background (LockContent.qml).
// The water is one endless plane; `pan` (px) is where along it the view
// sits (Wallpaper.qml moves it a screen width per workspace).
//
// Animates at 30 fps while `smooth` or while ripples spread (slow water
// needs no more), otherwise at 10 fps; not at all while `paused`.  `still`
// is the static version: frozen, and clicks don't ripple it.
Item {
    id: root

    property bool paused: false
    property bool smooth: true
    property bool still: false
    property real pan: 0

    // ── ripples: a ring of eight (x, y, start time, strength) ───────────
    property int next: 0
    property real lastRipple: -100
    function ripple(x, y, strength) {
        if (still) return;
        water["r" + next] = Qt.vector4d(x + pan, y, water.time, strength);   // on the plane
        next = (next + 1) % 8;
        lastRipple = water.time;
    }

    // Going still mid-ripple would freeze the ring: clear them first.
    onStillChanged: if (still) { for (let i = 0; i < 8; i++) water["r" + i] = Qt.vector4d(0, 0, 0, 0); lastRipple = -100; }

    readonly property bool rippling: water.time - lastRipple < 3.5
    // Time follows the clock, so a late tick doesn't slow the water down.
    property real lastTick: 0
    Timer {
        running: root.visible && !root.paused && !root.still
        interval: root.smooth || root.rippling ? 33 : 100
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
        property real pan: root.pan
        // Slate water (base03) with base01 shadows, the sky (base0F)
        // reflected across the top.
        property color deep: Theme.surface
        property color shallow: Theme.subtle
        property color sky: Theme.sky
        property color light: Qt.lighter(Theme.sky, 1.35)
        property color crest: Theme.fgBright
        property vector4d r0; property vector4d r1; property vector4d r2; property vector4d r3
        property vector4d r4; property vector4d r5; property vector4d r6; property vector4d r7

        fragmentShader: Qt.resolvedUrl("shaders/water.frag.qsb")
        onStatusChanged: if (status === ShaderEffect.Error) console.warn("Water: shader failed:", log)
    }
}
