import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

Surface {
    id: root
    implicitWidth: 340
    implicitHeight: col.implicitHeight + 44

    SystemClock { id: clock; precision: SystemClock.Seconds }
    property int year: clock.date.getFullYear()
    property int month: clock.date.getMonth()
    readonly property int ws: Config.general.weekStart

    function shift(d) {
        const m = month + d;
        year += Math.floor(m / 12);
        month = ((m % 12) + 12) % 12;
    }

    readonly property var days: {
        const first = new Date(year, month, 1);
        const lead = (first.getDay() - ws + 7) % 7;
        const out = [];
        for (let i = 0; i < 42; i++) out.push(new Date(year, month, 1 - lead + i));
        return out;
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 22
        spacing: 16

        Row {
            spacing: 8
            T {
                id: big
                text: Qt.formatTime(clock.date, Config.general.clock24h ? "HH:mm" : "h:mm")
                size: 58
                weight: Font.Black
                font.letterSpacing: -3
            }
            Text {
                anchors.baseline: big.baseline
                text: Qt.formatTime(clock.date, "ss")
                color: Theme.accent
                font.family: Theme.pixel
                font.pixelSize: Theme.fs(24)
            }
        }
        Mono { text: Qt.formatDate(clock.date, "dddd · d MMMM yyyy"); Layout.topMargin: -10 }

        // Weather, once a location is set (Settings → General).
        ColumnLayout {
            Layout.fillWidth: true
            visible: Weather.ready
            spacing: 14
            Component.onCompleted: Weather.ref()
            Component.onDestruction: Weather.unref()
            Divider {}
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Icon { name: Weather.icon; size: 26; color: Theme.accent }
                T { text: Weather.deg(Weather.temp); size: 26; weight: Font.Bold; font.letterSpacing: -1 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    T { text: Weather.condition; size: 13; weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                    Mono { text: "Feels " + Weather.deg(Weather.feels) + " · " + Weather.place; Layout.fillWidth: true; elide: Text.ElideRight }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 0
                Repeater {
                    model: Weather.daily.slice(1, 4)
                    // A plain Item fills its third (a nested layout can't grow past its content).
                    Item {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: fc.implicitHeight
                        Column {
                            id: fc
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 5
                            Mono { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().dayName(modelData.date.getDay(), Locale.ShortFormat) }
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Weather.iconFor(modelData.code, true); size: 17; color: Theme.mute }
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 6
                                Mono { text: Weather.deg(modelData.max); color: Theme.fg }
                                Mono { text: Weather.deg(modelData.min); color: Theme.dim }
                            }
                        }
                    }
                }
            }
        }

        Divider {}

        RowLayout {
            Layout.fillWidth: true
            T { text: Qt.locale().standaloneMonthName(root.month) + " " + root.year; size: 15; weight: Font.DemiBold; Layout.fillWidth: true }
            IconButton { icon: "rotate-ccw"; size: 13; visible: root.month !== clock.date.getMonth() || root.year !== clock.date.getFullYear(); onClicked: { root.year = clock.date.getFullYear(); root.month = clock.date.getMonth(); } }
            IconButton { icon: "chevron-left"; onClicked: root.shift(-1) }
            IconButton { icon: "chevron-right"; onClicked: root.shift(1) }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 2
            columnSpacing: 2
            Repeater {
                model: 7
                Mono {
                    required property int index
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale().dayName((index + root.ws) % 7, Locale.NarrowFormat)
                    color: Theme.dim
                }
            }
            Repeater {
                model: root.days
                Item {
                    id: day
                    required property var modelData
                    required property int index
                    Rise { index: Math.floor(day.index / 7) + day.index % 7 }
                    readonly property bool inMonth: modelData.getMonth() === root.month
                    readonly property bool today: modelData.toDateString() === clock.date.toDateString()
                    readonly property bool weekend: modelData.getDay() === 0 || modelData.getDay() === 6
                    Layout.fillWidth: true
                    implicitHeight: 34
                    Rectangle {
                        anchors.centerIn: parent
                        width: 30; height: 30
                        radius: Theme.radiusSmall / 1.5
                        color: parent.today ? Theme.fg : "transparent"
                    }
                    T {
                        anchors.centerIn: parent
                        text: parent.modelData.getDate()
                        size: 12.5
                        weight: parent.today ? Font.Bold : Font.Normal
                        color: parent.today ? Theme.bg : !parent.inMonth ? Theme.alpha(Theme.dim, 0.5) : parent.weekend ? Theme.mute : Theme.fg
                    }
                }
            }
        }
    }

    WheelHandler { onWheel: e => root.shift(e.angleDelta.y > 0 ? -1 : 1) }
}
