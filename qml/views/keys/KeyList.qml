import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import "../../theme"
import "../../components"
import QuantEnc.Models 1.0

Item {
    id: keyListContainer
    signal addKeyRequested()
    signal shareKeyRequested(string name, string keyType, string publicKey, string location, bool isRecipient)

    property int pendingDeleteIndex: -1
    property string pendingDeleteName: ""
    property bool pendingDeleteAvailable: false
    property string copiedPublicKey: ""

    Timer {
        id: listCopyTimer
        interval: 1800
        onTriggered: keyListContainer.copiedPublicKey = ""
    }

    Shortcut {
        sequences: [StandardKey.New]
        enabled: keyListContainer.visible && !deleteConfirmPopup.opened
        onActivated: keyListContainer.addKeyRequested()
    }

    onVisibleChanged: {
        if (visible) {
            KeyListModel.refreshAvailability()
        }
    }

    Column {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 16

        Item {
            width: parent.width
            height: 38

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    text: KeyListModel.count === 0
                          ? "No Encryption Keys Configured"
                          : "Available Keys (" + KeyListModel.count + ")"
                    font.pixelSize: 16
                    font.bold: true
                    color: Theme.textPrimary
                }

                Text {
                    text: KeyListModel.count === 0
                          ? "Create a new keypair or import an existing key"
                          : "Manage your identities and recipient keys"
                    font.pixelSize: 11
                    color: Theme.textMuted
                }
            }
        }

        // Empty State Frosted Glass Card
        Rectangle {
            width: parent.width
            height: 190
            radius: Theme.radiusCard
            color: Theme.glassSurface
            border.color: Theme.specularTopLeft
            border.width: 1.25
            visible: KeyListModel.count === 0

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 1
                height: parent.height * 0.45
                radius: parent.radius - 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.42) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 10

                Rectangle {
                    width: 52
                    height: 52
                    radius: 15
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: Theme.pqBadgeBg
                    border.color: Theme.pqPillBorder
                    border.width: 1

                    MatIcon {
                        anchors.centerIn: parent
                        text: "key_off"
                        font.pixelSize: 26
                        color: Theme.pqAccent
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No keys saved yet"
                    font.pixelSize: 14
                    font.bold: true
                    color: Theme.textPrimary
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Click + below to import an existing keyfile or generate a new age key"
                    font.pixelSize: 12
                    color: Theme.textMuted
                }
            }
        }

        // Key List View
        ListView {
            id: keyListView
            width: parent.width
            height: 265
            clip: true
            spacing: 10
            activeFocusOnTab: true
            keyNavigationEnabled: true
            highlightFollowsCurrentItem: true
            model: KeyListModel
            visible: KeyListModel.count > 0

            delegate: Rectangle {
                id: keyRowDelegate
                readonly property bool isCurrentFocused: keyListView.activeFocus && ListView.isCurrentItem
                readonly property bool isPQKey: Boolean(model.isPQ) || (model.keyType || "").toUpperCase() === "PQ"
                width: keyListView.width
                height: 66
                radius: 14
                color: Theme.glassSurfaceElevated
                border.color: isCurrentFocused
                              ? Theme.borderFocus
                              : (!model.isAvailable
                                 ? Theme.dangerBorder
                                 : (isPQKey ? Theme.specularTopLeft : Theme.warningBorder))
                border.width: isCurrentFocused ? 1.75 : 1.15
                opacity: model.isAvailable ? 1.0 : 0.88

                Keys.onPressed: function(event) {
                    if (isPQKey && (event.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) && event.key === Qt.Key_C) {
                        KeyListModel.copyPublicKey(model.publicKey)
                        keyListContainer.copiedPublicKey = model.publicKey
                        listCopyTimer.restart()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) {
                        keyListContainer.pendingDeleteIndex = index
                        keyListContainer.pendingDeleteName = model.name
                        keyListContainer.pendingDeleteAvailable = model.isAvailable
                        deleteConfirmPopup.open()
                        event.accepted = true
                    }
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 1
                    height: parent.height * 0.48
                    radius: parent.radius - 1
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.36) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    }
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    spacing: 12

                    Rectangle {
                        width: 40
                        height: 40
                        radius: 11
                        anchors.verticalCenter: parent.verticalCenter
                        color: !model.isAvailable
                               ? Theme.dangerBg
                               : (isPQKey ? Theme.pqBadgeBg : Theme.warningBg)
                        border.color: !model.isAvailable
                                      ? Theme.dangerBorder
                                      : (isPQKey ? Theme.pqPillBorder : Theme.warningBorder)
                        border.width: 1

                        MatIcon {
                            anchors.centerIn: parent
                            text: !model.isAvailable
                                  ? "warning"
                                  : (isPQKey ? "enhanced_encryption" : "history")
                            font.pixelSize: 20
                            color: !model.isAvailable
                                   ? Theme.dangerHover
                                   : (isPQKey ? Theme.pqAccent : Theme.warningText)
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - (isPQKey ? 184 : 100)
                        spacing: 4

                        Row {
                            spacing: 6

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: model.name
                                font.pixelSize: 13
                                font.bold: true
                                color: Theme.textPrimary
                            }

                            StatusPill {
                                anchors.verticalCenter: parent.verticalCenter
                                text: model.keyType
                                variant: isPQKey ? "pq" : "warning"
                            }

                            StatusPill {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: isPQKey && model.isRecipient
                                text: "Public Only"
                                variant: "neutral"
                            }

                            StatusPill {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !isPQKey
                                text: "Deprecated • Decrypt Only"
                                variant: "warning"
                            }

                            StatusPill {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !model.isAvailable
                                text: "Missing"
                                variant: "danger"
                            }
                        }

                        Text {
                            width: parent.width
                            text: model.location
                            font.pixelSize: 11
                            color: model.isAvailable ? Theme.textSubtle : Theme.dangerHover
                            elide: Text.ElideMiddle
                        }
                    }

                    // 1-Click Inline Copy Public Key Button (PQ keys only)
                    GlassButton {
                        readonly property bool isCopied: keyListContainer.copiedPublicKey === model.publicKey
                        visible: isPQKey
                        width: 32
                        height: 32
                        btnRadius: 9
                        anchors.verticalCenter: parent.verticalCenter
                        leveled: copyInlineMouse.pressed
                        hovered: copyInlineMouse.containsMouse
                        tintColor: isCopied ? Theme.successBg : "transparent"
                        onClicked: {
                            KeyListModel.copyPublicKey(model.publicKey)
                            keyListContainer.copiedPublicKey = model.publicKey
                            listCopyTimer.restart()
                        }

                        MatIcon {
                            anchors.centerIn: parent
                            text: parent.isCopied ? "check" : "content_copy"
                            font.pixelSize: 15
                            color: parent.isCopied ? Theme.successText : Theme.textSecondary
                        }

                        MouseArea {
                            id: copyInlineMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }

                    // QR / Export Share Button (PQ keys only)
                    GlassButton {
                        visible: isPQKey
                        width: 32
                        height: 32
                        btnRadius: 9
                        anchors.verticalCenter: parent.verticalCenter
                        leveled: shareInlineMouse.pressed
                        hovered: shareInlineMouse.containsMouse
                        onClicked: keyListContainer.shareKeyRequested(
                            model.name,
                            model.keyType,
                            model.publicKey,
                            model.location,
                            model.isRecipient
                        )

                        MatIcon {
                            anchors.centerIn: parent
                            text: "qr_code_2"
                            font.pixelSize: 17
                            color: shareInlineMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
                        }

                        MouseArea {
                            id: shareInlineMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }

                    // Remove / Delete Button
                    GlassButton {
                        width: 32
                        height: 32
                        btnRadius: 9
                        anchors.verticalCenter: parent.verticalCenter
                        leveled: delInlineMouse.pressed
                        hovered: delInlineMouse.containsMouse
                        tintColor: delInlineMouse.containsMouse ? Theme.dangerBg : "transparent"
                        onClicked: {
                            keyListContainer.pendingDeleteIndex = index
                            keyListContainer.pendingDeleteName = model.name
                            keyListContainer.pendingDeleteAvailable = model.isAvailable
                            deleteConfirmPopup.open()
                        }

                        MatIcon {
                            anchors.centerIn: parent
                            text: "close"
                            font.pixelSize: 16
                            color: delInlineMouse.containsMouse ? Theme.dangerHover : Theme.textMuted
                        }

                        MouseArea {
                            id: delInlineMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }
                }
            }
        }
    }

    // Floating Add Key Glass Action Button
    GlassButton {
        width: 54
        height: 54
        btnRadius: 27
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        leveled: addKeyPlusMouse.pressed
        hovered: addKeyPlusMouse.containsMouse
        tintColor: Theme.x25519BadgeBg
        z: 5
        onClicked: keyListContainer.addKeyRequested()

        MatIcon {
            anchors.centerIn: parent
            text: "add"
            font.pixelSize: 26
            color: Theme.x25519Accent
        }

        MouseArea {
            id: addKeyPlusMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    // Frosted Spatial Glass Delete Confirmation Modal Popup
    Popup {
        id: deleteConfirmPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(parent ? parent.width - 32 : 430, 430)
        height: modalContent.implicitHeight + 44
        padding: 0
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        onOpened: removeEntryBtn.forceActiveFocus()

        Shortcut {
            sequence: "Esc"
            enabled: deleteConfirmPopup.opened
            onActivated: deleteConfirmPopup.close()
        }

        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 150; easing.type: Easing.OutQuad }
                NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 150; easing.type: Easing.OutQuad }
            }
        }

        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 120; easing.type: Easing.InQuad }
                NumberAnimation { property: "scale"; from: 1.0; to: 0.96; duration: 120; easing.type: Easing.InQuad }
            }
        }

        // Full-Window Dim + Blur Backdrop
        Overlay.modal: Rectangle {
            color: Qt.rgba(0.06, 0.09, 0.16, 0.35)

            MultiEffect {
                anchors.fill: parent
                source: keyListContainer.Window.contentItem
                blurEnabled: true
                blur: 0.35
                blurMax: 32
                visible: source !== null
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0.06, 0.09, 0.16, 0.28)
            }
        }

        background: Item {
            Rectangle {
                id: modalShadowSource
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassModalFill
                visible: false
            }

            MultiEffect {
                source: modalShadowSource
                anchors.fill: modalShadowSource
                shadowEnabled: true
                shadowColor: Theme.modalShadow
                shadowBlur: 0.85
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 12
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassModalFill
                border.color: Theme.specularTopLeft
                border.width: 1.25

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 1
                    height: parent.height * 0.45
                    radius: parent.radius - 1
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.45) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    }
                }
            }
        }

        contentItem: Item {
            Column {
                id: modalContent
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 22
                spacing: 16

                // Header with Top-Right Close (X) Button
                Row {
                    width: parent.width
                    spacing: 12

                    Rectangle {
                        width: 40
                        height: 40
                        radius: 11
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.dangerBg
                        border.color: Theme.dangerBorder
                        border.width: 1

                        MatIcon {
                            anchors.centerIn: parent
                            text: "delete_forever"
                            font.pixelSize: 22
                            color: Theme.dangerHover
                        }
                    }

                    Column {
                        width: parent.width - 96
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            text: "Remove \"" + keyListContainer.pendingDeleteName + "\""
                            font.pixelSize: 14
                            font.bold: true
                            color: Theme.textPrimary
                            elide: Text.ElideMiddle
                        }
                    }

                    GlassButton {
                        width: 32
                        height: 32
                        btnRadius: 9
                        anchors.verticalCenter: parent.verticalCenter
                        leveled: cancelModalMouse.pressed
                        hovered: cancelModalMouse.containsMouse
                        tintColor: cancelModalMouse.containsMouse ? Theme.dangerBg : "transparent"
                        onClicked: deleteConfirmPopup.close()

                        MatIcon {
                            anchors.centerIn: parent
                            text: "close"
                            font.pixelSize: 16
                            color: cancelModalMouse.containsMouse ? Theme.dangerHover : Theme.textSubtle
                        }

                        MouseArea {
                            id: cancelModalMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }
                }

                // Shortened Description
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.35
                    font.pixelSize: 12
                    color: Theme.textSecondary
                    text: keyListContainer.pendingDeleteAvailable
                          ? "Remove from QuantEnc's list only, or permanently delete the keyfile from your drive."
                          : "Keyfile no longer exists on disk. Remove this entry?"
                }

                // Full-Width Equal-Split Action Buttons
                Row {
                    width: parent.width
                    spacing: 10

                    GlassButton {
                        id: removeEntryBtn
                        width: keyListContainer.pendingDeleteAvailable
                               ? (parent.width - 10) / 2
                               : parent.width
                        height: 40
                        btnRadius: 11
                        leveled: removeEntryMouse.pressed
                        hovered: removeEntryMouse.containsMouse
                        onClicked: {
                            KeyListModel.removeKey(keyListContainer.pendingDeleteIndex, false)
                            deleteConfirmPopup.close()
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "Remove Entry"
                            font.pixelSize: 12
                            font.bold: true
                            color: Theme.textPrimary
                        }

                        MouseArea {
                            id: removeEntryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }

                    GlassButton {
                        id: deleteFileBtn
                        visible: keyListContainer.pendingDeleteAvailable
                        width: (parent.width - 10) / 2
                        height: 40
                        btnRadius: 11
                        leveled: deleteFileMouse.pressed
                        hovered: deleteFileMouse.containsMouse
                        tintColor: Theme.dangerBg
                        onClicked: {
                            KeyListModel.removeKey(keyListContainer.pendingDeleteIndex, true)
                            deleteConfirmPopup.close()
                        }

                        Row {
                            anchors.centerIn: parent
                            spacing: 5

                            MatIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "delete"
                                font.pixelSize: 15
                                color: Theme.dangerHover
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Delete File"
                                font.pixelSize: 12
                                font.bold: true
                                color: Theme.dangerHover
                            }
                        }

                        MouseArea {
                            id: deleteFileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }
                }
            }
        }
    }
}
