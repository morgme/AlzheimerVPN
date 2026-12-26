import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import SortFilterProxyModel 0.2

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    property bool embedded: false
    signal dismissed()
    isTabBarHidden: true
    readonly property var overrides: AmneziaStyle.locations[ServersUiController.processedServerId] || {}
    function indexNames() {
        const names = {}
        for (const code in overrides) names[code] = overrides[code].name + " " + overrides[code].city
        ApiCountryListModel.setLocalNames(names)
    }
    onOverridesChanged: if (visible) Qt.callLater(indexNames)
    onVisibleChanged: if (visible) Qt.callLater(indexNames)
    property bool fetching: false
    NumberAnimation on opacity { id: reveal; from: 0.25; to: 1; duration: 210; running: false }
    Rectangle {
        anchors.fill: parent
        visible: AmneziaStyle.expressive
        color: AmneziaStyle.plumBase
    }

    property var processedServer
    property bool subscriptionExpired: false
    property bool subscriptionExpiringSoon: false
    property bool isSubscriptionRenewalAvailable: false
    property bool isInAppPurchase: false

    function updateSubscriptionState() {
        root.subscriptionExpired = ServersUiController.isServerSubscriptionExpired(ServersUiController.processedServerId)
        root.subscriptionExpiringSoon = ServersUiController.isServerSubscriptionExpiringSoon(ServersUiController.processedServerId)
        root.isSubscriptionRenewalAvailable = ApiAccountInfoModel.data("isSubscriptionRenewalAvailable")
        root.isInAppPurchase = ApiAccountInfoModel.data("isInAppPurchase")
    }

    function openServerInfo() {
        if (fetching) return
        const id = ServersUiController.processedServerId
        fetching = true
        PageController.showBusyIndicator(true)
        try {
            if (!SubscriptionUiController.getAccountInfo(id, false)) return
        } finally {
            fetching = false
            PageController.showBusyIndicator(false)
        }
        if (!visible || id !== ServersUiController.processedServerId) return

        if (embedded) dismissed()
        PageController.goToPage(PageEnum.PageSettingsApiServerInfo)
    }

    function selectConnectionCountry(countryCode, countryName) {
        if (countryCode === ApiCountryModel.currentCountryCode) {
            return
        }

        if (fetching) return
        const id = ServersUiController.processedServerId
        fetching = true
        PageController.showBusyIndicator(true)
        try {
            if (!SubscriptionUiController.updateServiceFromGateway(id, countryCode, countryName)) return
        } finally {
            fetching = false
            PageController.showBusyIndicator(false)
        }
        if (embedded && visible && id === ServersUiController.processedServerId) dismissed()
    }

    readonly property bool showSubscriptionNote: root.subscriptionExpired || root.subscriptionExpiringSoon
    readonly property bool showRenewButton: root.showSubscriptionNote
                                            && root.isSubscriptionRenewalAvailable && !root.isInAppPurchase

    property int stickyRevision: 0
    property real savedScroll: 0

    function activateCountry(countryCode, countryName) {
        if (ConnectionController.isConnectionInProgress) {
            PageController.showNotificationMessage(qsTr("Unable change server location while trying to make an active connection"))
            return
        }
        if (ConnectionController.isConnected) {
            PageController.showNotificationMessage(qsTr("Unable change server location while there is an active connection"))
            return
        }
        root.selectConnectionCountry(countryCode, countryName)
    }

    Component.onCompleted: {
        root.updateSubscriptionState()
        if (AmneziaStyle.expressive && AmneziaStyle.motion && !embedded) reveal.start()
        indexNames()
        ApiCountryListModel.applyDefaultState(true)
    }

    Connections {
        target: ApiCountryListModel

        function onPositionRequested(row) {
            if (!root.visible) return
            Qt.callLater(function() {
                const current = ApiCountryListModel.rowForCountryCode(ApiCountryModel.currentCountryCode)
                if (current >= 0) {
                    menuContent.positionViewAtIndex(current, ListView.Center)
                    menuContent.contentY = pageHeader.clampContentY(menuContent.contentY
                                                                          - pageHeader.pinnedHeight / 2)
                }
            })
        }

        function onLayoutRebuilt() {
            Qt.callLater(function() {
                menuContent.forceLayout()
                root.stickyRevision += 1
            })
        }

        function onSourceAboutToRefresh() {
            root.savedScroll = menuContent.contentY - menuContent.originY
        }

        function onSourceRefreshed() {
            if (!root.visible) return
            Qt.callLater(function() {
                menuContent.forceLayout()
                const maxScroll = Math.max(0, menuContent.contentHeight - menuContent.height)
                menuContent.contentY = menuContent.originY + Math.min(root.savedScroll, maxScroll)
            })
        }

        function onFavoritesLimitExceeded() {
            favoritesLimitToast.show(qsTr("You already have %1 locations in favorites. Remove one")
                                     .arg(ApiCountryListModel.favoritesLimit),
                                     qsTr("Show"))
        }
    }

    Connections {
        target: ServersUiController

        function onProcessedServerIdChanged() {
            root.processedServer = proxyServersModel.get(0)
            root.updateSubscriptionState()
        }
    }

    Connections {
        target: ServersModel

        function onModelReset() {
            root.processedServer = proxyServersModel.get(0)
        }
    }

    Connections {
        target: ApiAccountInfoModel

        function onModelReset() {
            root.updateSubscriptionState()
        }
    }

    SortFilterProxyModel {
        id: proxyServersModel

        sourceModel: ServersModel
        filters: [
            ValueFilter {
                roleName: "serverId"
                value: ServersUiController.processedServerId
            }
        ]

        Component.onCompleted: {
            root.processedServer = proxyServersModel.get(0)
        }
    }

    ListViewType {
        id: menuContent

        reuseItems: true

        anchors.top: parent.top
        anchors.topMargin: pageHeader.topBarHeight
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: searchRow.searchField.activeFocus ? 0 : PageController.imeHeight

        model: ApiCountryListModel


        ScrollBar.vertical: pageHeader.scrollBar

        header: pageHeader.listHeader

        footer: Item {
            width: menuContent.width
            height: 16 + PageController.safeAreaBottomMargin
        }

        delegate: Item {
            id: rowItem

            required property int index
            required property string rowType
            required property string sectionKey
            required property bool isCurrent
            required property bool isFavorite
            required property string countryName
            required property string sourceCountryName
            required property string countryCode
            required property string countryImageCode

            width: menuContent.width

            implicitHeight: rowItem.rowType === "section" ? sectionHeader.implicitHeight : countryItem.implicitHeight
            height: implicitHeight

            CountrySectionHeader {
                id: sectionHeader

                listModel: ApiCountryListModel
                width: rowItem.width
                visible: rowItem.rowType === "section"

                sectionKey: rowItem.rowType === "section" ? rowItem.sectionKey : ""
                row: rowItem.rowType === "section" ? rowItem.index : -1
            }

            CountryListItem {
                id: countryItem

                x: 16
                width: rowItem.width - 32
                height: rowItem.height

                visible: rowItem.rowType === "country"

                readonly property var local: root.overrides[rowItem.countryCode] || {}
                text: local.name || rowItem.countryName
                subtitle: local.city || (local.name ? rowItem.countryName : "")
                countryFlagCode: local.flag || rowItem.countryImageCode
                customImage: local.picture || ""
                IconButtonType {
                    visible: AmneziaStyle.expressive
                    icon.source: "qrc:/images/controls/edit-3.svg"
                    Accessible.name: (LanguageUiController.currentLanguageName === "Русский" ? "Изменить " : "Edit ") + countryItem.text
                    background: Rectangle { radius: height / 2; color: AmneziaStyle.color.bgStateLayerAccent }
                    onClicked: AmneziaStyle.editLocation(ServersUiController.processedServerId, rowItem.countryCode, rowItem.countryName,
                              rowItem.countryImageCode ? "qrc:/countriesFlags/images/flagKit/" + rowItem.countryImageCode + ".svg" : "")
                }
                highlighted: rowItem.isCurrent
                favorite: rowItem.isFavorite

                onClicked: root.activateCountry(rowItem.countryCode, rowItem.sourceCountryName)
                onFavoriteToggled: ApiCountryListModel.toggleFavorite(rowItem.countryCode)
            }
        }
    }

    ListPageHeaderType {
        id: pageHeader
        title: root.embedded ? (LanguageUiController.currentLanguageName === "Русский" ? "Локации" : "Locations") : ""
        Component.onCompleted: if (root.embedded) backButtonVisible = false

        anchors.fill: parent

        listView: menuContent

        collapsibleContent: ColumnLayout {
            spacing: 0
            H2TextType {
                visible: AmneziaStyle.expressive && !root.embedded
                Layout.leftMargin: 20
                Layout.bottomMargin: 16
                text: LanguageUiController.currentLanguageName === "Русский" ? "Локации" : "Locations"
            }

            BodyTextType {
                visible: root.showSubscriptionNote

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 16

                text: root.subscriptionExpired ? qsTr("Subscription expired") : qsTr("Subscription expiring soon")
                color: root.subscriptionExpired ? AmneziaStyle.color.statusDestructive : AmneziaStyle.color.textAccent
            }

            ButtonType {
                visible: root.showRenewButton

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 24

                text: qsTr("Renew subscription")

                onClicked: {
                    SubscriptionUiController.getRenewalLink(ServersUiController.processedServerId)
                }
            }
        }

        navigationButtons: [
            IconButtonType {
                visible: root.embedded
                icon.source: "qrc:/images/controls/chevron-down.svg"
                Accessible.name: qsTr("Close")
                onClicked: root.dismissed()
            },
            IconButtonType {
                id: settingsButton

                icon.source: "qrc:/images/controls/settings.svg"

                onClicked: root.openServerInfo()
            }
        ]

        pinnedContent: [
            CountrySearchRow {
                id: searchRow

                listModel: ApiCountryListModel

                onSortRequested: sortDrawer.open()
            },

            CountryUseCaseChips {
                id: useCaseChips

                listModel: ApiCountryListModel

                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.preferredHeight: useCaseChips.implicitHeight
            },

            NotificationType {
                readonly property string bannerText:
                    CountryRegionNames.useCaseBanners[ApiCountryListModel.activeUseCaseId] || ""

                visible: bannerText !== ""

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 24

                text: bannerText
            },

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: ApiCountryListModel.isGrouped ? 0 : 24
            }
        ]

        CountryListStickyHeader {
            listModel: ApiCountryListModel
            listView: menuContent
            header: pageHeader
            revision: root.stickyRevision
        }

        CountriesEmptyState {
            anchors.top: parent.top
            anchors.topMargin: pageHeader.pinnedBottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: searchRow.searchField.activeFocus ? 0 : PageController.imeHeight

            visible: !root.fetching && !ApiCountryListModel.hasResults

            isSearchResult: ApiCountryListModel.isSearchActive
            categoryName: ApiCountryListModel.activeUseCaseId !== "all"
                          ? CountryRegionNames.useCaseName(ApiCountryListModel, ApiCountryListModel.activeUseCaseId)
                          : ""

            onShowAllRequested: {
                searchRow.searchField.clear()
                ApiCountryListModel.activeUseCaseId = "all"
            }
        }
    }

    SortCountriesDrawer {
        id: sortDrawer

        listModel: ApiCountryListModel
    }

    SnackbarType {
        id: favoritesLimitToast

        onActionTriggered: ApiCountryListModel.activeUseCaseId = "favorites"
    }
}
