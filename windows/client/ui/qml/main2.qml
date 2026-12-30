import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import PageEnum 1.0
import Style 1.0

import "Config"
import "Controls2"
import "Components"
import "Pages2"

Window  {
    id: root

    Connections {
        target: Qt.application
        function onStateChanged() {
            if (Qt.platform.os === "android") {
                if (Qt.application.state === Qt.ApplicationActive) {
                    root.visible = true
                }
            }
        }
    }

    // Hide the window immediately when Android Activity.onPause() fires so that
    // Qt's render loop stops before the EGL surface is disconnected.  This
    // prevents "QRhiGles2: Failed to make context current" and the resulting
    // black screen that appears after swiping home and returning.
    Connections {
        target: SettingsController
        function onDashboardReady(data) { AmneziaStyle.dashboard = data }
        function onActivityPaused() {
            if (Qt.platform.os === "android") root.visible = false
        }
        function onActivityResumed() {
            if (Qt.platform.os === "android") {
                root.visible = true
                root.refreshAppearance()
            }
        }
    }

    Loader {
        id: locationHost
        property string draft: ""
        FileDialog {
            id: desktopPhoto
            fileMode: FileDialog.OpenFile
            nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp)"]
            onAccepted: SettingsController.readDesktopFlag(selectedFile)
            onRejected: locationHost.restore("cancel")
        }
        function restore(value) {
            if (!draft) return
            const data = JSON.parse(draft)
            draft = ""
            attempts = 0
            active = true
            item.editor.restoreDraft(data, value)
        }
        Connections {
            target: SettingsController
            function onDesktopFlagReady(value) { locationHost.restore(value) }
        }
        property int attempts: 0
        onDraftChanged: AmneziaStyle.selectingImage = draft.length > 0
        readonly property bool ready: visible && Window.window && Window.window.visible && Window.window.active && width > 0 && height > 0
        function recover() {
            if (ready && !draft && AmneziaStyle.expressive)
                draft = SettingsController.flagDraft()
        }
        Component.onCompleted: recover()
        onReadyChanged: recover()
        Timer {
            interval: 160
            repeat: true
            running: !AmneziaStyle.windows && locationHost.ready && locationHost.draft.length > 0 && !locationHost.active
            onTriggered: {
                const value = SettingsController.takeFlagResult(++locationHost.attempts >= 125)
                if (!value) return
                locationHost.restore(value)
            }
        }
        active: false
        anchors.fill: parent
        sourceComponent: Item {
            property alias editor: locationEditor
            LocationEditor {
                id: locationEditor
                onImageRequested: function(data) {
                    if (locationHost.draft) return
                    locationHost.draft = JSON.stringify(data)
                    // Unload the sheet before Android pauses the window. No Popup
                    // transition or grab from the previous instance can dismiss the new one.
                    Qt.callLater(function() {
                        AmneziaStyle.editorVisible = false
                        locationHost.active = false
                        if (AmneziaStyle.windows) desktopPhoto.open()
                        else SettingsController.chooseFlag(locationHost.draft)
                    })
                }
                onVisibleChanged: AmneziaStyle.editorVisible = visible
            }
        }
    }
    Connections {
        target: AmneziaStyle
        function onEditLocation(account, code, label, icon) {
            if (locationHost.draft) return
            locationHost.active = true
            locationHost.item.editor.editLocation(account, code, label, icon)
        }
    }

    visible: !GC.isDesktop()
    width: GC.screenWidth
    height: AmneziaStyle.windows && Screen.desktopAvailableHeight > 0 ? Math.min(GC.screenHeight, Screen.desktopAvailableHeight - 48) : GC.screenHeight
    minimumWidth: GC.isDesktop() ? 360 : 0
    minimumHeight: AmneziaStyle.windows && Screen.desktopAvailableHeight > 0 ? Math.min(640, Math.max(480, Screen.desktopAvailableHeight - 48)) : GC.isDesktop() ? 640 : 0
    maximumWidth: 600
    maximumHeight: 800

    flags: Qt.platform.os === "ios" ? (Qt.Window | Qt.ExpandedClientAreaHint) : Qt.Window

    color: AmneziaStyle.color.bgBase

    onClosing: function(close) {
        close.accepted = false
        PageController.closeWindow()
    }

    onSceneGraphError: function(error, message) {
        // Prevent qFatal crash on Android when EGL context is lost
        console.warn("Scene graph error:", error, message)
    }

    title: Qt.application.name

    function refreshAppearance() {
        if (AmneziaStyle.expressive) SettingsController.requestDashboard()
    }

    Component.onCompleted: refreshAppearance()

    Loader {
        active: AmneziaStyle.windows
        sourceComponent: QtObject {
            id: usage
            property bool connected: ConnectionController.isConnected
            property double began: 0
            property double last: 0
            property string country: ""
            property string protocol: ""
            property bool ready: false
            property var totals: AmneziaStyle.settingsMap(AmneziaStyle.preferences.windowsUsage)
            function update() {
                if (!ready) return
                const tick = SettingsController.desktopUsageTick(connected, began, last)
                const now = tick.now
                const data = totals
                function add(total, increment) {
                    const base = Number.isSafeInteger(total) && total >= 0 ? total : 0
                    return Math.min(Number.MAX_SAFE_INTEGER, base + increment)
                }
                if (!data.countries) data.countries = {}
                if (!data.protocols) data.protocols = {}
                const start = tick.start
                if (start) {
                    began = last = now
                    const raw = ServersUiController.currentLocationCode || ""
                    country = /^[A-Za-z]{2}$/.test(raw) ? raw.toUpperCase() : "_"
                    protocol = ServersUiController.defaultServerDefaultContainerName || "_"
                    if (ServersUiController.isDefaultServerFromApi) {
                        const key = SubscriptionUiController.currentProtocol(ServersUiController.defaultServerId)
                        if (key === "awg") protocol = "AmneziaWG"
                        if (key === "vless") protocol = "VLESS"
                    }
                    data.sessions = add(data.sessions, 1)
                }
                if (tick.save) {
                    const dt = tick.delta
                    data.duration = add(data.duration, dt)
                    for (const [group,key] of [[data.countries,country],[data.protocols,protocol]]) {
                        const entry = group[key] || {name:key,duration:0,sessions:0}
                        if (start && group === data.countries && key !== "_")
                            entry.name = AmneziaStyle.localInfo(ServersUiController.defaultServerId,key).name || ServersUiController.defaultServerDescriptionCollapsed || key
                        entry.duration = add(entry.duration, dt)
                        if (start) entry.sessions = add(entry.sessions, 1)
                        group[key] = entry
                    }
                    last = now
                    AmneziaStyle.preferences.windowsUsage = JSON.stringify(data)
                    if (!connected) {
                        began = 0
                        country = protocol = ""
                    }
                }
                AmneziaStyle.dashboard = Object.assign({},data,{now:now,start:began,last:last,
                    activeCountry:country,activeProtocol:protocol})
            }
            Component.onCompleted: { ready = true; update() }
            onConnectedChanged: update()
            property Timer checkpoint: Timer {
                interval: 10000
                repeat: true
                running: usage.connected
                onTriggered: usage.update()
            }
            property Connections shutdown: Connections {
                target: Qt.application
                function onAboutToQuit() { usage.update() }
            }
        }
    }

    Loader {
        active: Qt.platform.os === "android"
        source: "Components/GamepadLoader.qml"
    }

    Connections {
        target: PageController

        function onRaiseMainWindow() {
            root.show()
            root.raise()
            root.requestActivate()
        }

        function onHideMainWindow() {
            root.hide()
        }

        function onShowErrorMessage(errorMessage) {
            popupErrorMessage.show(errorMessage)
        }

        function onShowNotificationMessage(message) {
            popupNotificationMessage.show(message)
        }

        function onShowPassphraseRequestDrawer() {
            privateKeyPassphraseDrawer.open()
        }

        function onGoToPageSettingsBackup() {
            PageController.goToPage(PageEnum.PageSettingsBackup)
        }

        function onShowBusyIndicator(visible) {
            busyIndicator.visible = visible
            PageController.disableControls(visible)
        }

    }

    Connections {
        target: SettingsController

        function onChangeSettingsFinished(finishedMessage) {
            PageController.showNotificationMessage(finishedMessage)
        }
    }

    PageStart {
        id: pageStart
        width: root.width
        height: root.height

        focus: true
    }

    SnackbarType {
        id: popupNotificationMessage

        bottomOffset: Math.max(PageController.safeAreaBottomMargin, pageStart.tabBarHeight - 4)

        duration: 3000
    }

    SnackbarType {
        id: popupErrorMessage

        bottomOffset: Math.max(PageController.safeAreaBottomMargin, pageStart.tabBarHeight - 4)

        closable: true
        duration: 0
    }

    CaptchaDialogType {
        id: captchaDialog

        onCaptchaSolved: function(captchaId, solution) {
            PageController.showBusyIndicator(true)
            Qt.callLater(function() {
                SubscriptionUiController.onCaptchaSolved(captchaId, solution)
            })
        }

        onRefreshCaptchaRequested: function() {
            SubscriptionUiController.onRefreshCaptchaRequested()
        }
    }

    SheetType {
        id: privateKeyPassphraseDrawer

        property bool isCloseByUser: false

        expandedHeight: windowHeight * 0.35 + PageController.safeAreaBottomMargin + PageController.imeHeight

        onAboutToShow: {
            PageController.showBusyIndicator(false)
        }

        onOpened: {
            passphrase.textField.text = ""
            passphrase.textField.forceActiveFocus()
        }

        onAboutToHide: {
            if (privateKeyPassphraseDrawer.isCloseByUser === false) {
                privateKeyPassphraseDrawer.isCloseByUser = true
                PageController.passphraseRequestDrawerClosed("")
            }

            if (passphrase.textField.text !== "") {
                PageController.showBusyIndicator(true)
            }
        }

        ColumnLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 16
            anchors.leftMargin: 16
            anchors.rightMargin: 16

            TextFieldType {
                id: passphrase

                Layout.fillWidth: true
                headerText: qsTr("Private key passphrase")
                passwordToggle: true
            }

            ButtonType {
                id: saveButton
                variant: ButtonType.Secondary

                Layout.fillWidth: true

                text: qsTr("Save")

                onClicked: {
                    privateKeyPassphraseDrawer.isCloseByUser = true
                    privateKeyPassphraseDrawer.close()
                    PageController.passphraseRequestDrawerClosed(passphrase.textField.text)
                }
            }
        }
    }

    QuestionDrawer {
        id: questionDrawer
    }

    SubscriptionExpiredDrawer {
        id: subscriptionExpiredDrawer
    }

    Connections {
        target: PageController

        function onUnsupportedConnectDrawerRequested() {
            root.showUnsupportedConnectDrawer()
        }
    }

    Connections {
        target: SubscriptionUiController

        function onSubscriptionExpiredOnServer() {
            subscriptionExpiredDrawer.open()
        }

        function onCaptchaRequired(captchaId, captchaImageBase64, hint) {
            if (captchaDialog.opened) {
                PageController.showBusyIndicator(false)
            }
            captchaDialog.captchaId = captchaId
            captchaDialog.captchaImageBase64 = captchaImageBase64
            captchaDialog.hint = hint
            captchaDialog.open()
        }

        function onCaptchaFlowDismissRequested() {
            PageController.showBusyIndicator(false)
            captchaDialog.close()
        }

        function onErrorOccurred(error) {
            if (captchaDialog.opened) {
                PageController.showBusyIndicator(false)
            }
        }
    }

    Connections {
        target: SubscriptionUiController

        function onRenewalLinkReceived(url) {
            Qt.openUrlExternally(url)
        }
    }

    LoadingOverlayType {
        id: busyIndicator

        anchors.centerIn: parent
        z: 1

        blurSource: pageStart
    }

    function showUnsupportedConnectDrawer() {
        let headerText = qsTr("This subscription format is no longer supported")
        let descriptionText = qsTr("This legacy Amnezia subscription type can no longer be used to connect in this application version.\nRemove the server from the app to continue.")
        let yesButtonText = qsTr("Continue")
        let noButtonText = qsTr("Cancel")

        let yesButtonFunction = function() {
            if (ConnectionController.isConnected) {
                PageController.showNotificationMessage(qsTr("Cannot remove server during active connection"))
                return
            }

            PageController.showBusyIndicator(true)
            InstallController.removeServer(ServersUiController.defaultServerId)
            PageController.showBusyIndicator(false)
        }
        let noButtonFunction = function() {
        }

        showQuestionDrawer(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction)
    }

    Connections {
        target: Dialogs

        function onQuestionRequested(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction) {
            root.showQuestionDrawer(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction)
        }
    }

    function showQuestionDrawer(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction) {
        questionDrawer.headerText = headerText
        questionDrawer.descriptionText = descriptionText
        questionDrawer.yesButtonText = yesButtonText
        questionDrawer.noButtonText = noButtonText

        questionDrawer.yesButtonFunction = function() {
            questionDrawer.close()
            if (yesButtonFunction && typeof yesButtonFunction === "function") {
                yesButtonFunction()
            }
        }
        questionDrawer.noButtonFunction = function() {
            questionDrawer.close()
            if (noButtonFunction && typeof noButtonFunction === "function") {
                noButtonFunction()
            }
        }
        questionDrawer.open()
    }

    FileDialog {
        id: mainFileDialog
        objectName: "mainFileDialog"

        property bool isSaveMode: false

        fileMode: isSaveMode ? FileDialog.SaveFile : FileDialog.OpenFile

        onAccepted: SystemController.fileDialogClosed(true)
        onRejected: SystemController.fileDialogClosed(false)
    }

}
