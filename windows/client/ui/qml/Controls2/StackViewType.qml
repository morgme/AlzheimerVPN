import QtQuick
import QtQuick.Controls
import Style 1.0

StackView {
    id: root

    pushEnter: Transition {
        PropertyAnimation {
            property: "opacity"
            from: 0
            to:1
            duration: !AmneziaStyle.motion ? 0 : AmneziaStyle.expressive ? 140 : 200
        }
    }

    pushExit: Transition {
        PropertyAnimation {
            property: "opacity"
            from: 1
            to:0
            duration: !AmneziaStyle.motion ? 0 : AmneziaStyle.expressive ? 140 : 200
        }
    }

    popEnter: Transition {
        PropertyAnimation {
            property: "opacity"
            from: 0
            to:1
            duration: !AmneziaStyle.motion ? 0 : AmneziaStyle.expressive ? 140 : 200
        }
    }

    popExit: Transition {
        PropertyAnimation {
            property: "opacity"
            from: 1
            to:0
            duration: !AmneziaStyle.motion ? 0 : AmneziaStyle.expressive ? 140 : 200
        }
    }

    replaceEnter: Transition {
        PropertyAnimation {
            property: "opacity"
            from: 0
            to:1
            duration: !AmneziaStyle.motion ? 0 : AmneziaStyle.expressive ? 140 : 200
        }
    }

    replaceExit: Transition {
        PropertyAnimation {
            property: "opacity"
            from: 1
            to:0
            duration: !AmneziaStyle.motion ? 0 : AmneziaStyle.expressive ? 140 : 200
        }
    }
}
