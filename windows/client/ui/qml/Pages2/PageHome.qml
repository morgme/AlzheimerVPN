import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import SortFilterProxyModel 0.2

import PageEnum 1.0
import ContainerProps 1.0
import ContainersModelFilters 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    property var apiAvailableProtocols: []
    property string apiCurrentProtocol: ""

    readonly property bool isApiProtocolSelectionVisible: ServersUiController.isDefaultServerFromApi && root.apiAvailableProtocols.length > 0
    readonly property bool isOutdatedAwgWarningVisible: ServersUiController.defaultServerHasOutdatedAwgContainer

    function updateApiProtocolState() {
        if (ServersUiController.isDefaultServerFromApi) {
            const next = SubscriptionUiController.availableProtocols(ServersUiController.defaultServerId)
            let changed = next.length !== apiAvailableProtocols.length
            for (let i = 0; !changed && i < next.length; ++i)
                changed = next[i] !== apiAvailableProtocols[i]
            if (changed) root.apiAvailableProtocols = next
            root.apiCurrentProtocol = SubscriptionUiController.currentProtocol(ServersUiController.defaultServerId)
        } else {
            root.apiAvailableProtocols = []
            root.apiCurrentProtocol = ""
        }
    }

    property bool refreshing: false
    Timer { id: refreshCooldown; interval: 10000 }
    function reloadPremium(config) {
        const server = ServersUiController.defaultServerId
        if (!server || !ServersUiController.isDefaultServerFromApi || refreshing || ConnectionController.isConnectionInProgress) return
        if (config && ConnectionController.isConnected) return
        if (refreshCooldown.running) return
        refreshCooldown.start()
        refreshing = true
        PageController.showBusyIndicator(true)
        try {
            ServersUiController.setProcessedServerId(server)
            const ok = config ? SubscriptionUiController.updateServiceFromGateway(server, "", "", true)
                              : SubscriptionUiController.getAccountInfo(server, true)
            if (ok && server === ServersUiController.defaultServerId) {
                updateApiProtocolState()
                if (!config) PageController.showNotificationMessage(dashboard.ru ? "Подписка обновлена" : "Subscription refreshed")
            }
        } finally {
            PageController.showBusyIndicator(false)
            refreshing = false
        }
    }

    function openServerInfo() {
        ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)

        if (ServersUiController.isServerFromApi(ServersUiController.processedServerId)) {
            if (ServersUiController.isServerCountrySelectionAvailable(ServersUiController.processedServerId)) {
                if (AmneziaStyle.expressive && !drawer.opened) locationSheet.open()
                else PageController.goToPage(PageEnum.PageSettingsApiAvailableCountries)
            } else {
                PageController.showBusyIndicator(true)
                const id = ServersUiController.processedServerId
                try {
                    if (!SubscriptionUiController.getAccountInfo(id, false)) return
                } finally {
                    PageController.showBusyIndicator(false)
                }
                if (!visible || ServersUiController.processedServerId !== id) return

                PageController.goToPage(PageEnum.PageSettingsApiServerInfo)
            }
        } else {
            PageController.goToPage(PageEnum.PageSettingsServerInfo)
        }
    }

    SheetType {
        id: locationSheet
        keepDuringPicker: true
        expandedHeight: windowHeight * 0.82
        defaultColor: AmneziaStyle.plumBase
        Loader {
            width: parent.width
            height: locationSheet.expandedHeight
            active: locationSheet.visible
            sourceComponent: PageSettingsApiAvailableCountries {
                embedded: true
                onDismissed: {
                    locationSheet.close()
                    Qt.callLater(root.refreshVisibleProtocols)
                }
            }
        }
    }

    function openProtocolSelection() {
        if (ConnectionController.isConnectionInProgress) {
            PageController.showNotificationMessage(qsTr("Unable change protocol while trying to make an active connection"))
            return
        }
        if (ConnectionController.isConnected) {
            PageController.showNotificationMessage(qsTr("Cannot change protocol during active connection"))
            return
        }
        protocolSelectionDrawer.open()
    }

    function protocolDisplayName(protocol) {
        switch (protocol) {
        case "awg": return "AmneziaWG"
        case "vless": return "VLESS"
        default: return protocol || ""
        }
    }

    function refreshVisibleProtocols() {
        if (visible) updateApiProtocolState()
    }
    Component.onCompleted: Qt.callLater(root.refreshVisibleProtocols)
    onVisibleChanged: if (visible) Qt.callLater(root.refreshVisibleProtocols)

    Connections {
        target: ServersUiController

        function onDefaultServerIdChanged() {
            if (root.visible) Qt.callLater(root.refreshVisibleProtocols)
        }
    }

    Connections {
        target: PageController

        function onRestorePageHomeState(isContainerInstalled) {
            if (!root.stackView) return
            drawer.open()
            if (isContainerInstalled) {
                containersSheet.open()
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: AmneziaStyle.expressive
        gradient: Gradient {
            GradientStop { position: 0; color: AmneziaStyle.plumBase }
            GradientStop { position: 0.44; color: Qt.tint(AmneziaStyle.plumBase, Qt.alpha(AmneziaStyle.accent, ConnectionController.isConnected ? 0.13 : 0.045)) }
            GradientStop { position: 1; color: AmneziaStyle.plumBase }
        }
    }

    Item {
        anchors.fill: parent
        anchors.bottomMargin: collapsedBar.height

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: PageController.safeAreaTopMargin
            anchors.bottomMargin: AmneziaStyle.windows ? 6 : 12

            spacing: 0

            HomeDashboard {
                id: dashboard
                protocol: root.apiCurrentProtocol
                refreshing: root.refreshing || refreshCooldown.running
                onReloadRequested: function(config) {
                    if (!config) { root.reloadPremium(false); return }
                    const id = ServersUiController.defaultServerId
                    Dialogs.askQuestion(dashboard.ru ? "Перезагрузить API?" : "Reload API?",
                        dashboard.ru ? "Получить новые параметры подключения для выбранной подписки?" : "Request new settings for this subscription?",
                        dashboard.ru ? "Обновить" : "Reload", qsTr("Cancel"),
                        function() { if (id === ServersUiController.defaultServerId) root.reloadPremium(true) }, function() {})
                }
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                Layout.topMargin: AmneziaStyle.windows ? 4 : 8
                visible: AmneziaStyle.expressive && parent.height >= (AmneziaStyle.windows ? 240 : 295)

            }

            HomeInfoButton {
                id: loggingButton

                property bool isLoggingEnabled: SettingsController.isLoggingEnabled

                Layout.alignment: Qt.AlignHCenter

                visible: isLoggingEnabled ? true : false
                largeText: true
                text: qsTr("Logging enabled")

                onClicked: {
                    PageController.goToPage(PageEnum.PageSettingsLogging)
                }
            }

            HomeInfoButton {
                id: devGatewayButton

                property bool isDevGatewayEnabled: SettingsController.isDevGatewayEnv

                Layout.alignment: Qt.AlignHCenter

                visible: SettingsController.isDevModeEnabled && isDevGatewayEnabled
                largeText: true
                text: qsTr("Dev gateway enabled")

                onClicked: {
                    PageController.goToPage(PageEnum.PageDevMenu)
                }
            }

            Item {
                id: connectButtonArea

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: AmneziaStyle.expressive ? 0 : 140
                Layout.topMargin: AmneziaStyle.expressive ? 6 : 16
                Layout.bottomMargin: AmneziaStyle.expressive ? 10 : 28

                ConnectButton {
                    id: connectButton
                    animate: root.visible && !dashboard.overlayOpen && !AmneziaStyle.editorVisible && !locationSheet.visible
                             && !drawer.visible && !containersSheet.visible && !protocolSelectionDrawer.visible
                             && !homeSplitTunnelingDrawer.visible && !root.refreshing
                    sessionTime: dashboard.duration(dashboard.elapsed)
                    latencyText: dashboard.measuring ? (dashboard.tcp ? "TCP · " : "HTTPS · ") + dashboard.latencyLabel : ""

                    anchors.centerIn: parent
                    width: Math.max(0, Math.min(implicitWidth, parent.width * 0.88, parent.height * 0.92))
                    height: width
                }
            }

            HomeInfoButton {
                id: splitTunnelingButton
                flatStyle: AmneziaStyle.expressive
                visible: !AmneziaStyle.expressive || parent.height >= 150

                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: parent.width - 32

                property bool isSplitTunnelingEnabled: IpSplitTunnelingController.isSplitTunnelingEnabled || AppSplitTunnelingController.isSplitTunnelingEnabled ||
                                                       ServersUiController.isDefaultServerDefaultContainerHasSplitTunneling

                text: AmneziaStyle.expressive && LanguageUiController.currentLanguageName === "Русский"
                      ? (isSplitTunnelingEnabled ? qsTr("Раздельный туннель включён") : qsTr("Раздельное туннелирование"))
                      : isSplitTunnelingEnabled ? qsTr("Split tunneling enabled") : qsTr("Split tunneling disabled")

                leftImageSource: "qrc:/images/controls/split-tunneling.svg"
                rightImageSource: "qrc:/images/controls/chevron-down.svg"

                onClicked: {
                    homeSplitTunnelingDrawer.open()
                }

                HomeSplitTunnelingDrawer {
                    id: homeSplitTunnelingDrawer

                    parent: root
                }
            }

            PromoBanner {
                id: promoBanner

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 12

                visible: ServersUiController.isAdVisible
                text: ServersUiController.adHeader
                subtitle: ServersUiController.adDescription

                onClicked: Qt.openUrlExternally(ServersUiController.serverAdEndpoint(ServersUiController.defaultServerId))
            }
        }
    }

    Item {
        id: collapsedBar

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        height: drawer.contentTopOffset + collapsedSummary.height

        Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: -border.width

            topLeftRadius: AmneziaStyle.expressive ? 36 : 16
            topRightRadius: AmneziaStyle.expressive ? 36 : 16
            color: drawer.defaultColor
            border.color: drawer.borderColor
            border.width: 1
        }

        SheetGrabberType {
            anchors.top: parent.top
            anchors.topMargin: 16
            anchors.horizontalCenter: parent.horizontalCenter
        }

        MouseArea {
            id: collapsedBarMouseArea

            property real pressY: 0
            property bool dragStarted: false

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            preventStealing: true

            onPressed: function(mouse) {
                pressY = mouse.y
                dragStarted = false
            }
            onPositionChanged: function(mouse) {
                if (!pressed) {
                    return
                }
                if (!dragStarted && pressY - mouse.y > Application.styleHints.startDragDistance) {
                    dragStarted = true
                    drawer.beginDrag()
                }
                if (dragStarted) {
                    drawer.dragTo(drawer.closedY + mouse.y - pressY)
                }
            }
            onCanceled: {
                if (dragStarted) drawer.close()
                dragStarted = false
            }
            onReleased: {
                if (dragStarted) {
                    drawer.endDrag()
                }
            }
            onClicked: {
                if (!dragStarted) {
                    drawer.open()
                }
            }
        }

        HomeServerSummary {
            id: collapsedSummary

            anchors.top: parent.top
            anchors.topMargin: drawer.contentTopOffset
            anchors.left: parent.left
            anchors.right: parent.right

            expanded: false
            pressed: collapsedBarMouseArea.pressed
            outdatedWarningVisible: root.isOutdatedAwgWarningVisible
            protocolSelectionVisible: root.isApiProtocolSelectionVisible
            protocolSelectable: root.apiAvailableProtocols.length > 1
            protocolText: root.protocolDisplayName(root.apiAvailableProtocols.length > 1 ? root.apiCurrentProtocol : root.apiAvailableProtocols[0])

            onExpandRequested: drawer.open()
            onServerInfoRequested: root.openServerInfo()
            onProtocolSelectionRequested: root.openProtocolSelection()
        }
    }

    SheetType {
        id: drawer
        keepDuringPicker: AmneziaStyle.expressive
        defaultColor: AmneziaStyle.expressive ? AmneziaStyle.plumPanel : AmneziaStyle.color.bgSurfaceAlt

        bottomY: root.height
        closedY: root.height - collapsedBar.height
        borderColor: AmneziaStyle.color.borderSoft
        grabberTopMargin: 16
        expandedHeight: Qt.platform.os !== "ios" ? root.height * 0.9 : screen.height * 0.77

        Item {
            anchors.fill: parent

            HomeServerSummary {
                id: expandedSummary

                anchors.left: parent.left
                anchors.right: parent.right

                expanded: true
                protocolSelectionVisible: root.isApiProtocolSelectionVisible
                protocolSelectable: root.apiAvailableProtocols.length > 1
                protocolText: root.protocolDisplayName(root.apiAvailableProtocols.length > 1 ? root.apiCurrentProtocol : root.apiAvailableProtocols[0])

                onServerInfoRequested: root.openServerInfo()
                onProtocolSelectionRequested: root.openProtocolSelection()
            }

            ColumnLayout {
                id: serversMenuHeader

                anchors.top: expandedSummary.bottom
                anchors.right: parent.right
                anchors.left: parent.left

                spacing: 0

                ButtonType {
                    id: containersDropDown

                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: parent.width - 32
                    Layout.topMargin: 16

                    visible: !ServersUiController.isDefaultServerFromApi

                    text: ServersUiController.defaultServerDefaultContainerName
                    rightImageSource: "qrc:/images/controls/chevron-down.svg"

                    onClicked: containersSheet.open()
                }

                BodyTextType {
                    Layout.fillWidth: true
                    Layout.topMargin: containersDropDown.visible ? 24 : 16
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16

                    text: qsTr("Servers")
                    color: AmneziaStyle.color.textTertiary
                }
            }

            ServersListView {
                id: serversMenuContent

                anchors.top: serversMenuHeader.bottom
                anchors.right: parent.right
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.topMargin: 12

                onServerSettingsOpened: drawer.close()
            }
        }
    }

    SheetType {
        id: containersSheet

        expandedHeight: windowHeight * 0.9

        ColumnLayout {
            anchors.fill: parent

            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 48

                IconButtonType {
                    x: 4
                    y: 0
                    icon.source: "qrc:/images/controls/arrow-left.svg"
                    Accessible.name: qsTr("Back")

                    onClicked: containersSheet.close()
                }
            }

            SectionHeaderType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 32

                headerText: qsTr("VPN protocol")
                descriptionText: qsTr("Select an installed protocol or add a new one")
            }

            HomeContainersListView {
                id: containersListView

                Layout.fillWidth: true
                Layout.fillHeight: true

                bottomMargin: 16 + PageController.safeAreaBottomMargin

                onActivated: containersSheet.close()

                Connections {
                    target: ServersUiController

                    function onDefaultServerIdChanged() {
                        containersListView.updateContainersModelFilters()
                    }
                }

                function updateContainersModelFilters() {
                    if (ServersUiController.isServerHasWriteAccess(ServersUiController.defaultServerId)) {
                        proxyDefaultServerContainersModel.filters = ContainersModelFilters.getWriteAccessProtocolsListFilters()
                    } else {
                        proxyDefaultServerContainersModel.filters = ContainersModelFilters.getReadAccessProtocolsListFilters()
                    }
                }

                model: SortFilterProxyModel {
                    id: proxyDefaultServerContainersModel
                    sourceModel: DefaultServerContainersModel

                    sorters: [
                        RoleSorter { roleName: "isInstalled"; sortOrder: Qt.DescendingOrder }
                    ]
                }

                Component.onCompleted: updateContainersModelFilters()
            }
        }
    }

    SheetType {
        id: protocolSelectionDrawer

        expandedHeight: Math.min(windowHeight * 0.9,
                                 48 + 16 + protocolDrawerHeader.implicitHeight + 32
                                 + protocolDrawerListView.contentHeight + protocolDrawerListView.bottomMargin)

        ColumnLayout {
            id: protocolDrawerContainer

            anchors.fill: parent

            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 48

                IconButtonType {
                    id: protocolDrawerBackButton

                    x: 4
                    y: 0
                    icon.source: "qrc:/images/controls/arrow-left.svg"
                    Accessible.name: qsTr("Back")

                    onClicked: protocolSelectionDrawer.close()
                }
            }

            SectionHeaderType {
                id: protocolDrawerHeader

                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 32

                headerText: qsTr("VPN protocol")
            }

            ListViewType {
                id: protocolDrawerListView

                Layout.fillWidth: true
                Layout.fillHeight: true

                leftMargin: 16
                rightMargin: 16
                bottomMargin: 16 + PageController.safeAreaBottomMargin

                model: root.apiAvailableProtocols

                delegate: RadioItemType {
                    id: protocolDrawerRadioButton

                    width: protocolDrawerListView.width - protocolDrawerListView.leftMargin - protocolDrawerListView.rightMargin

                    showSeparator: index < protocolDrawerListView.count - 1

                    text: root.protocolDisplayName(modelData)

                    checked: modelData === root.apiCurrentProtocol

                    onClicked: {
                        protocolSelectionDrawer.close()

                        if (modelData === root.apiCurrentProtocol) {
                            return
                        }

                        if (ConnectionController.isConnected || ConnectionController.isConnectionInProgress) {
                            PageController.showNotificationMessage(qsTr("Cannot change protocol during active connection"))
                            return
                        }

                        PageController.showBusyIndicator(true)
                        const server = ServersUiController.defaultServerId
                        const previous = root.apiCurrentProtocol
                        let updated = false
                        try {
                            ServersUiController.setProcessedServerId(server)
                            SubscriptionUiController.setCurrentProtocol(server, modelData)
                            updated = SubscriptionUiController.updateServiceFromGateway(server, "", "", true)
                        } finally {
                            PageController.showBusyIndicator(false)
                            if (!updated) SubscriptionUiController.setCurrentProtocol(server, previous)
                            root.updateApiProtocolState()
                        }
                    }
                }
            }
        }
    }
}
