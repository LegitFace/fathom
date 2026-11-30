import QtQuick
import qs.config

Text {
    property real size: 13
    property int weight: Font.Normal
    color: Theme.fg
    font.family: Theme.sans
    font.pixelSize: Theme.fs(size)
    font.letterSpacing: -0.1
    // Inter Tight ships as one variable font; pin the axis so every size gets the weight.
    font.weight: weight
    font.variableAxes: ({ wght: weight })
    elide: Text.ElideRight
    // Most of what this shows comes from outside (window titles, Wi-Fi names, the clipboard): the
    // default format would render tags in it and fetch <img> addresses.
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
    // Native (hinted, LCD-aligned) at every size: the curve renderer left jagged
    // edges on display type. Weight comes from the pinned axis above.
    renderType: Text.NativeRendering
}
