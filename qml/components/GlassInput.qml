import QtQuick
import "../theme"

Rectangle {
    id: inputBox
    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property alias readOnly: field.readOnly
    property int echoMode: TextInput.Normal
    property bool showPasswordToggle: false
    property int rightPaddingExtra: 12

    property bool _passwordRevealed: false

    height: 42
    radius: Theme.radiusInput
    color: field.activeFocus ? Theme.glassSurfaceElevated : Theme.glassSurfaceSubtle
    border.color: field.activeFocus ? Theme.borderFocus : Theme.specularTopLeft
    border.width: field.activeFocus ? 1.4 : 1.0
    Behavior on border.color { ColorAnimation { duration: 120 } }
    Behavior on color { ColorAnimation { duration: 120 } }

    // Subtle top specular highlight inside input well
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 1
        height: 14
        radius: parent.radius - 1
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.25) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }

    TextInput {
        id: field
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: inputBox.showPasswordToggle ? 36 : inputBox.rightPaddingExtra
        verticalAlignment: TextInput.AlignVCenter
        font.family: echoMode === TextInput.Password
                     ? (Qt.platform.os === "windows" ? "Segoe UI"
                        : Qt.platform.os === "osx" ? ".AppleSystemUIFont"
                        : "Noto Sans")
                     : Theme.fontFamily
        font.pixelSize: echoMode === TextInput.Password ? 15 : 13
        font.letterSpacing: echoMode === TextInput.Password ? 1.5 : 0
        passwordCharacter: "•"
        activeFocusOnTab: !inputBox.readOnly
        color: Theme.textPrimary
        clip: true
        selectByMouse: true
        echoMode: inputBox.showPasswordToggle
                  ? (inputBox._passwordRevealed ? TextInput.Normal : TextInput.Password)
                  : inputBox.echoMode

        property string placeholderText: ""

        Text {
            anchors.fill: parent
            verticalAlignment: TextInput.AlignVCenter
            text: field.placeholderText
            font.family: Theme.fontFamily
            font.pixelSize: 13
            color: Theme.textPlaceholder
            elide: Text.ElideRight
            visible: field.text.length === 0
        }
    }

    // Optional Password Reveal Toggle Icon
    Item {
        width: 28
        height: 28
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        visible: inputBox.showPasswordToggle

        MatIcon {
            anchors.centerIn: parent
            text: inputBox._passwordRevealed ? "visibility_off" : "visibility"
            font.pixelSize: 17
            color: revealMouse.containsMouse ? Theme.textPrimary : Theme.textSubtle
        }

        MouseArea {
            id: revealMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: inputBox._passwordRevealed = !inputBox._passwordRevealed
        }
    }
}
