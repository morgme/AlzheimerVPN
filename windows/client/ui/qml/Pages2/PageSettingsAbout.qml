import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Controls2/TextTypes"
import "../Components"

PageType {
    id: root
    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    function channel() {
        if (!Qt.openUrlExternally("https://t.me/AlzheimerVPN")) {
            PageController.showNotificationMessage(ru ? "Канал в Telegram · @AlzheimerVPN" : "Telegram channel · @AlzheimerVPN")
        }
    }

    Connections {
        target: UpdateController

        function onUpdateNotFound() {
            PageController.showNotificationMessage(qsTr("You have the latest version of AmneziaVPN").replace("AmneziaVPN", Qt.application.name))
        }

        function onUpdateCheckFailed() {
            PageController.showNotificationMessage(qsTr("Failed to check for updates"))
        }
    }

    FlickableType {
        id: flickable

        anchors.top: parent.top

        contentHeight: content.implicitHeight

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            spacing: 0

            NavigationBarType {
                Layout.fillWidth: true
            }

            H1TextType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                horizontalAlignment: Text.AlignHCenter
                visible: AmneziaStyle.expressive
                text: AmneziaStyle.windows ? "AlzheimerVPN " + SettingsController.getAppVersion() : qsTr("AlzheimerVPN")
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 16
                maximumLineCount: 1
            }

            BodyTextType {
                visible: AmneziaStyle.expressive
                Layout.fillWidth: true
                Layout.margins: 18
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: root.ru ? "AlzheimerVPN — неофициальный форк AmneziaVPN. Amnezia не гарантирует совместимость с Premium. Слишком частые запросы могут временно ограничить доступ к аккаунту."
                              : "AlzheimerVPN is an unofficial fork of AmneziaVPN. Amnezia does not guarantee Premium compatibility. Excessive requests may temporarily restrict account access."
            }
            ButtonType {
                visible: AmneziaStyle.expressive
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: content.width - 32
                text: "@AlzheimerVPN"
                leftImageSource: "qrc:/images/controls/telegram.svg"
                onClicked: root.channel()
            }
            GridLayout {
                columns: content.width < 344 ? 1 : 2
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                Layout.bottomMargin: 24
                visible: AmneziaStyle.expressive

                ButtonType {
                    variant: ButtonType.Tonal
                    text: qsTr("@morgme")
                    onClicked: Qt.openUrlExternally("https://t.me/morgme")
                }
                ButtonType {
                    variant: ButtonType.Tonal
                    text: qsTr("@pwsanhez_xd")
                    onClicked: Qt.openUrlExternally("https://t.me/pwsanhez_xd")
                }
            }

            Image {
                id: image

                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 153
                Layout.preferredHeight: 131

                source: AmneziaStyle.expressive ? "qrc:/images/alz.svg" : "qrc:/images/amneziaLogo.svg"
                sourceSize: Qt.size(153 * Screen.devicePixelRatio, 131 * Screen.devicePixelRatio)
                fillMode: Image.PreserveAspectFit
            }

            H1TextType {
                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                horizontalAlignment: Text.AlignHCenter
                text: AmneziaStyle.windows ? (root.ru ? "Оригинальный проект" : "Upstream project") : qsTr("Support Amnezia")
            }

            BodyTextType {
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                horizontalAlignment: Text.AlignHCenter
                color: AmneziaStyle.color.textSecondary
                text: AmneziaStyle.windows ? (root.ru ? "Основано на AmneziaVPN 5.1.1.10. По вопросам работы форка обращайтесь к его авторам." : "Based on AmneziaVPN 5.1.1.10. Contact the fork authors about AlzheimerVPN.") : qsTr("Amnezia is a free and open-source application. You can support the developers if you like it.")
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 32
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 24 + PageController.safeAreaBottomMargin

                spacing: 24

                ColumnLayout {
                    Layout.fillWidth: true

                    spacing: 12

                    BodyTextType {
                        Layout.fillWidth: true

                        color: AmneziaStyle.color.textTertiary
                        text: AmneziaStyle.expressive ? (root.ru ? "Контакты Amnezia" : "Amnezia contacts") : qsTr("Contacts")
                    }

                    ColumnLayout {
                        Layout.fillWidth: true

                        spacing: 0

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("Telegram group")
                            subtitle: qsTr("To discuss features")
                            icon.source: "qrc:/images/controls/telegram.svg"

                            onClicked: Qt.openUrlExternally(qsTr("https://telegram.me/amnezia_vpn_en"))
                        }

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("Amnezia Hub Telegram Bot")
                            subtitle: qsTr("Ask us anything")
                            icon.source: "qrc:/images/controls/telegram.svg"

                            onClicked: Qt.openUrlExternally("https://telegram.me/amneziahub_bot?start=utm_ioIdiSEUDN")
                        }

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("support@amnezia.org")
                            subtitle: qsTr("For reviews and bug reports")
                            icon.source: "qrc:/images/controls/mail.svg"

                            onClicked: Qt.openUrlExternally(qsTr("mailto:support@amnezia.org"))
                        }

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("GitHub")
                            subtitle: qsTr("Discover the source code")
                            icon.source: "qrc:/images/controls/github.svg"

                            onClicked: Qt.openUrlExternally(qsTr("https://github.com/amnezia-vpn/amnezia-client"))
                        }

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("Website")
                            subtitle: qsTr("Visit official website")
                            icon.source: "qrc:/images/controls/amnezia.svg"

                            onClicked: Qt.openUrlExternally(LanguageUiController.getCurrentSiteUrl())
                        }
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: content.width - 32

                    spacing: 12

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter

                        spacing: 4

                        CaptionTextType {
                            text: SettingsController.getAppVersion()

                            MouseArea {
                                property int clickCount: 0
                                anchors.fill: parent
                                onClicked: {
                                    if (clickCount > 10) {
                                        SettingsController.enableDevMode()
                                    } else {
                                        clickCount++
                                    }
                                }
                            }
                        }

                        IconButtonType {
                            size: IconButtonType.Small
                            icon.source: "qrc:/images/controls/copy.svg"
                            Accessible.name: qsTr("Copy version")

                            onClicked: {
                                GC.copyToClipBoard(SettingsController.getAppVersion())
                                PageController.showNotificationMessage(qsTr("Copied"))
                            }
                        }
                    }

                    ButtonType {
                        id: checkUpdatesButton
                        visible: !AmneziaStyle.expressive

                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: content.width - 32

                        variant: ButtonType.Text
                        size: ButtonType.Medium
                        loading: UpdateController.isCheckRunning
                        enabled: !UpdateController.isCheckRunning

                        text: UpdateController.isCheckRunning ? qsTr("Checking...") : qsTr("Check for updates")

                        onClicked: {
                            UpdateController.checkForUpdates()
                        }
                    }

                    ButtonType {
                        id: privacyPolicyButton

                        Layout.alignment: Qt.AlignHCenter

                        variant: ButtonType.Text
                        size: ButtonType.Medium
                        text: AmneziaStyle.expressive ? (root.ru ? "Конфиденциальность Amnezia" : "Amnezia privacy policy") : qsTr("Privacy Policy")

                        onClicked: {
                            Qt.openUrlExternally(LanguageUiController.getCurrentSiteUrl("policy"))
                        }
                    }
                }
            }
        }
    }
}
