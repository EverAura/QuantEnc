import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../../components"
import QuantEnc.Models 1.0

Item {
    id: queueContainer
    property bool isDragging: false
    implicitHeight: FileListModel.count === 0 ? emptyBox.height : fileListView.height

    Rectangle {
        id: emptyBox
        width: parent.width
        height: 170
        radius: Theme.radiusCard
        color: queueContainer.isDragging ? Theme.glassSurfaceElevated : Theme.glassSurfaceSubtle
        border.color: queueContainer.isDragging ? Theme.x25519Accent : Theme.specularTopLeft
        border.width: 1.25
        visible: FileListModel.count === 0

        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 150 } }

        Column {
            anchors.centerIn: parent
            spacing: 8

            MatIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "upload_file"
                font.pixelSize: 34
                color: queueContainer.isDragging ? Theme.x25519Accent : Theme.textSubtle
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: queueContainer.isDragging ? "Release to inspect files" : "Drag & drop files anywhere here"
                font.pixelSize: 13
                font.bold: queueContainer.isDragging
                color: queueContainer.isDragging ? Theme.textPrimary : Theme.textMuted
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Files only • Folders are not accepted"
                font.pixelSize: 11
                color: Theme.textPlaceholder
            }
        }
    }

    Flickable {
        id: fileListView
        width: parent.width
        height: FileListModel.count > 0 ? Math.min(sectionsCol.implicitHeight, 240) : 0
        contentHeight: sectionsCol.implicitHeight
        clip: true
        visible: FileListModel.count > 0

        Column {
            id: sectionsCol
            width: parent.width
            spacing: 10

            // --- TOP SECTION: ENCRYPTED FILES ---
            Column {
                width: parent.width
                spacing: 6
                visible: FileListModel.encryptedSectionCount > 0

                Text {
                    text: "ENCRYPTED FILES (" + FileListModel.encryptedSectionCount + ")"
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.pqAccent
                }

                Repeater {
                    model: FileListModel

                    delegate: Rectangle {
                        visible: model.section === "encrypted"
                        width: sectionsCol.width
                        height: visible ? 44 : 0
                        radius: Theme.radiusInput
                        color: Theme.glassSurface
                        border.color: Theme.pqPillBorder
                        border.width: 1

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 1
                            height: parent.height * 0.45
                            radius: parent.radius - 1
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.35) }
                                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 10
                            spacing: 10

                            MatIcon {
                                Layout.alignment: Qt.AlignVCenter
                                text: model.category === "encrypted_password" ? "password" : "vpn_key"
                                font.pixelSize: 19
                                color: model.encryptionKind === "legacy" ? Theme.warningText : Theme.pqAccent
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: model.name
                                elide: Text.ElideMiddle
                                font.pixelSize: 13
                                color: Theme.textSecondary
                            }

                            StatusPill {
                                Layout.alignment: Qt.AlignVCenter
                                text: {
                                    if (model.status === "inspecting") return "Scanning"
                                    if (model.encryptionKind === "passphrase") return "PQ Pass"
                                    if (model.encryptionKind === "pq") return "PQ Key"
                                    if (model.encryptionKind === "legacy") return "Legacy Key"
                                    return "Encrypted"
                                }
                                variant: {
                                    if (model.status === "inspecting") return "neutral"
                                    if (model.encryptionKind === "legacy") return "warning"
                                    return "pq"
                                }
                            }

                            GlassButton {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                Layout.alignment: Qt.AlignVCenter
                                btnRadius: 8
                                leveled: removeEncQueueMouse.pressed
                                hovered: removeEncQueueMouse.containsMouse
                                tintColor: removeEncQueueMouse.containsMouse ? Theme.dangerBg : "transparent"

                                MatIcon {
                                    anchors.centerIn: parent
                                    text: "close"
                                    font.pixelSize: 16
                                    color: removeEncQueueMouse.containsMouse ? Theme.dangerHover : Theme.textPlaceholder
                                }

                                MouseArea {
                                    id: removeEncQueueMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: FileListModel.removeByPath(model.fullPath)
                                }
                            }
                        }
                    }
                }
            }

            // --- BOTTOM SECTION: PLAIN / UNENCRYPTED FILES ---
            Column {
                width: parent.width
                spacing: 6
                visible: FileListModel.unencryptedSectionCount > 0

                Text {
                    text: "PLAIN FILES (" + FileListModel.unencryptedSectionCount + ")"
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.textSubtle
                }

                Repeater {
                    model: FileListModel

                    delegate: Rectangle {
                        visible: model.section === "unencrypted"
                        width: sectionsCol.width
                        height: visible ? 44 : 0
                        radius: Theme.radiusInput
                        color: Theme.glassSurface
                        border.color: Theme.specularTopLeft
                        border.width: 1

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 1
                            height: parent.height * 0.45
                            radius: parent.radius - 1
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.35) }
                                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 10
                            spacing: 10

                            MatIcon {
                                Layout.alignment: Qt.AlignVCenter
                                text: "description"
                                font.pixelSize: 19
                                color: Theme.textSubtle
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: model.name
                                elide: Text.ElideMiddle
                                font.pixelSize: 13
                                color: Theme.textSecondary
                            }

                            StatusPill {
                                Layout.alignment: Qt.AlignVCenter
                                text: model.status === "inspecting" ? "Scanning" : "Plain"
                                variant: model.status === "inspecting" ? "neutral" : "warning"
                            }

                            GlassButton {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                Layout.alignment: Qt.AlignVCenter
                                btnRadius: 8
                                leveled: removePlainQueueMouse.pressed
                                hovered: removePlainQueueMouse.containsMouse
                                tintColor: removePlainQueueMouse.containsMouse ? Theme.dangerBg : "transparent"
                                MatIcon {
                                    anchors.centerIn: parent
                                    text: "close"
                                    font.pixelSize: 16
                                    color: removePlainQueueMouse.containsMouse ? Theme.dangerHover : Theme.textPlaceholder
                                }
                                MouseArea {
                                    id: removePlainQueueMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: FileListModel.removeByPath(model.fullPath)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
