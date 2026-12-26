import QtQuick
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

ColumnLayout {
    id: root

    readonly property string customFlag: AmneziaStyle.flags[ServersUiController.defaultServerId] || ""
    readonly property string code: AmneziaStyle.expressive ? ServersUiController.currentLocationCode : ""
    readonly property var info: AmneziaStyle.localInfo(ServersUiController.defaultServerId, code)
    readonly property string activeLocation: ServersUiController.defaultServerId + "/" + code + "/" + (info.name || "") + "/" + (info.flag || "")
    function highlightSelection() {
        if (visible && AmneziaStyle.expressive && AmneziaStyle.motion) changedLocation.restart()
    }
    onActiveLocationChanged: Qt.callLater(root.highlightSelection)
    onProtocolTextChanged: Qt.callLater(root.highlightSelection)
    NumberAnimation on scale {
        id: changedLocation
        running: false
        from: 0.98
        to: 1
        duration: 240
        easing.type: Easing.OutCubic
    }
    property bool expanded: false
    property bool pressed: false
    property bool outdatedWarningVisible: false
    property bool protocolSelectionVisible: false
    property bool protocolSelectable: false
    property string protocolText

    signal expandRequested()
    signal serverInfoRequested()
    signal protocolSelectionRequested()


    spacing: 0

    RowLayout {
        Layout.topMargin: AmneziaStyle.windows ? 6 : 16
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter

        spacing: 10

        Image {
            visible: AmneziaStyle.expressive && root.customFlag !== ""
            Layout.preferredWidth: 30
            Layout.preferredHeight: 23
            source: visible ? "qrc:/countriesFlags/images/flagKit/" + root.customFlag + ".svg" : ""
            sourceSize: Qt.size(90, 69)
        }

        H1TextType {
            font.pixelSize: AmneziaStyle.windows ? 20 : AmneziaStyle.expressive ? 24 : 30
            Layout.maximumWidth: root.width - 32 - (root.customFlag ? 40 : 0) - (chevron.visible ? chevron.width + 10 : 0)

            maximumLineCount: 1
            wrapMode: Text.NoWrap
            elide: Qt.ElideRight

            text: ServersUiController.defaultServerName
            horizontalAlignment: Qt.AlignHCenter
        }

        IconButtonType {
            id: chevron

            visible: !root.expanded

            hoverEnabled: false
            down: pressed || root.pressed
            size: IconButtonType.Small
            icon.source: "qrc:/images/controls/chevron-down.svg"

            onClicked: root.expandRequested()
        }
    }

    GridLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignHCenter
        Layout.leftMargin: 14
        Layout.rightMargin: 14
        Layout.topMargin: AmneziaStyle.windows ? 4 : 8
        Layout.bottomMargin: AmneziaStyle.windows ? 10 : 18
        columns: AmneziaStyle.expressive && !root.expanded && root.width > 520 ? 2 : 1
        columnSpacing: 8
        rowSpacing: AmneziaStyle.windows ? 4 : 6
        RowLayout {
            Layout.fillWidth: true
            Layout.maximumWidth: Math.min(implicitWidth,root.width - 36)
            Layout.alignment: Qt.AlignHCenter
            spacing: 8
        HomeInfoButton {
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 0
            Layout.leftMargin: 0
            Layout.rightMargin: 0
            Layout.bottomMargin: 0

            enabled: root.code !== "" || ServersUiController.defaultServerImagePathCollapsed !== ""

            largeText: true
            maximumLineCount: 2
            text: root.info.name || ServersUiController.defaultServerDescriptionCollapsed
            leftImageSource: root.info.picture || (root.info.flag ? "qrc:/countriesFlags/images/flagKit/" + root.info.flag + ".svg" : ServersUiController.defaultServerImagePathCollapsed)
            leftImageColor: AmneziaStyle.color.transparent
            leftImageWidth: 28
            leftImageHeight: 21
            rightImageSource: enabled ? (root.expanded ? "qrc:/images/controls/chevron-down.svg" : "qrc:/images/controls/chevron-right.svg") : ""

            onClicked: root.serverInfoRequested()
        }
        IconButtonType {
            visible: !!root.code
            icon.source: "qrc:/images/controls/edit-3.svg"
            Accessible.name: LanguageUiController.currentLanguageName === "Русский" ? "Изменить локацию" : "Edit location"
            background: Rectangle {
                radius: height/2
                color: AmneziaStyle.color.bgStateLayerAccent
                border.color: Qt.alpha(AmneziaStyle.accent,0.35)
            }
            onClicked: AmneziaStyle.editLocation(ServersUiController.defaultServerId, root.code, ServersUiController.defaultServerDescriptionCollapsed, ServersUiController.defaultServerImagePathCollapsed)
        }
        }

        HomeInfoButton {
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            Layout.alignment: Qt.AlignHCenter
            Layout.leftMargin: 0
            Layout.rightMargin: 0
            Layout.bottomMargin: 0

            visible: root.protocolSelectionVisible
            enabled: root.protocolSelectable

            largeText: !AmneziaStyle.expressive
            text: root.protocolText
            leftImageSource: AmneziaStyle.expressive ? "" : "qrc:/images/controls/arrow-left-right.svg"
            leftImageColor: AmneziaStyle.color.iconSecondary
            rightImageSource: enabled ? "qrc:/images/controls/chevron-down.svg" : ""

            onClicked: root.protocolSelectionRequested()
        }
    }

    NotificationType {
        Layout.fillWidth: true
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        Layout.bottomMargin: 16

        visible: root.outdatedWarningVisible

        variant: NotificationType.Warning
        text: qsTr("AmneziaWG 2.0 is outdated and no longer supported. Continued use requires a fresh installation of the AmneziaWG 3.1 container.")
    }

}
