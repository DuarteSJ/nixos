import QtQuick
import Quickshell
import qs.services

// Month calendar for the dashboard (Monday first, today highlighted).  No
// clock or date header: the dashboard shows those above it.
Item {
    id: cal

    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property date today: clock.date
    readonly property int year: today.getFullYear()
    readonly property int month: today.getMonth()
    readonly property int lead: (new Date(year, month, 1).getDay() + 6) % 7
    readonly property int days: new Date(year, month + 1, 0).getDate()
    readonly property real wantedHeight: col.implicitHeight

    Column {
        id: col
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        spacing: 10

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 7
            columnSpacing: 2
            rowSpacing: 2

            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Text {
                    required property string modelData
                    required property int index
                    width: 32; height: 22
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: index >= 5 ? Theme.purple : Theme.muted
                    font { family: Theme.font; pixelSize: Theme.fontSize - 3 }
                }
            }

            Repeater {
                model: cal.lead + cal.days
                Rectangle {
                    required property int index
                    readonly property int day: index - cal.lead + 1
                    readonly property bool isToday: day === cal.today.getDate()
                    width: 32; height: 28
                    radius: 14
                    color: isToday ? Theme.accent : "transparent"
                    Text {
                        anchors.centerIn: parent
                        visible: parent.day > 0
                        text: parent.day
                        color: parent.isToday ? Theme.bg : Theme.fg
                        font { family: Theme.font; pixelSize: Theme.fontSize - 2; bold: parent.isToday }
                    }
                }
            }
        }
    }
}
