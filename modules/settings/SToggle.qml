import QtQuick
import qs.components

SRow {
    id: r
    property bool checked
    signal toggled(bool v)
    Toggle { checked: r.checked; onToggled: v => r.toggled(v) }
}
