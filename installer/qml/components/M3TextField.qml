import QtQuick

Item {
    id: root
    property string label: "Label"
    property string text: ""
    property string supportingText: ""
    property int maxLength: 0
    property bool pillStyle: false
    property bool passwordMode: false
    property bool showPassword: false
    property string leadingIcon: ""
    property string iconFontFamily: ""
    property real uiScale: 1.0
    property color accentColor: "#d0bcff"
    property color accentStrong: "#6750a4"
    property color surfaceColor: "#322f35"
    property color cardColor: "#2b2830"
    property color borderColor: "#49454f"

    implicitWidth: 380 * uiScale
    implicitHeight: (supportingText !== "" || maxLength > 0) ? 78 * uiScale : 56 * uiScale

    Rectangle {
        id: box
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 56 * uiScale
        radius: root.pillStyle ? (28 * uiScale) : (12 * uiScale)
        color: root.pillStyle ? root.surfaceColor : root.cardColor
        border.width: input.activeFocus ? Math.max(1.5, 2 * root.uiScale) : 1
        border.color: input.activeFocus ? root.accentColor : root.borderColor

        Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on border.width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: input.forceActiveFocus()
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 16 * root.uiScale
            anchors.rightMargin: 12 * root.uiScale
            spacing: 12 * root.uiScale

            Text {
                visible: root.leadingIcon !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: root.leadingIcon
                color: input.activeFocus ? root.accentColor : "#cac4d0"
                font.family: root.iconFontFamily
                font.pixelSize: Math.round(22 * root.uiScale)
                Behavior on color { ColorAnimation { duration: 160 } }
            }

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                       - (root.leadingIcon !== "" ? (34 * root.uiScale) : 0)
                       - (eyeBtn.visible ? (34 * root.uiScale) : 0)
                       - (clearBtn.visible ? (34 * root.uiScale) : 0)
                height: parent.height

                Text {
                    id: lbl
                    anchors.left: parent.left
                    y: (input.activeFocus || input.text.length > 0) ? (7 * root.uiScale) : ((parent.height - height) / 2)
                    text: root.label
                    color: input.activeFocus ? root.accentColor : "#cac4d0"
                    font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                    font.pixelSize: (input.activeFocus || input.text.length > 0) ? Math.round(11 * root.uiScale) : Math.round(15 * root.uiScale)

                    Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on font.pixelSize { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 180 } }
                }

                TextInput {
                    id: input
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: 25 * root.uiScale
                    height: 24 * root.uiScale
                    text: root.text
                    echoMode: (root.passwordMode && !root.showPassword) ? TextInput.Password : TextInput.Normal
                    maximumLength: root.maxLength > 0 ? root.maxLength : 32767
                    color: "#ffffff"
                    selectionColor: root.accentStrong
                    selectedTextColor: "#ffffff"
                    font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                    font.pixelSize: Math.round(15 * root.uiScale)
                    clip: true
                    onTextChanged: {
                        if (root.text !== text) root.text = text
                    }
                    Connections {
                        target: root
                        function onTextChanged() {
                            if (input.text !== root.text) input.text = root.text
                        }
                    }
                }
            }

            Item {
                id: eyeBtn
                visible: root.passwordMode
                anchors.verticalCenter: parent.verticalCenter
                width: 24 * root.uiScale
                height: 24 * root.uiScale

                Text {
                    anchors.centerIn: parent
                    text: root.showPassword ? "\ue8f5" : "\ue8f4"
                    color: root.showPassword ? root.accentColor : "#cac4d0"
                    font.family: root.iconFontFamily
                    font.pixelSize: Math.round(20 * root.uiScale)
                    Behavior on color { ColorAnimation { duration: 160 } }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.showPassword = !root.showPassword
                }
            }

            Item {
                id: clearBtn
                visible: input.text.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 24 * root.uiScale
                height: 24 * root.uiScale

                Text {
                    anchors.centerIn: parent
                    text: "\ue5c9"
                    color: "#cac4d0"
                    font.family: root.iconFontFamily
                    font.pixelSize: Math.round(20 * root.uiScale)
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        input.text = ""
                        root.text = ""
                    }
                }
            }
        }
    }

    Text {
        visible: root.supportingText !== ""
        anchors.top: box.bottom
        anchors.topMargin: 4 * root.uiScale
        anchors.left: box.left
        anchors.leftMargin: 16 * root.uiScale
        text: root.supportingText
        color: "#938f99"
        font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
        font.pixelSize: Math.round(12 * root.uiScale)
    }

    Text {
        visible: root.maxLength > 0
        anchors.top: box.bottom
        anchors.topMargin: 4 * root.uiScale
        anchors.right: box.right
        anchors.rightMargin: 16 * root.uiScale
        text: input.text.length + "/" + root.maxLength
        color: "#938f99"
        font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
        font.pixelSize: Math.round(12 * root.uiScale)
    }
}
