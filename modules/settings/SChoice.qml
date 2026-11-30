import QtQuick
import qs.components

SRow {
    id: r
    property var options: []
    property var current
    signal picked(var v)
    Segmented { options: r.options; current: r.current; onPicked: v => r.picked(v) }
}
