import QtQuick
import QtQuick.Dialogs
import "../../theme"
import "../../components"
import QuantEnc.Models 1.0

Item {
    id: shareView
    signal backRequested()

    property string keyName: ""
    property string keyType: "PQ"
    property string publicKey: ""
    property string keyLocation: ""
    property bool isRecipient: false
    property bool copiedRecently: false
    property url exportedFolderUrl: ""

    onPublicKeyChanged: exportedFolderUrl = ""
    onKeyNameChanged: exportedFolderUrl = ""

    Shortcut {
        sequence: "Esc"
        enabled: shareView.visible
        onActivated: shareView.backRequested()
    }
    Shortcut {
        sequences: [StandardKey.Copy]
        enabled: shareView.visible && shareView.publicKey !== ""
        onActivated: {
            KeyListModel.copyPublicKey(shareView.publicKey)
            shareView.copiedRecently = true
            copiedResetTimer.restart()
        }
    }
    Shortcut {
        sequences: [StandardKey.Save]
        enabled: shareView.visible && !shareView.isRecipient
        onActivated: exportSaveDialog.open()
    }

    Timer {
        id: copiedResetTimer
        interval: 2000
        onTriggered: shareView.copiedRecently = false
    }

    FileDialog {
        id: exportSaveDialog
        title: "Save Public Recipient File"
        fileMode: FileDialog.SaveFile
        nameFilters: ["Age Public Key (*.pub)", "All files (*)"]
        currentFile: KeyListModel.getDefaultExportUrl(shareView.keyLocation, shareView.keyName)
        onAccepted: {
            const ok = KeyListModel.exportPublicKeyFile(
                shareView.publicKey,
                shareView.keyName,
                selectedFile
            )
            if (ok) {
                const s = selectedFile.toString()
                shareView.exportedFolderUrl = s.substring(0, s.lastIndexOf("/") + 1)
            }
        }
    }

    // 1. Compact Glass Back Button
    GlassButton {
        id: backBtn
        anchors.top: parent.top
        anchors.left: parent.left
        width: 38
        height: 38
        btnRadius: 11
        leveled: backShareMouse.pressed
        hovered: backShareMouse.containsMouse
        z: 2

        MatIcon {
            anchors.centerIn: parent
            text: "arrow_back"
            font.pixelSize: 20
            color: Theme.textPrimary
        }

        MouseArea {
            id: backShareMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: shareView.backRequested()
        }
    }

    // 2. Centered Frosted Glass QR Card with High-Contrast Inner Matrix
    Rectangle {
        id: qrCard
        anchors.top: parent.top
        anchors.bottom: infoColumn.top
        anchors.bottomMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(height, parent.width - 104)
        radius: Theme.radiusCard
        color: Theme.glassSurfaceElevated
        border.color: Theme.specularTopLeft
        border.width: 1.25

        // Specular top-edge sheen
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: parent.height * 0.35
            radius: parent.radius - 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.45) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }

        // Pure opaque white inner box guarantees fast camera QR scanning
        Rectangle {
            id: qrWhiteBox
            anchors.fill: parent
            anchors.margins: 11
            radius: 12
            color: "#FFFFFF"
            border.color: Theme.borderDefault
            border.width: 1

            Image {
                anchors.fill: parent
                anchors.margins: 6
                fillMode: Image.PreserveAspectFit
                smooth: false
                source: shareView.publicKey !== ""
                        ? KeyListModel.generateQrDataUri(shareView.publicKey)
                        : ""
            }
        }
    }

    // 3. Key Name, Type Pill & Description
    Column {
        id: infoColumn
        anchors.bottom: actionRow.top
        anchors.bottomMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 4

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Share " + shareView.keyName
                font.pixelSize: 15
                font.bold: true
                color: Theme.textPrimary
            }

            StatusPill {
                anchors.verticalCenter: parent.verticalCenter
                height: 19
                text: shareView.keyType
                variant: shareView.keyType === "PQ" ? "pq" : "warning"
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Anyone with this public key can encrypt files for you"
            font.pixelSize: 11
            color: Theme.textMuted
        }
    }

    // 4. Bottom Glass Action Buttons
    Row {
        id: actionRow
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(qrCard.width, 320)
        height: 44
        spacing: 12

        GlassButton {
            width: shareView.isRecipient ? parent.width : (parent.width - 12) / 2
            height: 44
            btnRadius: 12
            leveled: copyPubMouse.pressed
            hovered: copyPubMouse.containsMouse
            tintColor: shareView.copiedRecently ? Theme.successBg : "transparent"

            Row {
                anchors.centerIn: parent
                spacing: 6

                MatIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: shareView.copiedRecently ? "check" : "content_copy"
                    font.pixelSize: 18
                    color: shareView.copiedRecently ? Theme.successText : Theme.textPrimary
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: shareView.copiedRecently ? "Copied!" : "Copy Key"
                    font.pixelSize: 13
                    font.bold: true
                    color: shareView.copiedRecently ? Theme.successText : Theme.textPrimary
                }
            }

            MouseArea {
                id: copyPubMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    KeyListModel.copyPublicKey(shareView.publicKey)
                    shareView.copiedRecently = true
                    copiedResetTimer.restart()
                }
            }
        }

        GlassButton {
            readonly property bool hasExported: shareView.exportedFolderUrl.toString() !== ""
            visible: !shareView.isRecipient
            width: (parent.width - 12) / 2
            height: 44
            btnRadius: 12
            leveled: exportPubMouse.pressed
            hovered: exportPubMouse.containsMouse
            tintColor: hasExported ? Theme.successBg : Theme.x25519BadgeBg

            Row {
                anchors.centerIn: parent
                spacing: 6

                MatIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.parent.hasExported ? "folder_open" : "ios_share"
                    font.pixelSize: 18
                    color: parent.parent.hasExported ? Theme.successText : Theme.x25519Accent
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.parent.hasExported ? "Open Folder" : "Export .pub"
                    font.pixelSize: 13
                    font.bold: true
                    color: parent.parent.hasExported ? Theme.successText : Theme.x25519Accent
                }
            }

            MouseArea {
                id: exportPubMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (parent.hasExported) {
                        Qt.openUrlExternally(shareView.exportedFolderUrl)
                    } else {
                        exportSaveDialog.open()
                    }
                }
            }
        }
    }
}
