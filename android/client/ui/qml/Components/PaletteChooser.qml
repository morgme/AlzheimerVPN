import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import Style 1.0
import "../Controls2"
import "../Controls2/TextTypes"

ColumnLayout {
    id: root
    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    readonly property var labels: [qsTr("Amnezia Dark"), ru ? qsTr("Фиолетовый") : qsTr("Purple"),
                                   ru ? qsTr("Синий") : qsTr("Blue"), ru ? qsTr("Зелёный") : qsTr("Green"),
                                   ru ? qsTr("Оранжевый") : qsTr("Orange"), qsTr("Monet")]
    spacing: 12
    SwitchType {
        Layout.fillWidth: true
        text: root.ru ? qsTr("Светлая тема") : qsTr("Light theme")
        checked: AmneziaStyle.preferences.lightMode
        onToggled: AmneziaStyle.preferences.lightMode = checked
    }
    SwitchType {
        Layout.fillWidth: true
        text: root.ru ? qsTr("Меньше движения") : qsTr("Reduce motion")
        checked: !AmneziaStyle.motion
        enabled: !AmneziaStyle.dashboard.reduceMotion
        onToggled: AmneziaStyle.preferences.reduceMotion = checked
    }

    RowLayout {
        Layout.fillWidth: true
        H3TextType {
            Layout.fillWidth: true
            text: root.ru ? qsTr("Цвет темы") : qsTr("Theme color")
        }
        BodyTextType {
            Layout.maximumWidth: root.width * 0.52
            text: root.labels[AmneziaStyle.selected]
            color: AmneziaStyle.color.textAccent
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: AmneziaStyle.palette
            delegate: IconButtonType {
                required property int index
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 44
                Layout.minimumWidth: 32
                Layout.preferredHeight: 54
                visible: index !== 5 || !!AmneziaStyle.dashboard.monet
                Accessible.name: root.labels[index]
                Accessible.checked: index === AmneziaStyle.selected
                contentItem: Item {
                    IconImage {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        visible: index === AmneziaStyle.selected || index === 5
                        source: index === AmneziaStyle.selected ? "qrc:/images/controls/check.svg" : "qrc:/images/controls/smartphone.svg"
                        color: AmneziaStyle.color.iconTertiary
                    }
                }
                background: Rectangle {
                    radius: parent.down ? 8 : index === AmneziaStyle.selected ? 16 : width / 2
                    color: modelData
                    border.width: index === AmneziaStyle.selected ? 3 : 0
                    border.color: AmneziaStyle.color.textPrimary
                    Behavior on radius { NumberAnimation { duration: AmneziaStyle.motion ? 180 : 0; easing.type: Easing.OutCubic } }
                }
                onClicked: AmneziaStyle.preferences.paletteIndex = index
            }
        }
    }
}
