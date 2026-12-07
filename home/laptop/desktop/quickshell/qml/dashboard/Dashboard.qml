import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.panels

// The dashboard (Super+W): everything the bar used to show, in one card on
// the monitor that was focused when it opened (Shell.dashboardScreen).
//   left    time and date (click copies them), workspaces, the focused
//           window's title, REC, this month's calendar
//   middle  sound, network
//   right   bluetooth, system, battery
// Esc, Super+W or a click outside closes it.
PanelWindow {
    id: dash

    readonly property bool open: Shell.dashboard
    readonly property var hyprMonitor: Hyprland.monitors.values.find(m => m.name === Shell.dashboardScreen) ?? null

    screen: Quickshell.screens.find(s => s.name === Shell.dashboardScreen) ?? Quickshell.screens[0]
    visible: open || card.opacity > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    WlrLayershell.namespace: "qs-dashboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // What the panels expect from the drawer they used to live in:
    // `contentShown` while open, and stagger(i) for their rows' cascade.
    // (`progress`, not `reveal`: a property named like the id would shadow
    // it inside stagger() and turn every opacity into NaN.)
    Item {
        id: reveal
        visible: false
        property bool contentShown: dash.open
        property real progress: contentShown ? 1 : 0
        Behavior on progress { NumberAnimation { duration: reveal.contentShown ? 520 : 120; easing.type: Easing.OutCubic } }
        function stagger(i) { return Math.max(0, Math.min(1, progress * 1.8 - i * 0.09)); }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    function copyDate() {
        Quickshell.execDetached(["sh", "-c",
            "d=$(date +'%d-%m-%Y · %H:%M'); printf %s \"$d\" | wl-copy && notify-send '📋 Date copied' \"$d\""]);
    }

    // Dim the desktop; a click on it closes.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.35)
        opacity: dash.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        MouseArea { anchors.fill: parent; onClicked: Shell.dashboard = false }
    }

    Item {
        focus: dash.open
        Keys.onEscapePressed: Shell.dashboard = false
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: columns.implicitWidth + 56
        height: columns.implicitHeight + 56
        radius: 18
        color: Theme.bg
        border.width: 1
        border.color: Theme.glassEdge

        opacity: dash.open ? 1 : 0
        scale: dash.open ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }   // clicks inside don't close it

        Row {
            id: columns
            anchors.centerIn: parent
            spacing: 36

            // ── left: time, workspaces, calendar ───────────────────────
            Column {
                width: 300
                spacing: 22

                Column {
                    opacity: reveal.stagger(0)
                    spacing: 2
                    Text {
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        color: Theme.fgBright
                        font { family: Theme.font; pixelSize: 56; weight: Font.Light }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dash.copyDate() }
                    }
                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                        color: Theme.accent
                        font { family: Theme.font; pixelSize: 15 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dash.copyDate() }
                    }
                }

                Workspaces {
                    width: parent.width
                    opacity: reveal.stagger(1)
                    monitor: dash.hyprMonitor
                }

                Calendar {
                    width: parent.width
                    height: wantedHeight
                    opacity: reveal.stagger(2)
                }
            }

            // ── middle: sound, network ─────────────────────────────────
            Column {
                width: 340
                spacing: 26
                AudioPanel { drawer: reveal; width: parent.width }
                NetworkPanel { drawer: reveal; width: parent.width }
            }

            // ── right: bluetooth, system, battery ──────────────────────
            Column {
                width: 340
                spacing: 26
                BluetoothPanel { drawer: reveal; width: parent.width }
                SystemPanel { drawer: reveal; width: parent.width }
                BatteryPanel { drawer: reveal; width: parent.width; visible: Stats.batPct >= 0 }
            }
        }
    }
}
