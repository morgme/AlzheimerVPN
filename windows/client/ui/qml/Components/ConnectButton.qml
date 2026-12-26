import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import QtQuick.Controls.impl

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

Button {
    id: root

    property bool animate: true
    readonly property bool moving: AmneziaStyle.expressive && visible && animate && AmneziaStyle.motion
                                   && Qt.application.state === Qt.ApplicationActive
    readonly property bool details: AmneziaStyle.expressive && online && height >= 138
    readonly property color onFace: AmneziaStyle.expressive && online ? "#FFFFFF" : AmneziaStyle.color.textPrimary
    scale: moving && down ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: !root.moving ? 0 : root.down ? 85 : 210; easing.type: Easing.OutCubic } }
    property string sessionTime: ""
    property string latencyText: ""
    readonly property bool online: connected && !inProgress
    readonly property bool ru: LanguageUiController.currentLanguageName === "Русский"
    Accessible.name: text
    Accessible.description: online ? sessionTime + " " + latencyText : ""
    property bool connected: ConnectionController.isConnected
    property bool inProgress: ConnectionController.isConnectionInProgress

    implicitWidth: AmneziaStyle.windows ? 216 : AmneziaStyle.expressive ? 268 : 190
    implicitHeight: implicitWidth

    padding: 0
    hoverEnabled: true

    text: ConnectionController.connectionStateText

    Connections {
        target: ConnectionController

        function onPreparingConfig() {
            PageController.showNotificationMessage(qsTr("Unable to disconnect during configuration preparation"))
        }
    }

    QtObject {
        id: d

        readonly property real ringRadius: (Math.min(root.width, root.height) - 2) / 2
        readonly property color ringColor: root.connected && !root.inProgress ? AmneziaStyle.color.accentLight
                                                                               : AmneziaStyle.color.borderEmphasis
        readonly property int glowMargin: 24
    }

    background: Item {
        implicitWidth: 190
        implicitHeight: 190

        Loader {
            anchors.fill: parent
            active: !AmneziaStyle.expressive
            sourceComponent: Item {
                Item {
                    anchors.fill: parent

                    opacity: 0.1

                    Item {
                        id: diskSource

                        anchors.fill: parent
                        anchors.margins: -d.glowMargin

                        Shape {
                            anchors.fill: parent

                            preferredRendererType: Shape.CurveRenderer

                            ShapePath {
                                fillColor: AmneziaStyle.color.transparent
                                strokeColor: d.ringColor
                                strokeWidth: 1

                                PathAngleArc {
                                    centerX: diskSource.width / 2
                                    centerY: diskSource.height / 2
                                    radiusX: d.ringRadius
                                    radiusY: d.ringRadius
                                    startAngle: 0
                                    sweepAngle: 360
                                }
                            }
                        }
                    }

                    ShadowType {
                        anchors.fill: diskSource
                        z: -1

                        source: diskSource
                        color: AmneziaStyle.color.shadowGlow
                        blur: 6
                    }
                }

                Item {
                    anchors.fill: parent

                    RingGlowType {
                        anchors.fill: parent
                        anchors.margins: -d.glowMargin

                        color: d.ringColor
                        radius: d.ringRadius
                        startAngle: 100
                        sweepAngle: root.inProgress ? 160 : 360
                    }

                    Shape {
                        id: ringSource

                        anchors.fill: parent
                        anchors.margins: -d.glowMargin

                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            fillColor: AmneziaStyle.color.transparent
                            strokeColor: d.ringColor
                            strokeWidth: 2
                            capStyle: ShapePath.RoundCap

                            PathAngleArc {
                                centerX: ringSource.width / 2
                                centerY: ringSource.height / 2
                                radiusX: d.ringRadius
                                radiusY: d.ringRadius
                                startAngle: 100
                                sweepAngle: root.inProgress ? 160 : 360
                            }
                        }
                    }

                    RotationAnimator on rotation {
                        running: !AmneziaStyle.expressive && root.inProgress
                        from: 0
                        to: 360
                        loops: Animation.Infinite
                        duration: 1000
                    }
                }

            }
        }

        Item {
            id: flower
            anchors.fill: parent
            visible: AmneziaStyle.expressive
            // Keep the face fixed. Only the progress indicator rotates.
            IconImage {
                anchors.fill: parent
                source: "qrc:/images/bloom.svg"
                sourceSize: Qt.size(512,512)
                color: AmneziaStyle.accent
                opacity: root.inProgress ? 0.28 : root.online ? 0.23 : 0.12
                rotation: root.online ? 15 : 0
                Behavior on rotation { NumberAnimation { duration: root.moving ? 420 : 0; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: root.moving ? 200 : 0 } }
            }
            Item {
                anchors.centerIn: parent
                width: parent.width * 0.91
                height: width
                IconImage {
                    anchors.fill: parent
                    source: "qrc:/images/bloom.svg"
                    sourceSize: Qt.size(512,512)
                    color: AmneziaStyle.accent
                }
                IconImage {
                    anchors.fill: parent
                    anchors.margins: 2
                    source: "qrc:/images/bloom.svg"
                    sourceSize: Qt.size(512,512)
                    color: AmneziaStyle.plumBase
                }
                IconImage {
                    anchors.fill: parent
                    anchors.margins: 2
                    source: "qrc:/images/bloom.svg"
                    sourceSize: Qt.size(512,512)
                    color: AmneziaStyle.plumFill
                    opacity: root.online ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: root.moving && !AmneziaStyle.light ? 240 : 0; easing.type: Easing.OutCubic } }
                }
            }
            Item {
                anchors.fill: parent
                visible: root.inProgress
                RotationAnimator on rotation {
                    running: root.moving && root.inProgress
                    from: 0
                    to: 360
                    duration: 1560
                    loops: Animation.Infinite
                }
                Repeater {
                    model: 7
                    delegate: Item {
                        required property int index
                        anchors.fill: parent
                        rotation: -index * 7
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 9 - parent.index
                            height: width
                            y: 5 - width/2
                            radius: width/2
                            color: AmneziaStyle.accent
                            opacity: 1 - parent.index * 0.12
                        }
                    }
                }
            }
        }

        FocusRingType {
            radius: root.width / 2
            visible: root.visualFocus
        }
    }

    contentItem: Item {
        Item {
            anchors.centerIn: parent
            width: parent.width * (AmneziaStyle.expressive ? 0.74 : 0.9)
            height: parent.height
            ButtonTextType {
                id: statusLabel
                y: (parent.height - height) / 2 - (root.details ? (root.height >= 190 ? 23 : 17) : 0)
                Behavior on y { NumberAnimation { duration: root.moving ? 240 : 0; easing.type: Easing.OutCubic } }
                width: parent.width
                text: AmneziaStyle.expressive && root.online ? (root.ru ? qsTr("Подключено") : qsTr("Connected")) : root.text
                color: !AmneziaStyle.expressive && root.online ? AmneziaStyle.color.textAccent : root.onFace
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 11
                maximumLineCount: 1
                font.pixelSize: AmneziaStyle.expressive && !AmneziaStyle.windows ? 23 : 20
                font.weight: 500
                horizontalAlignment: Text.AlignHCenter
            }
            Text {
                id: timerText
                anchors.top: statusLabel.bottom
                anchors.topMargin: root.height >= 190 ? 5 : 2
                opacity: root.details ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: root.moving ? 210 : 0 } }
                width: parent.width
                text: root.sessionTime
                horizontalAlignment: Text.AlignHCenter
                color: "#FFFFFF"
                font.pixelSize: root.height >= 190 ? 16 : 12
                font.letterSpacing: 1
            }
            Text {
                anchors.top: timerText.bottom
                anchors.topMargin: 2
                visible: timerText.visible && root.latencyText !== ""
                opacity: timerText.opacity
                width: parent.width
                text: root.latencyText
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
                font.pixelSize: 14
                font.weight: 500
                color: "#FFFFFF"
                maximumLineCount: 1
                onTextChanged: if (visible && root.moving) latencyPulse.restart()
                NumberAnimation on scale {
                    id: latencyPulse
                    running: false
                    from: 0.91
                    to: 1
                    duration: 210
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    onClicked: {
        ConnectionController.connectButtonClicked()
    }

    Keys.onEnterPressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
}
