import QtQuick
import QtQuick.Dialogs
import "../../theme"
import "../../components"
import QuantEnc.Models 1.0

Column {
    id: addKeyFormContainer
    signal finished()

    property string addMode: "create"
    property string keyNameInput: ""
    property string importKeyPath: ""
    property string customSaveFolder: ""

    readonly property bool isFormValid: keyNameInput.trim() !== "" &&
                                        (addMode === "create" || importKeyPath !== "")

    function resetForm() {
        keyNameInput = "";
        importKeyPath = "";
        customSaveFolder = "";
        addMode = "create";
    }

    function submitForm() {
        if (!isFormValid) return;
        var cleanName = keyNameInput.trim();
        if (addMode === "create") {
            KeyListModel.createKey(cleanName, customSaveFolder);
        } else {
            KeyListModel.importKey(cleanName, importKeyPath);
        }
    }

    Shortcut {
        sequence: "Esc"
        enabled: addKeyFormContainer.visible
        onActivated: addKeyFormContainer.finished()
    }

    Shortcut {
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        enabled: addKeyFormContainer.visible && addKeyFormContainer.isFormValid
        onActivated: addKeyFormContainer.submitForm()
    }

    Connections {
        target: KeyListModel
        function onRowsInserted() {
            addKeyFormContainer.resetForm();
            addKeyFormContainer.finished();
        }
        function onKeyUpgraded() {
            addKeyFormContainer.resetForm();
            addKeyFormContainer.finished();
        }
    }

    spacing: 14

    FileDialog {
        id: importKeyPicker
        title: "Select existing keyfile"
        fileMode: FileDialog.OpenFile
        onAccepted: {
            addKeyFormContainer.importKeyPath = FileListModel.urlToLocalPath(selectedFile.toString());
            if (addKeyFormContainer.keyNameInput.trim() === "") {
                var base = addKeyFormContainer.importKeyPath.split(/[\\\/]/).pop();
                var dotIdx = base.lastIndexOf(".");
                addKeyFormContainer.keyNameInput = dotIdx > 0 ? base.substring(0, dotIdx) : base;
            }
        }
    }

    FolderDialog {
        id: saveKeyFolderPicker
        title: "Select folder to save new key"
        onAccepted: {
            addKeyFormContainer.customSaveFolder = FileListModel.urlToLocalPath(selectedFolder.toString());
        }
    }

    // --- Header Bar ---
    Item {
        width: parent.width
        height: 40

        GlassButton {
            id: backToKeysBtn
            width: 38
            height: 38
            btnRadius: Theme.radiusInput
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            leveled: backKeysMouse.pressed
            hovered: backKeysMouse.containsMouse

            MatIcon {
                anchors.centerIn: parent
                text: "arrow_back"
                font.pixelSize: 20
                color: Theme.textSecondary
            }

            MouseArea {
                id: backKeysMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: addKeyFormContainer.finished()
            }
        }

        Text {
            anchors.left: backToKeysBtn.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: addKeyFormContainer.addMode === "create" ? "Create Post-Quantum Key" : "Import Existing Keyfile"
            font.pixelSize: 16
            font.bold: true
            color: Theme.textPrimary
        }

        // Frosted Segmented Mode Switch
        Rectangle {
            id: modeSwitchBox
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 192
            height: 36
            radius: 10
            activeFocusOnTab: true
            color: Theme.glassSurfaceSubtle
            border.color: activeFocus ? Theme.borderFocus : Theme.borderDefault
            border.width: activeFocus ? 1.75 : 1

            Keys.onLeftPressed: addKeyFormContainer.addMode = "create"
            Keys.onRightPressed: addKeyFormContainer.addMode = "import"
            Keys.onSpacePressed: addKeyFormContainer.addMode = (addKeyFormContainer.addMode === "create" ? "import" : "create")

            Rectangle {
                width: (parent.width - 6) / 2
                height: parent.height - 6
                radius: 8
                y: 3
                x: addKeyFormContainer.addMode === "create" ? 3 : (parent.width / 2)
                color: Theme.glassSurfaceElevated
                border.color: Theme.specularTopLeft
                border.width: 1

                Behavior on x {
                    NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                }
            }

            Row {
                anchors.fill: parent

                Item {
                    width: parent.width / 2
                    height: parent.height

                    Text {
                        anchors.centerIn: parent
                        text: "Create New"
                        font.pixelSize: 12
                        font.bold: addKeyFormContainer.addMode === "create"
                        color: addKeyFormContainer.addMode === "create" ? Theme.textPrimary : Theme.textSubtle
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: addKeyFormContainer.addMode = "create"
                    }
                }

                Item {
                    width: parent.width / 2
                    height: parent.height

                    Text {
                        anchors.centerIn: parent
                        text: "From File"
                        font.pixelSize: 12
                        font.bold: addKeyFormContainer.addMode === "import"
                        color: addKeyFormContainer.addMode === "import" ? Theme.textPrimary : Theme.textSubtle
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: addKeyFormContainer.addMode = "import"
                    }
                }
            }
        }
    }

    // --- Main Frosted Form Card ---
    Rectangle {
        width: parent.width
        height: formInnerCol.implicitHeight + 32
        radius: Theme.radiusCard
        color: Theme.glassSurface
        border.color: Theme.specularTopLeft
        border.width: 1.2

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: 36
            radius: parent.radius - 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.35) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }

        Column {
            id: formInnerCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 16
            spacing: 14

            // Key Name Input
            Column {
                width: parent.width
                spacing: 6

                Text {
                    text: "Key Name"
                    font.pixelSize: 12
                    font.bold: true
                    color: Theme.textBody
                }

                GlassInput {
                    width: parent.width
                    placeholderText: "e.g., Personal Backup Key"
                    text: addKeyFormContainer.keyNameInput
                    onTextChanged: addKeyFormContainer.keyNameInput = text
                }
            }

            // Create New Mode Fields
            Column {
                width: parent.width
                spacing: 14
                visible: addKeyFormContainer.addMode === "create"

                 Rectangle {
                    width: parent.width
                    height: 62
                    radius: Theme.radiusInput
                    color: Theme.glassSurfaceElevated
                    border.color: Theme.pqPillBorder
                    border.width: 1.25

                    Row {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        Rectangle {
                            width: 36
                            height: 36
                            radius: 10
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.pqBadgeBg
                            border.color: Theme.pqPillBorder
                            border.width: 1

                            MatIcon {
                                anchors.centerIn: parent
                                text: "enhanced_encryption"
                                font.pixelSize: 19
                                color: Theme.pqAccent
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 46
                            spacing: 2

                            Row {
                                spacing: 7
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Post-Quantum Hybrid Keypair"
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: Theme.pqAccent
                                }

                                StatusPill {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "ML-KEM-768 + X25519"
                                    variant: "pq"
                                }
                            }

                            Text {
                                width: parent.width
                                text: "Generates an age1pq1... identity resistant to quantum decryption."
                                font.pixelSize: 10
                                color: Theme.textMuted
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: 6

                    Text {
                        text: "Save Location (Optional)"
                        font.pixelSize: 12
                        font.bold: true
                        color: Theme.textBody
                    }

                    Row {
                        width: parent.width
                        spacing: 10

                        GlassInput {
                            width: parent.width - 106
                            readOnly: true
                            text: addKeyFormContainer.customSaveFolder
                            placeholderText: "Default: ~/.config/age"
                        }

                        GlassButton {
                            width: 96
                            height: 42
                            btnRadius: Theme.radiusInput
                            leveled: browseSaveFolderMouse.pressed
                            hovered: browseSaveFolderMouse.containsMouse

                            Row {
                                anchors.centerIn: parent
                                spacing: 6

                                MatIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "folder_open"
                                    font.pixelSize: 18
                                    color: Theme.textBody
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Browse"
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: Theme.textBody
                                }
                            }

                            MouseArea {
                                id: browseSaveFolderMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: saveKeyFolderPicker.open()
                            }
                        }
                    }
                }
            }

            // Import From File Mode Fields
            Column {
                width: parent.width
                spacing: 14
                visible: addKeyFormContainer.addMode === "import"

                Column {
                    width: parent.width
                    spacing: 6

                    Text {
                        text: "Keyfile Location"
                        font.pixelSize: 12
                        font.bold: true
                        color: Theme.textBody
                    }

                    Row {
                        width: parent.width
                        spacing: 10

                        GlassInput {
                            width: parent.width - 106
                            readOnly: true
                            text: addKeyFormContainer.importKeyPath
                            placeholderText: "Select a keyfile to import..."
                        }

                        GlassButton {
                            width: 96
                            height: 42
                            btnRadius: Theme.radiusInput
                            leveled: browseKeyFileMouse.pressed
                            hovered: browseKeyFileMouse.containsMouse

                            Row {
                                anchors.centerIn: parent
                                spacing: 6

                                MatIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "upload_file"
                                    font.pixelSize: 18
                                    color: Theme.textBody
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Browse"
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: Theme.textBody
                                }
                            }

                            MouseArea {
                                id: browseKeyFileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: importKeyPicker.open()
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 50
                    radius: Theme.radiusInput
                    color: Theme.glassSurfaceSubtle
                    border.color: Theme.borderSubtle
                    border.width: 1

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        MatIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "info"
                            font.pixelSize: 18
                            color: Theme.pqAccent
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 28
                            wrapMode: Text.WordWrap
                            text: "Accepts PQ private/public keys (age1pq1...) and legacy private keys (X25519, SSH) for decryption only."
                            font.pixelSize: 11
                            color: Theme.textMuted
                        }
                    }
                }
            }
        }
    }

    // --- Submit CTA Button ---
    GlassButton {
        id: submitKeyBtn
        width: parent.width
        height: 48
        btnRadius: Theme.radiusButton
        leveled: submitKeyMouse.pressed
        hovered: submitKeyMouse.containsMouse
        tintColor: isFormValid ? Qt.rgba(0.43, 0.16, 0.85, 0.14) : "transparent"

        readonly property bool isFormValid: addKeyFormContainer.keyNameInput.trim() !== "" &&
                                            (addKeyFormContainer.addMode === "create" || addKeyFormContainer.importKeyPath !== "")
        opacity: isFormValid ? 1.0 : 0.5

        Row {
            anchors.centerIn: parent
            spacing: 8

            MatIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: addKeyFormContainer.addMode === "create" ? "add_moderator" : "key"
                font.pixelSize: 20
                color: submitKeyBtn.isFormValid ? Theme.pqAccent : Theme.textPrimary
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: addKeyFormContainer.addMode === "create" ? "Generate & Save PQ Key" : "Add Key to List"
                font.pixelSize: 14
                font.bold: true
                color: Theme.textPrimary
            }
        }

        MouseArea {
            id: submitKeyMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: submitKeyBtn.isFormValid ? Qt.PointingHandCursor : Qt.ForbiddenCursor
            enabled: submitKeyBtn.isFormValid
            onClicked: addKeyFormContainer.submitForm()
        }
    }
}
