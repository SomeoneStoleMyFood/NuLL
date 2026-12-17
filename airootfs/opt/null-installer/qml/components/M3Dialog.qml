import QtQuick

Item {
    id: root
    anchors.fill: parent
    visible: opacity > 0.01
    opacity: 0
    z: 100

    property string title: "Confirm"
    property string message: "Proceed?"
    property string cancelText: "Cancel"
    property string confirmText: "OK"
    property real uiScale: 1.0
    property color accentColor: "#d0bcff"
    property color cardColor: "#2b2830"
    property color borderColor: "#49454f"
    property color textColor: "#ffffff"
    property color subtleColor: "#cac4d0"

    signal cancelled()
    signal confirmed()

    function open() {
        opacity = 1
        card.scale = 1.0
    }

    function close() {
        opacity = 0
        card.scale = 0.92
    }

    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        color: "#80000000"
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.85, 420 * root.uiScale)
        height: col.height + 48 * root.uiScale
        radius: 28 * root.uiScale
        color: root.cardColor
        border.width: 1
        border.color: root.borderColor
        scale: 0.92

        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        Column {
            id: col
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 24 * root.uiScale
            spacing: 16 * root.uiScale

            Text {
                width: parent.width
                text: root.title
                color: root.textColor
                font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                font.pixelSize: Math.round(22 * root.uiScale)
                font.weight: Font.Medium
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: root.message
                color: root.subtleColor
                font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                font.pixelSize: Math.round(14 * root.uiScale)
                lineHeight: 1.35
            }

            Row {
                anchors.right: parent.right
                spacing: 16 * root.uiScale

                Text {
                    text: root.cancelText
                    color: root.accentColor
                    font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                    font.pixelSize: Math.round(14 * root.uiScale)
                    font.weight: Font.Medium
                    padding: 8 * root.uiScale

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.close()
                            root.cancelled()
                        }
                    }
                }

                Text {
                    text: root.confirmText
                    color: root.accentColor
                    font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                    font.pixelSize: Math.round(14 * root.uiScale)
                    font.weight: Font.Bold
                    padding: 8 * root.uiScale

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.close()
                            root.confirmed()
                        }
                    }
                }
            }
        }
    }
}
