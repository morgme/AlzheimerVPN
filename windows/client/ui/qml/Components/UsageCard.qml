import QtQuick
import QtQuick.Layouts
import Style 1.0
import "../Controls2"
import "../Controls2/TextTypes"

Rectangle {
    id: root
    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    readonly property var info: AmneziaStyle.dashboard
    readonly property bool active: ConnectionController.isConnected && !!info.start && info.now >= info.start
    readonly property real extra: active ? Math.max(0, info.now - info.last) : 0
    readonly property real total: (info.duration || 0) + extra
    property bool protocols: false
    property bool expanded: false
    readonly property var rows: {
        const group = (protocols ? info.protocols : info.countries) || {}
        const current = protocols ? info.activeProtocol : info.activeCountry
        return Object.keys(group).map(function(key) {
            const item = group[key]
            const live = active && current === key
            let title = item.name || key
            if (key === "_") title = ru ? "Без локации" : "Unspecified"
            if (protocols && key === "XRay") title = "XRay / VLESS"
            return { title: title, live: live, elapsed: (item.duration || 0) + (live ? extra : 0), sessions: item.sessions || 0 }
        }).sort((a,b) => b.elapsed - a.elapsed)
    }
    implicitHeight: body.implicitHeight + 36
    onProtocolsChanged: if (visible && AmneziaStyle.motion) switchGroup.restart()
    NumberAnimation {
        id: switchGroup
        target: body
        property: "opacity"
        from: 0.72
        to: 1
        duration: 200
        easing.type: Easing.OutCubic
    }
    color: AmneziaStyle.plumPanel
    border.color: AmneziaStyle.color.borderSoft
    border.width: 1
    radius: 26
    ColumnLayout {
        id: body
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 18 }
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            H3TextType { Layout.fillWidth: true; text: root.ru ? "Статистика VPN" : "VPN usage" }
            SmallTextType { visible: root.width > 310; text: root.ru ? "На устройстве" : "On device"; color: AmneziaStyle.color.textTertiary }
        }
        SessionMetrics { Layout.fillWidth: true }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: root.ru ? ["Страны","Протоколы"] : ["Countries","Protocols"]
                delegate: ButtonType {
                    required property int index
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 100
                    size: ButtonType.Medium
                    text: modelData
                    variant: root.protocols === (index === 1) ? ButtonType.Primary : ButtonType.Tonal
                    onClicked: { root.protocols = index === 1; root.expanded = false }
                }
            }
        }
        SmallTextType {
            Layout.fillWidth: true
            visible: !root.rows.length
            wrapMode: Text.WordWrap
            text: root.ru ? "Разбивка появится после первого подключения в этой версии. Прежние сеансы входят в общее время."
                          : "Breakdown starts with your first connection in this version. Previous sessions count toward the total."
        }
        Repeater {
            model: root.expanded ? root.rows.length : Math.min(4,root.rows.length)
            delegate: ColumnLayout {
                id: row
                required property int index
                readonly property var entry: root.rows[index] || ({title:"",sessions:0,elapsed:0})
                Layout.fillWidth: true
                spacing: 5
                RowLayout {
                    Layout.fillWidth: true
                    Rectangle {
                        visible: !!row.entry.live
                        width: 8; height: 8; radius: 4
                        color: AmneziaStyle.color.statusSuccess
                    }
                    BodyTextType {
                        Layout.fillWidth: true
                        text: row.entry.title
                        textFormat: Text.PlainText
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                    }
                    SmallTextType {
                        text: AmneziaStyle.usageTime(row.entry.elapsed)
                        color: AmneziaStyle.color.textAccent
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 6
                    radius: 3
                    color: AmneziaStyle.color.bgBase
                    Rectangle {
                        height: parent.height
                        width: parent.width * Math.min(1,row.entry.elapsed / Math.max(1,root.total))
                        radius: 3
                        color: AmneziaStyle.accent
                        Behavior on width { NumberAnimation {duration: AmneziaStyle.motion ? 240 : 0; easing.type: Easing.OutCubic} }
                    }
                }
                SmallTextType {
                    color: AmneziaStyle.color.textTertiary
                    text: (root.ru ? "Сеансов · " : "Sessions · ") + row.entry.sessions + "    " +
                          Math.round(100*row.entry.elapsed/Math.max(1,root.total)) + "%"
                }
            }
        }
        ButtonType {
            visible: root.rows.length > 4
            Layout.fillWidth: true
            size: ButtonType.Medium
            variant: ButtonType.Text
            text: root.expanded ? (root.ru ? "Свернуть" : "Collapse") : (root.ru ? "Показать все" : "Show all") + " · " + root.rows.length
            onClicked: root.expanded = !root.expanded
        }
        SmallTextType {
            Layout.fillWidth: true
            visible: root.rows.length > 0
            wrapMode: Text.WordWrap
            color: AmneziaStyle.color.textTertiary
            text: AmneziaStyle.windows ? (root.ru ? "Учитывается время подключения при запущенном клиенте." : "Includes time connected while the client is running.") : root.ru ? "Доли от общего времени VPN. Сеансы до 2206 учтены только в итоге." : "Share of total VPN time. Sessions before 2206 appear only in totals."
        }
    }
}
