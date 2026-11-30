import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services
import qs.components

// Drag-and-drop bar layout. Grab a chip: a lifted copy follows the pointer, its slot
// collapses, and the column under the pointer opens a gap where it will land.
// Dropping on "Available" removes a module; dragging from there adds one.
Item {
    id: ed
    property var layout: ({ left: [], center: [], right: [] })
    signal edited(var layout)
    implicitHeight: content.implicitHeight

    readonly property var all: ["launcher", "workspaces", "window", "clock", "media", "tray", "resources", "network",
        "audio", "mic", "battery", "notifications", "quicksettings", "power", "keyboard", "clipboard", "screenshot", "caffeine", "weather"]
    readonly property var sections: ["left", "center", "right"]
    readonly property var unused: all.filter(m => !sections.some(s => layout[s].indexOf(m) !== -1))

    readonly property int chipH: 34
    readonly property int gap: 4

    // Drag state. `over` is a section name, "pool", or "".
    property string dragMod: ""
    property string from: ""
    property string over: ""
    property int overIdx: -1
    property point grab        // pointer offset inside the chip
    property point pos         // pointer, in editor coordinates
    readonly property bool dragging: dragMod !== ""

    function commit(fn) {
        const l = { left: Array.from(layout.left), center: Array.from(layout.center), right: Array.from(layout.right) };
        fn(l);
        edited(l);
    }

    function begin(mod, src, chip, mouse) {
        dragMod = mod;
        from = src;
        grab = Qt.point(mouse.x, mouse.y);
        move(chip.mapToItem(ed, mouse.x, mouse.y));
    }
    function move(p) {
        pos = p;
        over = "";
        overIdx = -1;
        for (const z of zones.concat([pool])) {
            const q = z.mapFromItem(ed, p.x, p.y);
            // Columns reach down to the tallest one, so the space under a short column counts.
            const bottom = z.sec === "pool" ? z.height : zonesRow.height;
            if (q.x < 0 || q.y < -12 || q.x > z.width || q.y > bottom + 12) continue;
            over = z.sec;
            if (z.sec !== "pool") {
                // Slots are evenly spaced, so the index is arithmetic: no jitter while gaps animate.
                const n = layout[z.sec].filter(m => m !== dragMod).length;
                overIdx = Math.max(0, Math.min(n, Math.round((q.y - z.listTop - chipH / 2) / (chipH + gap))));
            }
            break;
        }
    }
    function drop() {
        const mod = dragMod, src = from, dst = over, idx = overIdx;
        dragMod = "";
        over = "";
        if (!dst || (dst === "pool" && src === "pool")) return;
        commit(l => {
            if (src !== "pool") l[src] = l[src].filter(m => m !== mod);
            if (dst !== "pool") l[dst].splice(idx, 0, mod);
        });
    }

    readonly property var zones: [zl, zc, zr]
    readonly property Item poolZone: pool
    Component.onCompleted: if (Quickshell.env("FATHOM_DEV")) Shell.dev.editor = ed

    component Chip: Rectangle {
        id: chip
        property string mod
        property string src
        property bool lifted: ed.dragging && ed.dragMod === mod
        property bool ghost: false
        implicitHeight: ed.chipH
        radius: Theme.radiusSmall / 2
        color: ghost ? Theme.bg3 : ma.containsMouse ? Theme.hover : Theme.alpha(Theme.fg, 0.03)
        border.width: 1
        border.color: ghost ? Theme.accent : ma.containsMouse ? Theme.line2 : Theme.line
        Behavior on color { CAnim {} }
        Behavior on border.color { CAnim {} }

        Rise { index: 0; target: chip; auto: !chip.ghost }

        Icon { id: grip; x: 8; anchors.verticalCenter: parent.verticalCenter; name: chip.src === "pool" && !chip.ghost ? "plus" : "grip-vertical"; size: 13; color: chip.ghost ? Theme.accent : Theme.dim }
        Mono { anchors.left: grip.right; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: chip.mod; color: Theme.fg; size: 10 }
        IconButton {
            visible: !chip.ghost && chip.src !== "pool" && ma.containsMouse && !ed.dragging
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 26
            icon: "x"
            size: 12
            tint: Theme.mute
            onClicked: ed.commit(l => { l[chip.src] = l[chip.src].filter(m => m !== chip.mod); })
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            anchors.rightMargin: chip.src !== "pool" ? 28 : 0
            enabled: !chip.ghost
            hoverEnabled: true
            preventStealing: true      // keep the settings Flickable from taking the drag
            cursorShape: ed.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property point press
            onPressed: m => press = Qt.point(m.x, m.y)
            onPositionChanged: m => {
                if (!pressed) return;
                if (!ed.dragging && Math.hypot(m.x - press.x, m.y - press.y) > 4) ed.begin(chip.mod, chip.src, chip, m);
                if (ed.dragging) ed.move(mapToItem(ed, m.x, m.y));
            }
            onReleased: {
                if (ed.dragging) ed.drop();
                else if (chip.src === "pool") ed.commit(l => l.right.push(chip.mod));
            }
        }
    }

    component Zone: Rectangle {
        id: zone
        property string sec
        property string label
        readonly property bool hot: ed.over === sec
        readonly property real listTop: list.y
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        implicitHeight: list.y + list.implicitHeight + 12
        radius: Theme.radiusSmall
        color: hot ? Theme.alpha(Theme.accent, 0.05) : "transparent"
        border.width: 1
        border.color: hot ? Theme.alpha(Theme.accent, 0.6) : Theme.line2
        Behavior on color { CAnim {} }
        Behavior on border.color { CAnim {} }
        Behavior on implicitHeight { Anim { duration: Theme.med } }

        RowLayout {
            id: head
            x: 12; y: 10
            width: parent.width - 24
            Mono { text: zone.label; color: zone.hot ? Theme.accent : Theme.fg }
            Item { Layout.fillWidth: true }
            Mono { text: String(ed.layout[zone.sec].length).padStart(2, "0"); color: Theme.dim }
        }
        Column {
            id: list
            x: 8
            y: head.y + head.height + 10
            width: parent.width - 16
            spacing: 0
            Repeater {
                model: ScriptModel { values: Array.from(ed.layout[zone.sec]) }
                Item {
                    id: slot
                    required property string modelData
                    required property int index
                    readonly property bool lifted: ed.dragMod === modelData && ed.from === zone.sec
                    // Index among the chips that stay put (the lifted one doesn't count).
                    readonly property int stayIdx: ed.dragging && ed.from === zone.sec && index > ed.layout[zone.sec].indexOf(ed.dragMod) ? index - 1 : index
                    readonly property bool gapHere: zone.hot && !lifted && ed.overIdx === stayIdx
                    width: list.width
                    height: lifted ? 0 : (gapHere ? ed.chipH + ed.gap : 0) + ed.chipH + ed.gap
                    clip: lifted
                    Behavior on height { Anim { duration: Theme.med } }
                    Chip {
                        width: parent.width
                        y: slot.gapHere ? ed.chipH + ed.gap : 0
                        mod: slot.modelData
                        src: zone.sec
                        opacity: slot.lifted ? 0 : 1
                        Behavior on y { Anim { duration: Theme.med } }
                        Behavior on opacity { Anim { duration: Theme.fast } }
                    }
                }
            }
            Item {
                width: list.width
                height: zone.hot && ed.overIdx === ed.layout[zone.sec].filter(m => m !== ed.dragMod).length ? ed.chipH + ed.gap : 0
                Behavior on height { Anim { duration: Theme.med } }
            }
            Mono {
                visible: ed.layout[zone.sec].length === 0 && !zone.hot
                text: "Drop modules here"
                color: Theme.dim
                size: 9.5
                height: ed.chipH
                leftPadding: 6
            }
        }
    }

    ColumnLayout {
        id: content
        width: parent.width
        spacing: 14

        RowLayout {
            id: zonesRow
            Layout.fillWidth: true
            spacing: 12
            Zone { id: zl; sec: "left"; label: "Left" }
            Zone { id: zc; sec: "center"; label: "Center" }
            Zone { id: zr; sec: "right"; label: "Right" }
        }

        Rectangle {
            id: pool
            readonly property string sec: "pool"
            readonly property bool hot: ed.over === "pool" && ed.from !== "pool"
            Layout.fillWidth: true
            implicitHeight: poolCol.implicitHeight + 24
            radius: Theme.radiusSmall
            color: hot ? Theme.alpha(Theme.danger, 0.06) : "transparent"
            border.width: 1
            border.color: hot ? Theme.alpha(Theme.danger, 0.6) : Theme.line
            Behavior on color { CAnim {} }
            Behavior on border.color { CAnim {} }
            ColumnLayout {
                id: poolCol
                x: 12; y: 12
                width: parent.width - 24
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Mono { text: pool.hot ? "Drop to remove" : "Available"; color: pool.hot ? Theme.danger : Theme.fg }
                    Item { Layout.fillWidth: true }
                    Mono { text: "Drag into a column · click adds right"; color: Theme.dim; size: 9.5 }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: ScriptModel { values: ed.unused }
                        Chip {
                            required property string modelData
                            width: 150
                            mod: modelData
                            src: "pool"
                            opacity: lifted ? 0.25 : 1
                            Behavior on opacity { Anim { duration: Theme.fast } }
                        }
                    }
                    Mono { visible: ed.unused.length === 0; text: "Every module is in use"; color: Theme.dim; size: 9.5 }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            PillButton {
                text: "Reset layout"
                icon: "rotate-ccw"
                implicitHeight: 30
                visible: ["left", "center", "right"].some(s => JSON.stringify(Array.from(ed.layout[s])) !== JSON.stringify(Array.from(Config.defaults.bar[s])))
                onClicked: ed.edited({ left: Array.from(Config.defaults.bar.left), center: Array.from(Config.defaults.bar.center), right: Array.from(Config.defaults.bar.right) })
            }
        }
    }

    // The lifted chip. Not in a layout, drawn over everything.
    Chip {
        id: ghostChip
        ghost: true
        visible: ed.dragging
        z: 100
        width: zl.width - 16
        height: ed.chipH
        mod: ed.dragMod
        src: ed.from
        x: ed.pos.x - ed.grab.x
        y: ed.pos.y - ed.grab.y
        scale: ed.dragging ? 1.04 : 0.9
        rotation: ed.dragging ? -1.5 : 0
        Behavior on scale { Anim { duration: Theme.fast } }
        Behavior on rotation { Anim { duration: Theme.med } }
        layer.enabled: ed.dragging && Theme.shadows
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.8
            shadowVerticalOffset: 8
            shadowColor: Qt.rgba(0, 0, 0, 0.6)
        }
    }
}
