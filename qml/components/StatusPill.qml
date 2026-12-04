import QtQuick
import "../theme"

Rectangle {
    id: pillRoot

    property string text: ""
    property string variant: "neutral" // "pq" | "warning" | "danger" | "neutral"

    readonly property color pillBg: variant === "pq" ? Theme.pqPillBg
                                  : variant === "warning" ? Theme.warningBg
                                  : variant === "danger" ? Theme.dangerBg
                                  : Theme.glassSurfaceSubtle

    readonly property color pillBorder: variant === "pq" ? Theme.pqPillBorder
                                      : variant === "warning" ? Theme.warningBorder
                                      : variant === "danger" ? Theme.dangerBorder
                                      : Theme.borderDefault

    readonly property color pillTextColor: variant === "pq" ? Theme.pqPillText
                                         : variant === "warning" ? Theme.warningText
                                         : variant === "danger" ? Theme.dangerHover
                                         : Theme.textSecondary

    implicitWidth: labelText.implicitWidth + 14
    implicitHeight: 20
    width: implicitWidth
    height: implicitHeight
    radius: 6
    color: pillBg
    border.color: pillBorder
    border.width: 1

    Text {
        id: labelText
        anchors.centerIn: parent
        text: pillRoot.text
        font.pixelSize: 10
        font.bold: true
        color: pillRoot.pillTextColor
    }
}
