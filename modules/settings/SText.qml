import QtQuick
import qs.components

// Text setting: commits on Enter or when focus leaves.
SRow {
    id: r
    property string value
    property string placeholder
    property int fieldWidth: 220
    property bool mono: true
    signal committed(string v)
    Field {
        id: f
        implicitWidth: r.fieldWidth
        mono: r.mono
        placeholder: r.placeholder
        text: r.value
        onAccepted: r.committed(text)
        onFocusLost: if (text !== r.value) r.committed(text)
    }
}
