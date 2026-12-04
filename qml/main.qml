import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import "theme"
import "components"
import "navigation"
import "views/home"
import "views/keys"
import QuantEnc.Models 1.0

ApplicationWindow {
    id: root
    width: 950
    height: 750
    minimumWidth: 750
    minimumHeight: 750
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.Window | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint
    font.family: Theme.fontFamily

    property string noticeTitle: ""
    property string noticeMessage: ""
    property bool noticeIsError: true

    Shortcut {
        sequences: ["Ctrl+1", "Meta+1"]
        enabled: root.noticeMessage === ""
        onActivated: bottomNav.activeTab = "Home"
    }
    Shortcut {
        sequences: ["Ctrl+2", "Meta+2"]
        enabled: root.noticeMessage === ""
        onActivated: bottomNav.activeTab = "Key"
    }
    Shortcut {
        sequence: "Esc"
        enabled: root.noticeMessage !== ""
        onActivated: root.noticeMessage = ""
    }

    Connections {
        target: KeyListModel
        function onKeyNotice(title, message, isError) {
            root.noticeTitle = title
            root.noticeMessage = message
            root.noticeIsError = isError
        }
    }

    Connections {
        target: FileListModel
        function onFileNotice(title, message, isError) {
            root.noticeTitle = title
            root.noticeMessage = message
            root.noticeIsError = isError
        }
    }

    // Main Spatial Window Container (native rounded corners, zero mask artifacts)
    Rectangle {
        id: windowBg
        anchors.fill: parent
        radius: root.visibility === Window.Maximized ? 0 : Theme.radiusWindow

        // Smooth Cool-Mist Frosted Gradient
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Theme.bgMeshTopLeft }
            GradientStop { position: 0.5; color: Theme.bgMeshMid }
            GradientStop { position: 1.0; color: Theme.bgMeshBottomRight }
        }

        // Inset Soft Ambient Blooms (safely inset from window corners so corners stay razor-sharp)
        Item {
            id: insetBlooms
            anchors.fill: parent
            anchors.margins: 36
            visible: false

            Rectangle {
                width: 340
                height: 340
                radius: 170
                x: 20
                y: 10
                color: Theme.orbAzure
            }

            Rectangle {
                width: 360
                height: 360
                radius: 180
                x: parent.width - 380
                y: parent.height - 370
                color: Theme.orbCyan
            }
        }

        MultiEffect {
            source: insetBlooms
            anchors.fill: insetBlooms
            blurEnabled: true
            blurMax: 64
            blur: 1.0
        }

        // Main App Content
        Item {
            id: windowContent
            anchors.fill: parent

            TitleBar {
                id: topBar
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                targetWindow: root
                showClearAll: bottomNav.activeTab === "Home"
                              && FileListModel.count > 0
                              && !FileListModel.isInspecting
                              && !FileListModel.isProcessing
                onClearAllClicked: FileListModel.clear()
            }

            Item {
                id: workspace
                anchors.top: topBar.bottom
                anchors.bottom: bottomNav.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 28

                HomeView {
                    anchors.fill: parent
                    visible: bottomNav.activeTab === "Home"
                }

                KeyView {
                    anchors.fill: parent
                    visible: bottomNav.activeTab === "Key"
                }
            }

            BottomNav {
                id: bottomNav
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 24
            }
        }

        // Crisp Outer Specular Rim matching window radius
        Rectangle {
            anchors.fill: parent
            radius: windowBg.radius
            color: "transparent"
            border.width: 1.25
            border.color: Theme.specularTopLeft
            visible: root.visibility !== Window.Maximized
        }

        // Backdrop Blur over windowContent when Notice Modal is open
        MultiEffect {
            source: windowContent
            anchors.fill: windowContent
            visible: noticeModalOverlay.visible
            blurEnabled: true
            blurMax: 32
            blur: noticeModalOverlay.opacity * 0.85
        }

        // Centered Frosted Glass Notice / Error Modal Overlay
        Item {
            id: noticeModalOverlay
            anchors.fill: parent
            z: 80
            visible: opacity > 0.01
            opacity: root.noticeMessage !== "" ? 1.0 : 0.0
            focus: root.noticeMessage !== ""

            Behavior on opacity {
                NumberAnimation { duration: 160; easing.type: Easing.OutQuad }
            }

            Keys.onEscapePressed: root.noticeMessage = ""

            Rectangle {
                anchors.fill: parent
                radius: windowBg.radius
                color: Qt.rgba(0.06, 0.09, 0.16, 0.18)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.noticeMessage = ""
                }
            }

            Item {
                id: noticeCardWrapper
                width: Math.min(parent.width - 80, 390)
                height: noticeCardContent.implicitHeight + 44
                anchors.centerIn: parent
                scale: root.noticeMessage !== "" ? 1.0 : 0.95

                Behavior on scale {
                    NumberAnimation { duration: 160; easing.type: Easing.OutQuad }
                }

                MouseArea { anchors.fill: parent }

                Rectangle {
                    id: noticeShadowSource
                    anchors.fill: parent
                    radius: Theme.radiusCard
                    color: Theme.glassModalFill
                    visible: false
                }

                MultiEffect {
                    source: noticeShadowSource
                    anchors.fill: noticeShadowSource
                    paddingRect: Qt.rect(24, 24, 24, 24)
                    shadowEnabled: true
                    shadowColor: Theme.modalShadow
                    shadowBlur: 0.75
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 10
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusCard
                    color: Theme.glassModalFill
                    border.color: root.noticeIsError ? Theme.dangerBorder : Theme.specularTopLeft
                    border.width: 1.25
                }

                Column {
                    id: noticeCardContent
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 22
                    spacing: 16

                    Row {
                        width: parent.width
                        spacing: 12

                        Rectangle {
                            width: 40
                            height: 40
                            radius: 11
                            anchors.verticalCenter: parent.verticalCenter
                            color: root.noticeIsError ? Theme.dangerBg : Theme.x25519BadgeBg
                            border.color: root.noticeIsError ? Theme.dangerBorder : Theme.x25519PillBorder
                            border.width: 1

                            MatIcon {
                                anchors.centerIn: parent
                                text: root.noticeIsError ? "error_outline" : "check_circle"
                                font.pixelSize: 22
                                color: root.noticeIsError ? Theme.dangerHover : Theme.x25519Accent
                            }
                        }

                        Column {
                            width: parent.width - 52
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                width: parent.width
                                text: root.noticeTitle
                                font.pixelSize: 15
                                font.bold: true
                                color: Theme.textPrimary
                                elide: Text.ElideRight
                            }

                            Text {
                                text: root.noticeIsError
                                      ? "Please check the details below"
                                      : "Operation completed"
                                font.pixelSize: 11
                                color: Theme.textMuted
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: root.noticeMessage
                        font.pixelSize: 12
                        lineHeight: 1.38
                        color: Theme.textSecondary
                        wrapMode: Text.Wrap
                    }

                    GlassButton {
                        width: 96
                        height: 38
                        btnRadius: 11
                        anchors.right: parent.right
                        leveled: dismissNoticeMouse.pressed
                        hovered: dismissNoticeMouse.containsMouse
                        onClicked: root.noticeMessage = ""

                        Text {
                            anchors.centerIn: parent
                            text: root.noticeIsError ? "Dismiss" : "OK"
                            font.pixelSize: 12
                            font.bold: true
                            color: Theme.textPrimary
                        }

                        MouseArea {
                            id: dismissNoticeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }
                }
            }
        }

        // Window Resize Handles
        MouseArea {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 5
            cursorShape: Qt.SizeVerCursor
            onPressed: root.startSystemResize(Qt.TopEdge)
        }
        MouseArea {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 6
            cursorShape: Qt.SizeHorCursor
            onPressed: root.startSystemResize(Qt.LeftEdge)
        }
        MouseArea {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 6
            cursorShape: Qt.SizeHorCursor
            onPressed: root.startSystemResize(Qt.RightEdge)
        }
        MouseArea {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 6
            cursorShape: Qt.SizeVerCursor
            onPressed: root.startSystemResize(Qt.BottomEdge)
        }
        MouseArea {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 18
            height: 18
            cursorShape: Qt.SizeFDiagCursor
            onPressed: root.startSystemResize(Qt.RightEdge | Qt.BottomEdge)
        }
        MouseArea {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: 18
            height: 18
            cursorShape: Qt.SizeBDiagCursor
            onPressed: root.startSystemResize(Qt.LeftEdge | Qt.BottomEdge)
        }
    }
}
