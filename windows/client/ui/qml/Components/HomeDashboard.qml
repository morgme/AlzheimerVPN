import QtQuick
import QtQuick.Layouts
import Style 1.0
import "../Controls2"
import "../Controls2/TextTypes"

ColumnLayout {
    id: root

    readonly property bool measuring: AmneziaStyle.expressive && live && visible
                                      && Qt.application.state === Qt.ApplicationActive && AmneziaStyle.preferences.measureLatency
    property int latency: 0
    readonly property string latencyLabel: latency > 0 ? latency + (ru ? qsTr(" мс") : qsTr(" ms"))
                                                      : latency === -2 ? (ru ? "Тайм-аут" : "Timed out")
                                                      : latency < 0 ? (ru ? "Недоступно" : "Unavailable")
                                                                    : (ru ? "Проверка…" : "Testing…")
    readonly property bool overlayOpen: options.visible || reload.visible
    signal reloadRequested(bool config)
    property bool refreshing: false
    readonly property bool tcp: AmneziaStyle.preferences.useTcpProbe && (protocol.toLowerCase() === "awg" || stats.activeProtocol === "AmneziaWG" || stats.activeProtocol === "WireGuard") && protocol.toLowerCase() !== "vless"
    property string protocol: ""
    readonly property string routeKey: measuring ? JSON.stringify([ServersUiController.defaultServerId,
        ServersUiController.currentLocationCode, protocol, tcp, stats.start]) : ""
    onRouteKeyChanged: {
        latency = 0
        if (AmneziaStyle.expressive) {
            SettingsController.setLatencyActive(false, false)
            restartProbe.stop()
            if (measuring) restartProbe.start()
        }
    }
    Timer {
        id: restartProbe
        interval: 180
        onTriggered: if (root.measuring) SettingsController.setLatencyActive(true, root.tcp)
    }
    Component.onDestruction: if (measuring) SettingsController.setLatencyActive(false, false)
    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    readonly property bool live: ConnectionController.isConnected && !ConnectionController.isConnectionInProgress
    readonly property var stats: AmneziaStyle.dashboard
    readonly property bool locked: live && stats.locked === true
    property real clock: 0
    property real synced: 0
    readonly property int elapsed: live && stats.start && stats.now >= stats.start
                                   ? Math.max(0, Math.floor((stats.now - stats.start + clock - synced) / 1000)) : 0

    spacing: 0

    function sync() {
        if (!AmneziaStyle.expressive || !visible || Qt.application.state !== Qt.ApplicationActive) return
        SettingsController.requestDashboard()
    }

    function duration(n) {
        return [Math.floor(n / 3600), Math.floor(n / 60) % 60, n % 60]
                .map(function(v) { return v < 10 ? "0" + v : "" + v }).join(":")
    }

    Component.onCompleted: {
        refresh.restart()
        if (measuring) restartProbe.restart()
    }
    Connections {
        target: Qt.application
        function onStateChanged() {
            if (Qt.application.state === Qt.ApplicationActive && root.visible) refresh.restart()
        }
    }
    onLiveChanged: if (visible) refresh.restart()
    onVisibleChanged: if (visible) refresh.restart(); else refresh.stop()
    onStatsChanged: if (stats.now) synced = clock = Date.now()
    Timer {
        id: refresh
        interval: 350
        onTriggered: root.sync()
    }
    Timer {
        interval: 1000
        repeat: true
        running: root.live && root.visible && Qt.application.state === Qt.ApplicationActive
        onTriggered: {
            root.clock = Date.now()
            if (root.measuring && !restartProbe.running) {
                root.latency = SettingsController.latencyMs()
                if (!AmneziaStyle.windows && root.latency === 0 && root.clock - root.synced > 12000) {
                    SettingsController.setLatencyActive(true, root.tcp)
                    root.sync()
                }
            }
            if (root.clock - root.synced >= (root.stats.start ? 30000 : 3000)) root.sync()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Image {
            Layout.preferredWidth: AmneziaStyle.windows ? 30 : 36
            Layout.preferredHeight: AmneziaStyle.windows ? 30 : 36
            source: "qrc:/images/alz.svg"
            sourceSize: Qt.size(120, 120)
        }
        H3TextType {
            Layout.fillWidth: true
            text: qsTr("AlzheimerVPN")
            font.weight: 500
            font.pixelSize: AmneziaStyle.windows ? 17 : 19
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 12
            maximumLineCount: 1
        }
        IconButtonType {
            visible: ServersUiController.isDefaultServerFromApi
            enabled: !root.refreshing && !ConnectionController.isConnectionInProgress
            icon.source: "qrc:/images/controls/refresh-cw.svg"
            Accessible.name: root.ru ? "Обновить API" : "Refresh API"
            onClicked: reload.open()
        }
        IconButtonType {
            icon.source: "qrc:/images/controls/settings-2.svg"
            Accessible.name: root.ru ? qsTr("Оформление, задержка и защита") : qsTr("Appearance, latency and protection")
            background: Rectangle {
                radius: 22
                color: AmneziaStyle.color.bgSurfaceAlt
            }
            onClicked: { root.sync(); options.open() }
        }
    }

    SheetType {
        id: reload
        defaultColor: AmneziaStyle.plumPanel
        expandedHeight: reloadActions.implicitHeight + 46 + PageController.safeAreaBottomMargin
        ColumnLayout {
            id: reloadActions
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
            spacing: 12
            H3TextType { text: root.ru ? "Обновление API" : "Refresh API" }
            BodyTextType {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: AmneziaStyle.color.textSecondary
                text: root.ru ? "Неофициальный клиент. Частые запросы могут временно ограничить доступ к Premium."
                              : "Unofficial client. Frequent requests may temporarily restrict Premium access."
            }
            ListItemType {
                Layout.fillWidth: true
                text: root.ru ? "Обновить подписку" : "Refresh subscription"
                subtitle: root.ru ? "Запросить страны, устройства и срок действия" : "Fetch locations, devices and expiry"
                maximumLineCount: 4
                onClicked: { reload.close(); root.reloadRequested(false) }
            }
            ListItemType {
                Layout.fillWidth: true
                text: root.ru ? "Перезагрузить конфигурацию API" : "Reload API configuration"
                subtitle: root.live ? (root.ru ? "Сначала отключите VPN" : "Disconnect VPN first")
                                    : (root.ru ? "Заново получить параметры подключения" : "Request fresh connection settings")
                enabled: !root.live && !ConnectionController.isConnectionInProgress
                maximumLineCount: 4
                onClicked: { reload.close(); root.reloadRequested(true) }
            }
        }
    }

    SheetType {
        id: options
        defaultColor: AmneziaStyle.plumPanel
        expandedHeight: controls.implicitHeight + 42 + PageController.safeAreaBottomMargin
        ColumnLayout {
            id: controls
            anchors.top: parent.top
            anchors.topMargin: 16
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 16
            PaletteChooser { Layout.fillWidth: true }
            ListItemType {
                Layout.fillWidth: true
                visible: !AmneziaStyle.windows
                text: qsTr("Kill Switch")
                subtitle: root.locked ? (root.ru ? qsTr("Блокировка включена") : qsTr("Lockdown enabled"))
                          : (root.ru ? qsTr("В Android включите постоянную VPN и блокировку подключений без VPN.")
                                     : qsTr("In Android, enable Always-on VPN and Block connections without VPN."))
                maximumLineCount: 4
                trailingIconSource: "qrc:/images/controls/external-link.svg"
                onClicked: SettingsController.openAndroidVpnSettings()
            }
            SessionMetrics { Layout.fillWidth: true }
            SwitchType {
                Layout.fillWidth: true
                text: root.ru ? "Измерять задержку" : "Measure latency"
                checked: AmneziaStyle.preferences.measureLatency
                onToggled: AmneziaStyle.preferences.measureLatency = checked
            }
            SwitchType {
                visible: AmneziaStyle.preferences.measureLatency
                Layout.fillWidth: true
                text: root.ru ? "TCP для AmneziaWG и WireGuard" : "TCP for AmneziaWG and WireGuard"
                checked: AmneziaStyle.preferences.useTcpProbe
                onToggled: AmneziaStyle.preferences.useTcpProbe = checked
            }
            ButtonType {
                visible: root.measuring
                Layout.fillWidth: true
                variant: ButtonType.Tonal
                text: root.latency === 0 ? root.latencyLabel : (root.ru ? "Измерить снова" : "Test again")
                enabled: root.latency !== 0
                onClicked: {
                    root.latency = 0
                    SettingsController.setLatencyActive(false, false)
                    restartProbe.restart()
                }
            }
            SmallTextType {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: AmneziaStyle.windows ? (root.ru ? "Время соединения с www.gstatic.com с учётом DNS. При раздельном туннелировании маршрут зависит от настроек Windows." : "Connection time to www.gstatic.com including DNS. With split tunneling the route depends on Windows settings.") : root.ru ? "Через VPN до www.gstatic.com. TCP измеряет установку соединения, HTTPS — время ответа сайта. Для VLESS используется HTTPS. Медиана трёх замеров."
                              : "Via VPN to www.gstatic.com. TCP measures connection setup, HTTPS measures website response. VLESS uses HTTPS. Median of three samples."
            }
        }
    }
}
