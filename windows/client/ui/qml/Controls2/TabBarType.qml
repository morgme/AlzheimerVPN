import QtQuick
import QtQuick.Controls

import Style 1.0

TabBar {
    id: root

    spacing: AmneziaStyle.expressive ? 4 : 18

    topPadding: AmneziaStyle.expressive ? 6 : PageController.safeAreaBottomMargin > 0 ? 0 : 4
    bottomPadding: PageController.safeAreaBottomMargin > 0 ? PageController.safeAreaBottomMargin : 4
    leftPadding: 16
    rightPadding: 16

    contentItem: Item {
        implicitWidth: AmneziaStyle.expressive ? 320 : tabsRow.implicitWidth
        implicitHeight: tabsRow.implicitHeight

        Row {
            id: tabsRow

            anchors.centerIn: parent

            spacing: root.spacing

            Repeater {
                model: root.contentModel
            }
        }
    }

    background: Rectangle {
        color: AmneziaStyle.expressive ? AmneziaStyle.plumBase : AmneziaStyle.color.bgSurfaceAlt

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            height: 1
            color: AmneziaStyle.color.borderSoft
        }
    }
}
