import QtQuick
import qs.config
import qs.components

// One clock character that crossfades in place when it changes.
Item {
    id: d
    property string text
    property bool pixel: false
    property bool light: false
    property color tint: Theme.fg
    property real px: 200
    property real extra: 0          // trailing space
    implicitWidth: Math.max(a.implicitWidth, b.implicitWidth) + extra
    implicitHeight: a.implicitHeight
    Behavior on implicitWidth { Anim { duration: Theme.slow } }

    property bool flip: false
    onTextChanged: {
        if (!a.text) { a.text = text; return; }   // first value: no fade
        flip = !flip;
        (flip ? b : a).text = text;
    }

    component Face: Text {
        readonly property int w: d.light ? Font.Light : Font.Black
        color: d.tint
        font.family: d.pixel ? Theme.pixel : Theme.sans
        font.pixelSize: d.px
        font.weight: w
        font.variableAxes: ({ wght: w })
        font.letterSpacing: d.pixel ? -d.px * 0.1 : -d.px * 0.05
        renderType: Text.NativeRendering
        Behavior on opacity { NumberAnimation { duration: Theme.motion ? 500 : 0; easing.type: Easing.InOutQuad } }
        Behavior on color { CAnim {} }
    }
    Face { id: a; opacity: d.flip ? 0 : 1 }
    Face { id: b; opacity: d.flip ? 1 : 0 }
}
