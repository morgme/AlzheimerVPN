import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

import "../Config"

SheetType {
    property string serverNameText

    id: root

    property string selectedFlag: ""
    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    onAboutToShow: {
        serverName.textField.text = root.serverNameText
        selectedFlag = AmneziaStyle.flags[ServersUiController.processedServerId] || ""
        flagSearch.textField.clear()
    }

    expandedHeight: content.implicitHeight + 16 + 8 + PageController.safeAreaBottomMargin + PageController.imeHeight

    ColumnLayout {
        id: content

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 16
        anchors.leftMargin: 16
        anchors.rightMargin: 16

        spacing: 24

        TextFieldType {
            id: serverName

            Layout.fillWidth: true
            headerText: qsTr("Server name")
            textField.text: root.serverNameText
            textField.maximumLength: 30
            checkEmptyText: true
        }

        ColumnLayout {
            visible: AmneziaStyle.expressive
            Layout.fillWidth: true
            spacing: 8

            TextFieldType {
                id: flagSearch
                Layout.fillWidth: true
                headerText: root.ru ? qsTr("Флаг сервера") : qsTr("Server flag")
                placeholderText: root.ru ? qsTr("Код страны, например DE") : qsTr("Country code, e.g. DE")
                textField.maximumLength: 2
                clearable: true
            }

            GridView {
                id: flags
                Layout.fillWidth: true
                Layout.preferredHeight: 132
                clip: true
                cellWidth: width / Math.max(1, Math.floor(width / 62))
                cellHeight: 62
                readonly property var codes: root.visible && AmneziaStyle.expressive ? SettingsController.flagCodes() : []
                model: [""].concat(codes.filter(code => code.startsWith(flagSearch.textField.text.trim().toUpperCase())))
                delegate: ButtonType {
                    required property string modelData
                    width: flags.cellWidth - 4
                    height: flags.cellHeight - 4
                    variant: ButtonType.Text
                    Accessible.name: modelData || qsTr("Auto")
                    background: Rectangle {
                        radius: 16
                        color: root.selectedFlag === modelData ? AmneziaStyle.color.bgSelected : AmneziaStyle.color.bgSurface
                    }
                    contentItem: Column {
                        spacing: 2
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 24
                            height: 18
                            source: modelData ? "qrc:/countriesFlags/images/flagKit/" + modelData + ".svg" : "qrc:/images/controls/globe-2.svg"
                            sourceSize: Qt.size(48, 36)
                        }
                        SmallTextType {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData || (root.ru ? qsTr("Авто") : qsTr("Auto"))
                        }
                    }
                    onClicked: root.selectedFlag = modelData
                }
            }
        }

        ButtonType {
            id: saveButton

            Layout.fillWidth: true

            text: qsTr("Save")

            onClicked: {
                if (serverName.textField.text === "") {
                    return
                }

                if (AmneziaStyle.expressive) AmneziaStyle.setFlag(ServersUiController.processedServerId, root.selectedFlag)
                if (serverName.textField.text !== root.serverNameText) {
                    ServersUiController.editServerName(ServersUiController.processedServerId, serverName.textField.text);
                }
                root.close()
            }
        }
    }
}
