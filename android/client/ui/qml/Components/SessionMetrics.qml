import QtQuick
import QtQuick.Layouts
import Style 1.0
import "../Controls2/TextTypes"

RowLayout {
    id: root
    readonly property var info: AmneziaStyle.dashboard
    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    readonly property bool live: ConnectionController.isConnected && !!info.start && info.now >= info.start
    readonly property real elapsed: live ? info.now - info.start : 0
    readonly property real total: (info.duration || 0) + (live ? Math.max(0, info.now - info.last) : 0)
    readonly property var labels: ru ? [qsTr("В сети"), qsTr("Сеансы"), qsTr("Сеанс")]
                                    : [qsTr("Online"), qsTr("Sessions"), qsTr("Current")]
    readonly property var values: [AmneziaStyle.usageTime(total), String(info.sessions || 0), live ? AmneziaStyle.usageTime(elapsed) : "—"]
    spacing: 4
    Repeater {
        model: 3
        delegate: Rectangle {
            required property int index
            Layout.fillWidth: true
            Layout.preferredWidth: 100
            Layout.preferredHeight: 76
            radius: 8
            topLeftRadius: index === 0 ? 25 : 8
            bottomLeftRadius: topLeftRadius
            topRightRadius: index === 2 ? 25 : 8
            bottomRightRadius: topRightRadius
            color: index === 0 ? AmneziaStyle.plumFill : AmneziaStyle.plumBase
            Column {
                anchors.centerIn: parent
                width: parent.width - 12
                spacing: 2
                SmallTextType {
                    width: parent.width
                    text: root.labels[index]
                    horizontalAlignment: Text.AlignHCenter
                    color: index === 0 ? "#FFFFFF" : AmneziaStyle.color.textSecondary
                    font.pixelSize: 12
                }
                H3TextType {
                    width: parent.width
                    text: root.values[index]
                    horizontalAlignment: Text.AlignHCenter
                    color: index === 0 ? "#FFFFFF" : AmneziaStyle.color.textPrimary
                    maximumLineCount: 1
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 11
                    font.pixelSize: 20
                }
            }
        }
    }
}
