import QtQuick
import qs.config

Text {
    property real size: 10.5
    color: Theme.mute
    font.family: Theme.mono
    font.pixelSize: Theme.fs(size)
    font.letterSpacing: size * 0.06
    font.capitalization: Font.AllUppercase
    elide: Text.ElideRight
    textFormat: Text.PlainText      // see T.qml
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
