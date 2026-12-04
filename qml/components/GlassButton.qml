import QtQuick
import QtQuick.Effects
import "../theme"

Item {
    id: btn
    property int btnRadius: 12
    property bool leveled: false
    property bool hovered: false
    property color tintColor: "transparent"
    property bool focusable: true

    signal clicked()

    activeFocusOnTab: btn.visible && btn.enabled && btn.focusable

    Keys.onSpacePressed: function(event) {
        btn.clicked()
        event.accepted = true
    }
    Keys.onReturnPressed: function(event) {
        btn.clicked()
        event.accepted = true
    }
    Keys.onEnterPressed: function(event) {
        btn.clicked()
        event.accepted = true
    }

    scale: btn.leveled ? 0.97 : 1.0
    Behavior on scale {
        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
    }

    // Ambient Drop Shadow Source (with padded bounds so shadows never clip at corners)
    Rectangle {
        id: shadowSource
        anchors.fill: parent
        radius: btn.btnRadius
        color: Theme.glassSurface
        visible: false
    }

    MultiEffect {
        source: shadowSource
        anchors.fill: shadowSource
        paddingRect: Qt.rect(14, 14, 14, 14)
        shadowEnabled: !btn.leveled
        shadowColor: Theme.ambientShadow
        shadowHorizontalOffset: 0
        shadowVerticalOffset: btn.hovered ? 5 : 3
        shadowBlur: btn.hovered ? 0.55 : 0.45
        opacity: btn.leveled ? 0.25 : 1.0
        Behavior on opacity { NumberAnimation { duration: 110 } }
    }

    // Single-layer Frosted Glass Pill / Card (no mismatched inner sheen to cause corner ears)
    Rectangle {
        id: glassBody
        anchors.fill: parent
        radius: btn.btnRadius
        color: btn.leveled
               ? Theme.glassSurfaceSubtle
               : (btn.hovered ? Theme.glassSurfaceElevated : Theme.glassSurface)
        border.color: btn.activeFocus
                      ? Theme.borderFocus
                      : (btn.hovered ? Theme.specularTopLeft : Theme.borderSubtle)
        border.width: btn.activeFocus ? 1.75 : 1

        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on border.color { ColorAnimation { duration: 120 } }

        // Optional semantic tint overlay
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: btn.tintColor
            visible: btn.tintColor !== "transparent"
        }
    }
}
