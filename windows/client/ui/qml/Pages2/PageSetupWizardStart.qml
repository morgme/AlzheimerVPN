import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Controls2/TextTypes"
import "../Components"

PageType {
    id: root

    initialFocusItem: SettingsController.isOnTv() ? startButton : root

    Item {
        id: logoArea

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.topMargin: 16 + PageController.safeAreaTopMargin
        anchors.bottomMargin: 96 + PageController.safeAreaBottomMargin

        Column {
            anchors.centerIn: parent
            width: parent.width - 32
            visible: AmneziaStyle.expressive
            spacing: 12

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(172, Math.max(0, logoArea.height - 135))
                height: width
                source: "qrc:/images/alz.svg"
                sourceSize: Qt.size(384, 384)
            }

            H1TextType {
                width: parent.width
                text: qsTr("AlzheimerVPN")
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 42
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 24
                lineHeight: 54 + LanguageUiController.getLineHeightAppend()
                color: AmneziaStyle.color.textAccent
            }

            BodyTextType {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: AmneziaStyle.color.textSecondary
                text: AmneziaStyle.windows ? "Windows  ·  Amnezia Premium" : qsTr("Amnezia Premium")
            }
        }

        Image {
            visible: !AmneziaStyle.expressive
            anchors.centerIn: parent

            width: 153
            height: 131

            source: "qrc:/images/amneziaLogo.svg"
            sourceSize: Qt.size(153 * Screen.devicePixelRatio, 131 * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectFit
        }
    }

    ButtonType {
        id: startButton

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottomMargin: 8 + PageController.safeAreaBottomMargin

        text: qsTr("Let's get started")

        onClicked: {
            PageController.goToPage(PageEnum.PageSetupWizardConfigSource)
        }
    }
}
