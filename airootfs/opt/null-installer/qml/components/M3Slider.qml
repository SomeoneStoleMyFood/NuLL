import QtQuick

Item {
    id: root
    property real minimumValue: 0
    property real maximumValue: 100
    property real value: 50
    property real stepSize: 1
    property real uiScale: 1.0
    property color accentStrong: "#6750a4"
    property color accentColor: "#d0bcff"

    signal moved(real newValue)

    implicitWidth: 320 * uiScale
    implicitHeight: 40 * uiScale

    readonly property real norm: (maximumValue > minimumValue)
                                 ? Math.max(0, Math.min(1, (value - minimumValue) / (maximumValue - minimumValue)))
                                 : 0

    readonly property real handleX: norm * (width - handle.width)

    // Active track (left)
    Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, root.handleX - 4 * root.uiScale)
        height: 14 * root.uiScale
        radius: 7 * root.uiScale
        color: root.accentStrong
    }

    // Inactive track (right)
    Rectangle {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, root.width - (root.handleX + handle.width + 4 * root.uiScale))
        height: 14 * root.uiScale
        radius: 7 * root.uiScale
        color: "#36343b"

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 5 * root.uiScale
            anchors.verticalCenter: parent.verticalCenter
            width: 4 * root.uiScale
            height: 4 * root.uiScale
            radius: width / 2
            color: root.accentColor
        }
    }

    // Vertical pill handle
    Rectangle {
        id: handle
        x: root.handleX
        anchors.verticalCenter: parent.verticalCenter
        width: dragArea.pressed ? (4 * root.uiScale) : (6 * root.uiScale)
        height: dragArea.pressed ? (38 * root.uiScale) : (dragArea.containsMouse ? (36 * root.uiScale) : (32 * root.uiScale))
        radius: width / 2
        color: root.accentColor

        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function updateFromX(mx) {
            var ratio = Math.max(0, Math.min(1, mx / root.width))
            var raw = root.minimumValue + ratio * (root.maximumValue - root.minimumValue)
            var stepped = Math.round(raw / root.stepSize) * root.stepSize
            var clamped = Math.max(root.minimumValue, Math.min(root.maximumValue, stepped))
            if (clamped !== root.value) {
                root.value = clamped
                root.moved(clamped)
            }
        }

        onPressed: function(mouse) { updateFromX(mouse.x) }
        onPositionChanged: function(mouse) { if (pressed) updateFromX(mouse.x) }
    }
}
