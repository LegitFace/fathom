import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

SRow {
    id: r
    property real value
    property real from: 0
    property real to: 1
    property real step: 0
    property string suffix: ""
    property int decimals: 0
    signal moved(real v)
    RowLayout {
        spacing: 14
        Slider { implicitWidth: 200; value: r.value; from: r.from; to: r.to; step: r.step; onMoved: v => r.moved(v) }
        Mono { text: r.value.toFixed(r.decimals) + r.suffix; color: Theme.fg; Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight }
    }
}
