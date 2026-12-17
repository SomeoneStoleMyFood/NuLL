import QtQuick

Rectangle {
    id: root
    property int minimumValue: 0
    property int maximumValue: 32
    property int value: 8
    property string unit: "GB"
    property real uiScale: 1.0
    property string fontFamily: "Inter, Noto Sans, DejaVu Sans, sans-serif"
    property color accentColor: "#d0bcff"
    property color cardColor: "#2b2830"
    property color borderColor: "#49454f"

    signal valueEdited(int val)

    implicitWidth: 108 * uiScale
    implicitHeight: 116 * uiScale
    radius: 20 * uiScale
    color: root.cardColor
    border.width: 1
    border.color: root.borderColor
    clip: true

    property real rollOffset: 0
    property int lastDirection: 1

    function formatVal(v) {
        return v < 10 ? ("0" + v) : ("" + v)
    }

    function step(delta) {
        var next = Math.max(minimumValue, Math.min(maximumValue, value + delta))
        if (next !== value) {
            lastDirection = delta > 0 ? 1 : -1
            value = next
            valueEdited(next)
            rollAnim.restart()
        }
    }

    onValueChanged: {
        rollAnim.restart()
    }

    NumberAnimation {
        id: rollAnim
        target: root
        property: "rollOffset"
        from: root.lastDirection * 18 * root.uiScale
        to: 0
        duration: 240
        easing.type: Easing.OutQuint
    }

    Column {
        anchors.centerIn: parent
        spacing: 0
        transform: Translate { y: root.rollOffset }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.value > root.minimumValue ? root.formatVal(root.value - 1) : " "
            color: "#938f99"
            font.family: root.fontFamily
            font.pixelSize: Math.round(20 * root.uiScale)
            opacity: 0.5
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4 * root.uiScale

            Text {
                id: mainNum
                text: root.formatVal(root.value)
                color: "#ffffff"
                font.family: root.fontFamily
                font.pixelSize: Math.round(36 * root.uiScale)
                font.weight: Font.Medium
            }

            Text {
                visible: root.unit !== ""
                anchors.baseline: mainNum.baseline
                text: root.unit
                color: root.accentColor
                font.family: root.fontFamily
                font.pixelSize: Math.round(13 * root.uiScale)
                font.weight: Font.Bold
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.value < root.maximumValue ? root.formatVal(root.value + 1) : " "
            color: "#938f99"
            font.family: root.fontFamily
            font.pixelSize: Math.round(20 * root.uiScale)
            opacity: 0.5
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.SizeVerCursor
        onWheel: function(wheel) {
            if (wheel.angleDelta.y > 0) root.step(-1)
            else if (wheel.angleDelta.y < 0) root.step(1)
        }
        onClicked: function(mouse) {
            if (mouse.y < height * 0.35) root.step(-1)
            else if (mouse.y > height * 0.65) root.step(1)
        }
    }
}
