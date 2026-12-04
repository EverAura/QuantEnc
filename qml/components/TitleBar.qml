import QtQuick
import "../theme"
import QuantEnc.Models 1.0

Item {
    id: topBar
    required property Window targetWindow
    property bool showClearAll: false

    signal clearAllClicked()

    height: 56

    // Dedicated Window Drag & Maximize Hit Area (keeps button clicks isolated)
    Item {
        anchors.fill: parent

        DragHandler {
            target: null
            acceptedButtons: Qt.LeftButton
            onActiveChanged: if (active) topBar.targetWindow.startSystemMove()
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onDoubleTapped: topBar.targetWindow.visibility === Window.Maximized
                            ? topBar.targetWindow.showNormal()
                            : topBar.targetWindow.showMaximized()
        }
    }

    readonly property bool isMac: Qt.platform.os === "osx"

    // Clear All Queue Action (Opposite side from window controls)
    GlassButton {
        width: 36
        height: 32
        btnRadius: Theme.radiusSmall
        anchors.left: topBar.isMac ? undefined : parent.left
        anchors.leftMargin: topBar.isMac ? 0 : 20
        anchors.right: topBar.isMac ? parent.right : undefined
        anchors.rightMargin: topBar.isMac ? 20 : 0
        anchors.verticalCenter: parent.verticalCenter
        visible: topBar.showClearAll
        leveled: clearAllMouse.pressed
        hovered: clearAllMouse.containsMouse
        tintColor: clearAllMouse.containsMouse ? Theme.dangerBg : "#A6FFFFFF"
        z: 10
        onClicked: topBar.clearAllClicked()

        MatIcon {
            anchors.centerIn: parent
            text: "delete_sweep"
            font.pixelSize: 18
            color: clearAllMouse.containsMouse ? Theme.dangerHover : Theme.textSecondary
        }

        MouseArea {
            id: clearAllMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    // Frosted Glass Window Controls (Top-left on macOS, Top-right on Windows/Linux)
    Row {
        anchors.left: topBar.isMac ? parent.left : undefined
        anchors.leftMargin: topBar.isMac ? 20 : 0
        anchors.right: topBar.isMac ? undefined : parent.right
        anchors.rightMargin: topBar.isMac ? 0 : 20
        anchors.verticalCenter: parent.verticalCenter
        layoutDirection: topBar.isMac ? Qt.RightToLeft : Qt.LeftToRight
        spacing: 8
        z: 10

        GlassButton {
            width: 34
            height: 30
            btnRadius: Theme.radiusSmall
            focusable: false
            leveled: minMouse.pressed
            hovered: minMouse.containsMouse
            tintColor: minMouse.containsMouse ? "#D9FFFFFF" : "#A6FFFFFF"

            MatIcon {
                anchors.centerIn: parent
                text: "remove"
                font.pixelSize: 17
                color: minMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
            }

            MouseArea {
                id: minMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: topBar.targetWindow.showMinimized()
            }
        }

        GlassButton {
            width: 34
            height: 30
            btnRadius: Theme.radiusSmall
            focusable: false
            leveled: maxMouse.pressed
            hovered: maxMouse.containsMouse
            tintColor: maxMouse.containsMouse ? "#D9FFFFFF" : "#A6FFFFFF"

            MatIcon {
                anchors.centerIn: parent
                text: topBar.targetWindow.visibility === Window.Maximized ? "filter_none" : "crop_square"
                font.pixelSize: 15
                color: maxMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
            }

            MouseArea {
                id: maxMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: topBar.targetWindow.visibility === Window.Maximized
                           ? topBar.targetWindow.showNormal()
                           : topBar.targetWindow.showMaximized()
            }
        }

        GlassButton {
            width: 34
            height: 30
            btnRadius: Theme.radiusSmall
            focusable: false
            leveled: closeMouse.pressed
            hovered: closeMouse.containsMouse
            tintColor: closeMouse.containsMouse ? Theme.dangerBg : "#A6FFFFFF"

            MatIcon {
                anchors.centerIn: parent
                text: "close"
                font.pixelSize: 17
                color: closeMouse.containsMouse ? Theme.dangerHover : Theme.textSecondary
            }

            MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: topBar.targetWindow.close()
            }
        }
    }
}
