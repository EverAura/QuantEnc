import QtQuick
import "../../theme"
import "../../components"

Item {
    id: keyTab
    property string currentSubView: "list"

    MatIcon {
        anchors.centerIn: parent
        text: "vpn_key"
        font.pixelSize: 420
        color: Theme.specularTopLeft
        opacity: 0.25
    }

    KeyList {
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 560)
        height: Math.min(parent.height - 10, 400)
        visible: keyTab.currentSubView === "list"
        onAddKeyRequested: {
            keyForm.resetForm()
            keyTab.currentSubView = "form"
        }
        onShareKeyRequested: (name, keyType, publicKey, location, isRecipient) => {
            keyShareView.keyName = name
            keyShareView.keyType = keyType
            keyShareView.publicKey = publicKey
            keyShareView.keyLocation = location
            keyShareView.isRecipient = isRecipient
            keyShareView.copiedRecently = false
            keyTab.currentSubView = "share"
        }
    }

    KeyForm {
        id: keyForm
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 560)
        visible: keyTab.currentSubView === "form"
        onFinished: keyTab.currentSubView = "list"
    }

    KeyShareView {
        id: keyShareView
        anchors.fill: parent
        visible: keyTab.currentSubView === "share"
        onBackRequested: keyTab.currentSubView = "list"
    }
}
