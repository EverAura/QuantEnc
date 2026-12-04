import QtQuick
import QtQuick.Dialogs
import QtQuick.Effects
import "../../theme"
import "../../components"
import QuantEnc.Models 1.0

Item {
    id: homeTab
    property string currentStage: FileListModel.count > 0 ? "process" : "select"
    property bool isHandlingDrop: false

    function handleIncomingFiles(urls) {
        if (!urls || urls.length === 0) return
        homeTab.isHandlingDrop = true
        FileListModel.addUrls(urls)
        if (FileListModel.count > 0) {
            processView.resetState()
            homeTab.currentStage = "process"
            FileListModel.inspectAll()
        }
        homeTab.isHandlingDrop = false
    }

    Connections {
        target: FileListModel
        function onCountChanged() {
            if (FileListModel.count === 0) {
                homeTab.currentStage = "select"
                processView.resetState()
            }
        }
    }

    Shortcut {
        sequences: [StandardKey.Open]
        enabled: selectStage.enabled && selectStage.visible
        onActivated: filePicker.open()
    }

    FileDialog {
        id: filePicker
        title: "Select files to encrypt or decrypt"
        fileMode: FileDialog.OpenFiles
        onAccepted: homeTab.handleIncomingFiles(selectedFiles)
    }

    // --- Stage 1: Spatial Frosted Glass Dropzone Portal ---
    Item {
        id: selectStage
        anchors.fill: parent
        enabled: homeTab.currentStage === "select"
        visible: opacity > 0.01
        opacity: homeTab.currentStage === "select" ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        // Subtle background watermark icon
        MatIcon {
            anchors.centerIn: parent
            text: "shield"
            font.pixelSize: 400
            color: dropArea.containsDrag ? Theme.x25519Accent : Theme.borderDefault
            opacity: dropArea.containsDrag ? 0.16 : 0.12
            scale: dropArea.containsDrag ? 1.04 : 1.0

            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }

        // Top-Right Forward Pill to return to queued files
        GlassButton {
            visible: FileListModel.count > 0
            anchors.top: parent.top
            anchors.right: parent.right
            height: 36
            width: forwardToListRow.implicitWidth + 22
            btnRadius: Theme.radiusInput
            leveled: forwardToListMouse.pressed
            hovered: forwardToListMouse.containsMouse
            z: 5
            onClicked: homeTab.currentStage = "process"

            Row {
                id: forwardToListRow
                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Files (" + FileListModel.count + ")"
                    font.pixelSize: 12
                    font.bold: true
                    color: Theme.textPrimary
                }

                MatIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "arrow_forward"
                    font.pixelSize: 17
                    color: Theme.x25519Accent
                }
            }

            MouseArea {
                id: forwardToListMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: homeTab.currentStage = "process"
            }
        }

        // Centered Frosted Glass Drop Card
        Item {
            id: dropCardWrapper
            anchors.centerIn: parent
            width: Math.min(parent.width - 40, 520)
            height: 290
            scale: dropArea.containsDrag ? 1.015 : 1.0

            Behavior on scale {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }

            // Ambient Drop Shadow Source
            Rectangle {
                id: dropShadowSource
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassSurface
                visible: false
            }

            MultiEffect {
                source: dropShadowSource
                anchors.fill: dropShadowSource
                shadowEnabled: true
                shadowColor: dropArea.containsDrag ? "#2E2563EB" : Theme.ambientShadow
                shadowBlur: 0.8
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 10
            }

            // Frosted Glass Surface + Specular Rim
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusCard
                color: dropArea.containsDrag ? Theme.glassSurfaceElevated : Theme.glassSurface
                border.color: dropArea.containsDrag ? Theme.x25519Accent : Theme.specularTopLeft
                border.width: dropArea.containsDrag ? 1.5 : 1.25

                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on border.color { ColorAnimation { duration: 150 } }

                // Top-edge specular sheen
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 1
                    height: parent.height * 0.42
                    radius: parent.radius - 1
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.48) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    }
                }

                // Inner dashed glass drop well
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 14
                    radius: Theme.radiusInput + 2
                    color: dropArea.containsDrag ? Theme.x25519BadgeBg : Theme.glassSurfaceSubtle
                    border.color: dropArea.containsDrag ? Theme.x25519PillBorder : Theme.borderDefault
                    border.width: 1

                    Column {
                        anchors.centerIn: parent
                        spacing: 12

                        // Glowing Icon Pill
                        Rectangle {
                            width: 56
                            height: 56
                            radius: 16
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: dropArea.containsDrag ? Theme.x25519BadgeBg : Theme.glassSurfaceElevated
                            border.color: dropArea.containsDrag ? Theme.x25519PillBorder : Theme.specularTopLeft
                            border.width: 1

                            MatIcon {
                                anchors.centerIn: parent
                                text: dropArea.containsDrag ? "file_download" : "upload_file"
                                font.pixelSize: 28
                                color: dropArea.containsDrag ? Theme.x25519Accent : Theme.textPrimary
                            }
                        }

                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 4

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: dropArea.containsDrag
                                      ? "Release to Inspect & Process"
                                      : "Drop files here to encrypt or decrypt"
                                font.pixelSize: 15
                                font.bold: true
                                color: Theme.textPrimary
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Auto-detects unencrypted, password-protected, key-encrypted files"
                                font.pixelSize: 11
                                color: Theme.textMuted
                            }
                        }

                        Item { width: 1; height: 2 }

                                                GlassButton {
                            width: 156
                            height: 40
                            btnRadius: 11
                            anchors.horizontalCenter: parent.horizontalCenter
                            hovered: browseFilesMouse.containsMouse
                            leveled: browseFilesMouse.pressed
                            onClicked: filePicker.open()

                            Row {
                                anchors.centerIn: parent
                                spacing: 7

                                MatIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "note_add"
                                    font.pixelSize: 18
                                    color: Theme.x25519Accent
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Select Files"
                                    font.pixelSize: 13
                                    font.bold: true
                                    color: Theme.textPrimary
                                }
                            }

                            MouseArea {
                                id: browseFilesMouse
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

        DropArea {
            id: dropArea
            anchors.fill: parent
            enabled: selectStage.enabled
            onDropped: (drop) => {
                if (drop.hasUrls) {
                    homeTab.handleIncomingFiles(drop.urls)
                }
            }
        }
    }

    // --- Stage 2: Instant Classified Inspection & Encrypt / Decrypt Workspace ---
    FileProcessView {
        id: processView
        anchors.fill: parent
        enabled: homeTab.currentStage === "process"
        visible: opacity > 0.01
        opacity: homeTab.currentStage === "process" ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        onBackRequested: {
            if (!FileListModel.isInspecting && !FileListModel.isProcessing) {
                homeTab.currentStage = "select"
            }
        }
    }
}
