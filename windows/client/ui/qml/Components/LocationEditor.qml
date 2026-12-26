import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Style 1.0
import "../Controls2"
import "../Controls2/TextTypes"

SheetType {
    id: root
    signal imageRequested(var draft)
    property string account
    property string code
    property string original
    property string originalIcon
    property string flag
    property string picture
    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    onAboutToShow: flags.positionViewAtBeginning()
    defaultColor: AmneziaStyle.plumPanel
    expandedHeight: form.implicitHeight + 42 + PageController.safeAreaBottomMargin + PageController.imeHeight
    function editLocation(id, key, label, icon) {
        loadError = ""
        account = id
        code = key
        original = label
        originalIcon = icon
        const info = AmneziaStyle.localInfo(id,key)
        nameInput.textField.text = info.name || label
        nameInput.textField.cursorPosition = 0
        city.textField.text = info.city || ""
        city.textField.cursorPosition = 0
        flag = info.flag || ""
        picture = info.picture || ""
        flagSearch.textField.clear()
        flags.positionViewAtBeginning()
        open()
    }
    onClosed: Qt.inputMethod.hide()
    property string loadError: ""
    function chooseImage() {
        Qt.inputMethod.hide()
        imageRequested({account: account, code: code, label: original, icon: originalIcon,
                        name: nameInput.textField.text, city: city.textField.text,
                        search: flagSearch.textField.text, flag: flag, picture: picture})
    }
    function restoreDraft(draft, value) {
        account = draft.account
        code = draft.code
        original = draft.label
        originalIcon = draft.icon
        nameInput.textField.text = draft.name
        city.textField.text = draft.city
        flagSearch.textField.text = draft.search
        flag = draft.flag
        picture = draft.picture
        if (value.startsWith("data:image/png;base64,")) {
            picture = value
            flag = ""
        } else if (value !== "cancel") {
            loadError = ru ? "Не удалось открыть фото. Попробуйте другое изображение." : "Could not open this photo. Try another image."
        }
        open()
    }
    ColumnLayout {
        id: form
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: AmneziaStyle.windows ? 14 : 18 }
        spacing: AmneziaStyle.windows ? 8 : 12
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Image {
                Layout.preferredWidth: 54
                Layout.preferredHeight: 42
                fillMode: Image.PreserveAspectFit
                source: root.picture || (root.flag ? "qrc:/countriesFlags/images/flagKit/" + root.flag + ".svg" : root.originalIcon)
                sourceSize: Qt.size(140,108)

                onSourceChanged: if (visible && AmneziaStyle.motion) imagePop.restart()
                NumberAnimation on scale { id: imagePop; from: 0.72; to: 1; duration: AmneziaStyle.motion ? 300 : 0; easing.type: Easing.OutBack }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                H3TextType {
                    Layout.fillWidth: true
                    text: nameInput.textField.text.trim() || root.original
                    textFormat: Text.PlainText
                    maximumLineCount: 3
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                }
                SmallTextType {
                    Layout.fillWidth: true
                    text: (root.ru ? "Исходная локация · " : "Original location · ") + root.original
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
            }
        }
        TextFieldType {
            id: nameInput
            Layout.fillWidth: true
            headerText: root.ru ? "Название страны" : "Country name"
            textField.maximumLength: 60
            clearable: true
        }
        TextFieldType {
            id: city
            Layout.fillWidth: true
            headerText: root.ru ? "Регион или город" : "Region or city"
            textField.maximumLength: 48
            clearable: true
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            TextFieldType {
                id: flagSearch
                Layout.fillWidth: true
                placeholderText: root.ru ? "Поиск флага по коду · FI, DE, JP" : "Flag code · FI, DE, JP"
                textField.maximumLength: 2
                clearable: true
            }
            GridView {
                id: flags
                Layout.fillWidth: true
                Layout.preferredHeight: AmneziaStyle.windows ? 106 : 128
                clip: true
                reuseItems: true
                cacheBuffer: 62
                cellWidth: width / Math.max(1, Math.floor(width / 62))
                cellHeight: AmneziaStyle.windows ? 52 : 62
                readonly property var codes: root.visible && AmneziaStyle.expressive ? SettingsController.flagCodes() : []
                model: [""].concat(codes.filter(code => code.startsWith(flagSearch.textField.text.trim().toUpperCase())))
                delegate: AbstractButton {
                    required property string modelData
                    width: flags.cellWidth - 4
                    height: flags.cellHeight - 4
                    padding: 4
                    Accessible.name: modelData || qsTr("Auto")
                    background: Rectangle {
                        radius: 16
                        color: root.flag === modelData && !root.picture ? AmneziaStyle.color.bgSelected : AmneziaStyle.color.bgSurface
                    }
                    contentItem: Column {
                        spacing: 2
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            asynchronous: true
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
                    onClicked: { root.flag = modelData; root.picture = "" }
                }
            }
        }


        ButtonType {
            Layout.fillWidth: true
            variant: ButtonType.Secondary
            text: root.ru ? "Выбрать фото с устройства" : "Choose from device"
            onClicked: root.chooseImage()
        }
        SmallTextType {
            visible: root.loadError !== ""
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.loadError
            color: AmneziaStyle.color.statusDestructive
        }
        GridLayout {
            columns: width < 295 ? 1 : 2
            Layout.fillWidth: true
            ButtonType {
                Layout.fillWidth: true
                text: root.ru ? "Сохранить локально" : "Save locally"
                onClicked: {
                    const title = nameInput.textField.text.trim()
                    const value = { name: title === root.original ? "" : title, city: city.textField.text.trim(), flag: root.flag, picture: root.picture }
                    AmneziaStyle.changeLocation(root.account, root.code, value.name || value.city || value.flag || value.picture ? value : null)
                    root.close()
                }
            }
            ButtonType {
                Layout.alignment: Qt.AlignHCenter
                variant: ButtonType.Text
                text: root.ru ? "Сбросить" : "Reset"
                onClicked: { AmneziaStyle.changeLocation(root.account,root.code,null); root.close() }
            }
        }
        SmallTextType {
            Layout.fillWidth: true
            text: root.ru ? "Видно только на этом устройстве. Адрес сервера не изменится." : "Only on this device. Server address stays the same."
        }
    }
}
