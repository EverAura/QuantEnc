import QtQuick
import QtQuick.Effects
import "../theme"
import "../components"

Item {
    id: bottomNav
    property string activeTab: "Home"

    width: 152
    height: 60

    // Ambient Dock Shadow Source with padded bounds to prevent top-corner blur clipping
    Rectangle {
        id: dockShadowSource
        anchors.fill: parent
        radius: 20
        color: Theme.glassDockFill
        visible: false
    }

    MultiEffect {
        source: dockShadowSource
        anchors.fill: dockShadowSource
        paddingRect: Qt.rect(18, 18, 18, 18)
        shadowEnabled: true
        shadowColor: Theme.ambientShadow
        shadowBlur: 0.65
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 6
    }

    // Outer Frosted Glass Dock Shell
    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.glassDockFill
        border.color: Theme.specularTopLeft
        border.width: 1
    }

    // Active Tab Pill Shadow Source (padded to prevent blurry corner ears)
    Rectangle {
        id: activePillShadowSource
        width: 66
        height: 48
        radius: 14
        y: 6
        x: bottomNav.activeTab === "Home" ? 6 : 80
        color: "#F2FFFFFF"
        visible: false

        Behavior on x {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
    }

    MultiEffect {
        source: activePillShadowSource
        anchors.fill: activePillShadowSource
        paddingRect: Qt.rect(12, 12, 12, 12)
        shadowEnabled: true
        shadowColor: Theme.ambientShadow
        shadowBlur: 0.45
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 2
    }

    // Crisp White Active Tab Capsule
    Rectangle {
        id: activePill
        width: 66
        height: 48
        radius: 14
        y: 6
        x: bottomNav.activeTab === "Home" ? 6 : 80
        color: "#F2FFFFFF"
        border.color: Theme.x25519PillBorder
        border.width: 1.25

        Behavior on x {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }

        // Subtle bottom accent bar inside active tab
        Rectangle {
            width: 18
            height: 2.5
            radius: 1.25
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.x25519Accent
        }
    }

    // Tab Icons Row
    // Tab Icons Row
    Row {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 8

        Rectangle {
            width: 66
            height: 48
            radius: 14
            color: "transparent"
            activeFocusOnTab: true
            border.color: activeFocus ? Theme.borderFocus : "transparent"
            border.width: activeFocus ? 1.75 : 0

            Keys.onSpacePressed: bottomNav.activeTab = "Home"
            Keys.onReturnPressed: bottomNav.activeTab = "Home"
            Keys.onRightPressed: bottomNav.activeTab = "Key"

            MatIcon {
                anchors.centerIn: parent
                text: "home"
                font.pixelSize: 23
                color: bottomNav.activeTab === "Home"
                       ? Theme.x25519Accent
                       : (homeMouse.containsMouse ? Theme.textPrimary : Theme.textSubtle)
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            MouseArea {
                id: homeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: bottomNav.activeTab = "Home"
            }
        }

        Rectangle {
            width: 66
            height: 48
            radius: 14
            color: "transparent"
            activeFocusOnTab: true
            border.color: activeFocus ? Theme.borderFocus : "transparent"
            border.width: activeFocus ? 1.75 : 0

            Keys.onSpacePressed: bottomNav.activeTab = "Key"
            Keys.onReturnPressed: bottomNav.activeTab = "Key"
            Keys.onLeftPressed: bottomNav.activeTab = "Home"

            MatIcon {
                anchors.centerIn: parent
                text: "key"
                font.pixelSize: 23
                color: bottomNav.activeTab === "Key"
                       ? Theme.x25519Accent
                       : (keyMouse.containsMouse ? Theme.textPrimary : Theme.textSubtle)
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            MouseArea {
                id: keyMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: bottomNav.activeTab = "Key"
            }
        }
    }
}
