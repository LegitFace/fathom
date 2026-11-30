import QtQuick
import qs.config

Text {
    property string name
    property real size: 16
    text: Icons.get(name)
    color: Theme.fg
    font.family: Theme.icons
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    // native glyphs are hinted to the pixel grid and mangle when rotated
    renderType: rotation === 0 ? Text.NativeRendering : Text.QtRendering
}
