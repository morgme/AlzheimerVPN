import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

AbstractButton {
    id: root

    property string leftImageSource
    property color leftImageColor: AmneziaStyle.color.iconDefault
    property int leftImageWidth: 24
    property int leftImageHeight: 24
    property string rightImageSource
    property bool flatStyle: false
    property bool largeText: false
    property int maximumLineCount: 1

    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: Math.max(AmneziaStyle.expressive && !AmneziaStyle.windows ? 48 : 40, implicitContentHeight + topPadding + bottomPadding)

    horizontalPadding: flatStyle ? 6 : AmneziaStyle.windows ? 12 : 16
    verticalPadding: AmneziaStyle.windows ? 5 : 8

    hoverEnabled: enabled
    focusPolicy: enabled ? Qt.TabFocus : Qt.NoFocus

    scale: AmneziaStyle.expressive && down ? 0.975 : 1
    Behavior on scale { NumberAnimation { duration: AmneziaStyle.motion ? 140 : 0; easing.type: Easing.OutCubic } }

    Accessible.name: root.text

    background: Rectangle {
        radius: AmneziaStyle.expressive ? (root.down ? 12 : height / 2) : 16
        color: AmneziaStyle.expressive ? (root.down ? AmneziaStyle.color.bgSelected : root.flatStyle ? "transparent" : Qt.alpha(AmneziaStyle.plumBase,0.72))
                                      : root.enabled && (root.hovered || root.down) ? AmneziaStyle.color.bgStateLayer : AmneziaStyle.color.transparent
        border.width: AmneziaStyle.expressive && !root.flatStyle || root.down ? 1 : 0
        border.color: Qt.alpha(AmneziaStyle.accent, 0.35)

        Behavior on radius { NumberAnimation { duration: AmneziaStyle.motion ? 140 : 0 } }
        Behavior on color {
            ColorAnimation { duration: AmneziaStyle.motion ? 150 : 0 }
        }

        FocusRingType {
            radius: AmneziaStyle.expressive ? (root.down ? 12 : height / 2) : 16
            visible: root.visualFocus
        }
    }

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight

        RowLayout {
            id: row

            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width)

            spacing: 8

            Image {
                Layout.preferredWidth: root.leftImageWidth
                Layout.preferredHeight: root.leftImageHeight

                visible: root.leftImageSource !== "" && root.leftImageColor.a === 0
                source: visible ? root.leftImageSource : ""
                sourceSize: Qt.size(root.leftImageWidth, root.leftImageHeight)
                asynchronous: root.leftImageSource.startsWith("data:")
                fillMode: Image.PreserveAspectFit
            }

            IconImage {
                Layout.preferredWidth: root.leftImageWidth
                Layout.preferredHeight: root.leftImageHeight

                visible: root.leftImageSource !== "" && root.leftImageColor.a > 0
                source: visible ? root.leftImageSource : ""
                sourceSize: Qt.size(root.leftImageWidth, root.leftImageHeight)
                color: root.leftImageColor
            }

            BodyTextType {
                Layout.fillWidth: true

                visible: root.largeText
                fontSizeMode: root.flatStyle ? Text.HorizontalFit : Text.FixedSize
                minimumPixelSize: 11
                textFormat: Text.PlainText
                text: root.text
                color: AmneziaStyle.expressive ? AmneziaStyle.color.textPrimary : AmneziaStyle.color.textTertiary
                maximumLineCount: root.maximumLineCount
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }

            SmallTextType {
                Layout.fillWidth: true

                visible: !root.largeText
                fontSizeMode: root.flatStyle ? Text.HorizontalFit : Text.FixedSize
                minimumPixelSize: 11
                textFormat: Text.PlainText
                text: root.text
                maximumLineCount: root.maximumLineCount
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }

            IconImage {
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16

                visible: root.rightImageSource !== ""
                source: root.rightImageSource
                sourceSize: Qt.size(16, 16)
                color: AmneziaStyle.color.iconDefault
            }
        }
    }

    HoverHandler {
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    Keys.onEnterPressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
}
