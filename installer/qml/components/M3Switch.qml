import QtQuick

Item {
    id: root
    property bool checked: false
    property real uiScale: 1.0
    property color activeTrack: "#6750a4"
    property color inactiveTrack: "#36343b"
    property color activeThumb: "#ffffff"
    property color inactiveThumb: "#938f99"

    signal toggled(bool value)

    implicitWidth: 56 * uiScale
    implicitHeight: 32 * uiScale

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? root.activeTrack : root.inactiveTrack
        border.width: root.checked ? 0 : Math.max(1, 2 * root.uiScale)
        border.color: "#938f99"

        Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Rectangle {
            id: thumb
            property real thumbSize: area.pressed ? (26 * root.uiScale) : (root.checked ? (24 * root.uiScale) : (16 * root.uiScale))
            width: area.pressed ? (30 * root.uiScale) : thumbSize
            height: thumbSize
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked
               ? (parent.width - width - 4 * root.uiScale)
               : (area.pressed ? 3 * root.uiScale : 8 * root.uiScale)
            color: root.checked ? root.activeThumb : root.inactiveThumb

            Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.checked = !root.checked
                root.toggled(root.checked)
            }
        }
    }
}
