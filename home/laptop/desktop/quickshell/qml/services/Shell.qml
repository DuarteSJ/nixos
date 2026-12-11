pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Shell-wide UI state, flipped over IPC (see shell.qml).
Singleton {
    property bool sessionOpen: false
    property bool launcherOpen: false
    property bool recording: false
    property bool dashboard: false       // the dashboard is open (Super+W)
    property string dashboardScreen: ""  // ...on this monitor (focused at toggle)
    property bool locked: false          // real session lock (LockScreen.qml)
    property bool lockPreview: false     // the same screen, no lock
    // The water (wallpaper and lock screen) still or moving; Super+Shift+N.
    // Remembered across restarts.
    property bool wallpaperStatic: false
    function toggleWallpaper() {
        wallpaperStatic = !wallpaperStatic;
        wallpaperMode.setText(wallpaperStatic ? "static" : "animated");
    }
    FileView {
        id: wallpaperMode
        path: Quickshell.statePath("wallpaper-mode")
        printErrors: false
        onLoaded: wallpaperStatic = text().trim() === "static"
    }

    // Workspace peek (WorkspacePeek.qml): shown while Super is held.  Hyprland
    // turns Super down/up into `hl.dsp.event("peek:down"/"peek:up")`, which
    // arrive here as `custom` events on its event socket: no process per
    // keypress.  Only after `peekDelay` ms of holding, so quick shortcuts
    // (Super+Q, Super+2...) don't flash it.
    readonly property int peekDelay: 200
    property bool peek: false
    Timer { id: peekTimer; interval: peekDelay; onTriggered: peek = true }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            if (event.data === "peek:down") { if (!peek) peekTimer.restart(); }
            else if (event.data === "peek:up") { peekTimer.stop(); peek = false; }
        }
    }

    // Screen of the focused Hyprland monitor (popups open there).
    readonly property var focusedScreen:
        Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    // Pick up a recording already running when the shell (re)starts.  The
    // screenrec script sends `rec stop` whenever its recorder exits.
    Process {
        running: true
        command: ["pgrep", "-x", "wf-recorder"]
        onExited: code => recording = code === 0
    }
}
