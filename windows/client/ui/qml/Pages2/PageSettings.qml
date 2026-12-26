import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    function resetLocal() {
        Dialogs.askQuestion(ru ? "Сбросить локальные изменения?" : "Reset local changes?",
            ru ? "Будут удалены местные названия стран, города, фотографии и флаги всех подписок, а также флаги серверов. Подписки, профили, темы и статистика сохранятся."
               : "Remove custom country names, cities, photos and flags for all subscriptions and server flags. Keep profiles, subscriptions, themes and statistics.",
            ru ? "Сбросить" : "Reset", qsTr("Cancel"), function() {
                AmneziaStyle.resetOverrides()
                PageController.showNotificationMessage(root.ru ? "Локальные изменения сброшены" : "Local changes reset")
            }, function() {})
    }
    function refreshDashboard() {
        if (visible && AmneziaStyle.expressive && Qt.application.state === Qt.ApplicationActive)
            SettingsController.requestDashboard()
    }
    Component.onCompleted: refreshDashboard()
    onVisibleChanged: {
        refreshDashboard()
        if (visible && AmneziaStyle.expressive && AmneziaStyle.motion) reveal.restart()
        else {
            reveal.stop()
            cardShift.y = 0
            statsShift.y = 0
        }
    }
    ParallelAnimation {
        id: reveal
        NumberAnimation { target: cardShift; property: "y"; from: 9; to: 0; duration: 190; easing.type: Easing.OutCubic }
        NumberAnimation { target: statsShift; property: "y"; from: 16; to: 0; duration: 270; easing.type: Easing.OutCubic }
    }
    Connections {
        target: Qt.application
        function onStateChanged() { root.refreshDashboard() }
    }
    Timer {
        interval: ConnectionController.isConnected ? 5000 : 30000
        running: root.visible && AmneziaStyle.expressive && Qt.application.state === Qt.ApplicationActive
        repeat: true
        onTriggered: root.refreshDashboard()
    }

    Connections {
        target: ApiNewsController
        enabled: root.stackView !== null
        function onFetchNewsFinished() {
            PageController.showBusyIndicator(false)
        }
        
        function onErrorOccurred(errorCode, showError) {
            if (showError) {
                PageController.showErrorMessage(errorCode)
                PageController.closePage()
                PageController.showBusyIndicator(false)
            }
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

                title: qsTr("Settings")
            }

            Rectangle {
                visible: AmneziaStyle.expressive
                Layout.fillWidth: true
                Layout.margins: 16
                transform: Translate { id: cardShift }
                Layout.preferredHeight: appearance.implicitHeight + (AmneziaStyle.windows ? 28 : 40)
                radius: 28
                color: AmneziaStyle.plumPanel
                border.color: AmneziaStyle.color.borderSoft
                border.width: 1
                ColumnLayout {
                    id: appearance
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: AmneziaStyle.windows ? 14 : 20 }
                    spacing: AmneziaStyle.windows ? 10 : 16
                    RowLayout {
                        Layout.fillWidth: true
                        Image { source: "qrc:/images/alz.svg"; sourceSize: Qt.size(112,112); Layout.preferredHeight: 48; Layout.preferredWidth: 48 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            H3TextType { text: "AlzheimerVPN"; Layout.fillWidth: true; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; maximumLineCount: 1 }
                            SmallTextType { text: LanguageUiController.currentLanguageName === "Русский" ? "Независимый форк AmneziaVPN" : "Independent AmneziaVPN fork"; Layout.fillWidth: true; wrapMode: Text.WordWrap }
                            SmallTextType { text: "@morgme  ·  @pwsanhez_xd" }
                        }
                    }
                    PaletteChooser { Layout.fillWidth: true }
                    ButtonType {
                        Layout.fillWidth: true
                        variant: ButtonType.Tonal
                        enabled: AmneziaStyle.overrideCount > 0
                        text: (root.ru ? "Сбросить все правки" : "Reset all edits") + " · " + AmneziaStyle.overrideCount
                        onClicked: root.resetLocal()
                    }
                }
            }
            UsageCard {
                transform: Translate { id: statsShift }
                visible: AmneziaStyle.expressive
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 16
            }
            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                text: qsTr("Servers")
                icon.source: "qrc:/images/controls/server.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                onClicked: PageController.goToPage(PageEnum.PageSettingsServersList)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                text: qsTr("Connection")
                icon.source: "qrc:/images/controls/radio.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                onClicked: PageController.goToPage(PageEnum.PageSettingsConnection)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                text: qsTr("Application")
                icon.source: "qrc:/images/controls/app.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                onClicked: PageController.goToPage(PageEnum.PageSettingsApplication)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: ServersUiController.hasServersFromGatewayApi

                text: qsTr("News & Notifications")
                icon.source: "qrc:/images/controls/news.svg"
                showIconBadge: NewsModel.hasUnread && SettingsController.isNewsNotificationsEnabled()
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                onClicked: {
                    PageController.showBusyIndicator(true)
                    ApiNewsController.fetchNews(true)
                    PageController.goToPage(PageEnum.PageSettingsNewsNotifications)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                text: qsTr("Backup")
                icon.source: "qrc:/images/controls/save.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                onClicked: PageController.goToPage(PageEnum.PageSettingsBackup)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                text: qsTr("About AmneziaVPN").replace("AmneziaVPN", Qt.application.name)
                icon.source: AmneziaStyle.expressive ? "qrc:/images/alz.svg" : "qrc:/images/controls/amnezia.svg"
                icon.color: AmneziaStyle.expressive ? AmneziaStyle.color.transparent : AmneziaStyle.color.iconDefault
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                onClicked: PageController.goToPage(PageEnum.PageSettingsAbout)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: SettingsController.isDevModeEnabled

                text: qsTr("Dev console")
                icon.source: "qrc:/images/controls/bug.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                onClicked: PageController.goToPage(PageEnum.PageDevMenu)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: GC.isDesktop()

                text: qsTr("Close application")
                icon.source: "qrc:/images/controls/x-circle.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                onClicked: PageController.closeApplication()
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }
}
