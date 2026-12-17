import QtQuick

Item {
    id: root
    property string text: "Install"
    property string iconGlyph: "\ue2c4"
    property string iconFontFamily: ""
    property real uiScale: 1.0
    property color baseColor: "#4a4459"
    property color hoverColor: "#5a536c"
    property color pressColor: "#3c3749"
    property color textColor: "#ffffff"
    property real baseRadius: 28 * uiScale
    property real hoverRadius: 14 * uiScale

    signal clicked()

    implicitWidth: 240 * uiScale
    implicitHeight: 72 * uiScale

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: area.pressed ? (height / 2) : (area.containsMouse ? root.hoverRadius : root.baseRadius)
        color: area.pressed ? root.pressColor : (area.containsMouse ? root.hoverColor : root.baseColor)
        scale: area.pressed ? 0.94 : 1.0

        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Row {
            anchors.centerIn: parent
            spacing: 10 * root.uiScale

            Text {
                visible: root.iconGlyph !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: root.iconGlyph
                color: root.textColor
                font.family: root.iconFontFamily
                font.pixelSize: Math.round(24 * root.uiScale)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.text
                color: root.textColor
                font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                font.pixelSize: Math.round(20 * root.uiScale)
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }
}
