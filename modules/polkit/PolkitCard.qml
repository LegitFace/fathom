import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// The password prompt itself, for one polkit request (`flow`: an AuthFlow, or anything with the
// same properties, as in dev/showcase.qml). Enter authenticates, Esc cancels.
Surface {
    id: card
    required property var flow
    signal cancel()

    implicitWidth: 400
    implicitHeight: col.implicitHeight + 48

    function submit() {
        if (!flow?.isResponseRequired || field.text === "") return;
        flow.submit(field.text);
        field.text = "";
    }
    function focusInput() { field.input.forceActiveFocus(); }

    // polkit asks again after a wrong password: start from an empty field.
    Connections {
        target: card.flow
        ignoreUnknownSignals: true
        function onIsResponseRequiredChanged() { if (card.flow.isResponseRequired) { field.text = ""; card.focusInput(); } }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 24
        spacing: 14

        RowLayout {
            spacing: 10
            Icon { name: "shield"; size: 20; color: Theme.accent }
            T { text: "Authentication required"; size: 17; weight: Font.Bold }
        }
        T {
            Layout.fillWidth: true
            text: card.flow?.message ?? ""
            wrapMode: Text.Wrap
            color: Theme.mute
            size: 13
        }
        Mono {
            Layout.fillWidth: true
            visible: text !== ""
            text: card.flow?.actionId ?? ""
            color: Theme.dim
            font.capitalization: Font.MixedCase     // an identifier: keep its case
            elide: Text.ElideMiddle
        }
        Field {
            id: field
            Layout.fillWidth: true
            Layout.topMargin: 4
            icon: "key-round"
            placeholder: (card.flow?.inputPrompt || "Password").replace(/:\s*$/, "")
            input.echoMode: card.flow?.responseVisible ? TextInput.Normal : TextInput.Password
            enabled: card.flow?.isResponseRequired ?? false
            onAccepted: card.submit()
            onKeyPressed: e => { if (e.key === Qt.Key_Escape) { card.cancel(); e.accepted = true; } }
        }
        T {
            Layout.fillWidth: true
            visible: text !== ""
            text: card.flow?.supplementaryMessage ?? ""
            color: card.flow?.supplementaryIsError ? Theme.danger : Theme.mute
            wrapMode: Text.Wrap
            size: 12.5
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8
            Item { Layout.fillWidth: true }
            PillButton { text: "Cancel"; onClicked: card.cancel() }
            PillButton { text: "Authenticate"; solid: true; onClicked: card.submit() }
        }
    }
}
