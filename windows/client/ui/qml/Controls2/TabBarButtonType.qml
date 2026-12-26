import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl

import Style 1.0
import "TextTypes"

TabButton {
    id: root

    property bool showBadge: false

    implicitWidth: AmneziaStyle.expressive && TabBar.tabBar
                   ? Math.min(100, Math.max(48, (TabBar.tabBar.availableWidth - 12) / 4)) : 44
    implicitHeight: AmneziaStyle.windows ? 54 : AmneziaStyle.expressive ? 50 : 44
    width: implicitWidth
    height: implicitHeight

    hoverEnabled: true

    padding: 0

    icon.width: AmneziaStyle.windows ? 21 : 24
    icon.height: icon.width
    icon.color: root.checked && AmneziaStyle.light ? "#FFFFFF" : root.checked ? AmneziaStyle.color.textPrimary : AmneziaStyle.color.iconDefault

    Accessible.name: root.text

    background: Item {
        FocusRingType {
            radius: 12
            visible: root.visualFocus
        }
    }

    contentItem: Item {
        implicitWidth: root.icon.width
        implicitHeight: root.icon.height

        Rectangle {
            id: indicator
            visible: AmneziaStyle.expressive
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.checked ? Math.min(78, parent.width) : 40
            height: AmneziaStyle.windows ? 32 : 40
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: AmneziaStyle.windows ? -9 : 0
            radius: root.down ? 10 : 16
            color: root.checked ? AmneziaStyle.plumFill : root.down || (AmneziaStyle.windows && root.hovered) ? AmneziaStyle.color.bgPanel : AmneziaStyle.color.transparent
            Behavior on radius { NumberAnimation { duration: AmneziaStyle.motion ? 160 : 0; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: AmneziaStyle.motion ? 145 : 0 } }
            Behavior on width { NumberAnimation { duration: AmneziaStyle.motion ? 240 : 0; easing.type: Easing.OutCubic } }
        }

        SmallTextType {
            visible: AmneziaStyle.windows
            anchors.top: indicator.bottom
            anchors.topMargin: 2
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.text
            color: root.checked ? AmneziaStyle.color.textPrimary : AmneziaStyle.color.textTertiary
            font.weight: root.checked ? 700 : 500
            font.pixelSize: 12
            maximumLineCount: 1
            elide: Text.ElideRight
        }

        IconImage {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: AmneziaStyle.expressive ? indicator.verticalCenter : parent.verticalCenter

            width: root.icon.width
            height: root.icon.height

            scale: root.down ? 0.7 : root.checked ? 1.12 : 0.94
            Behavior on scale { NumberAnimation { duration: AmneziaStyle.motion ? 320 : 0; easing.type: Easing.OutBack } }
            source: root.icon.source
            sourceSize: Qt.size(root.icon.width, root.icon.height)
            color: root.icon.color

            DotBadgeType {
                anchors.horizontalCenter: parent.left
                anchors.horizontalCenterOffset: 20.5
                anchors.verticalCenter: parent.top
                anchors.verticalCenterOffset: 3.5

                visible: root.showBadge
                color: AmneziaStyle.color.accentLight
            }
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    Keys.onEnterPressed: {
        root.checked = true
        root.clicked()
    }
    Keys.onReturnPressed: {
        root.checked = true
        root.clicked()
    }
}
