import QtQuick

Item {
    id: root
    property bool showBack: false
    property string backText: "Back"
    property string nextText: "Next"
    property string nextIcon: "\ue5c8"
    property string backIcon: "\ue5c4"
    property string iconFontFamily: ""
    property real uiScale: 1.0
    property color containerColor: "#e8def8"
    property color fgColor: "#1d1b20"

    signal backClicked()
    signal nextClicked()

    implicitHeight: 50 * uiScale
    implicitWidth: (showBack ? (backBtn.width + 4 * uiScale) : 0) + nextBtn.width

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4 * root.uiScale

        // Left half-pill (Back)
        Item {
            id: backBtn
            visible: root.showBack
            width: 124 * root.uiScale
            height: 50 * root.uiScale
            scale: backArea.pressed ? 0.94 : 1.0
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }

            property color btnColor: backArea.pressed ? Qt.darker(root.containerColor, 1.12) : (backArea.containsMouse ? Qt.lighter(root.containerColor, 1.06) : root.containerColor)
            Behavior on btnColor { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
            onBtnColorChanged: backCanvas.requestPaint()

            property real innerR: backArea.pressed ? (height / 2) : (backArea.containsMouse ? 8 * root.uiScale : 4 * root.uiScale)
            Behavior on innerR { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            onInnerRChanged: backCanvas.requestPaint()

            Canvas {
                id: backCanvas
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    var w = width
                    var h = height
                    var outerR = h / 2
                    var ir = backBtn.innerR

                    ctx.fillStyle = backBtn.btnColor
                    ctx.beginPath()
                    ctx.moveTo(outerR, 0)
                    ctx.lineTo(w - ir, 0)
                    ctx.quadraticCurveTo(w, 0, w, ir)
                    ctx.lineTo(w, h - ir)
                    ctx.quadraticCurveTo(w, h, w - ir, h)
                    ctx.lineTo(outerR, h)
                    ctx.arc(outerR, outerR, outerR, Math.PI / 2, -Math.PI / 2, false)
                    ctx.closePath()
                    ctx.fill()
                }
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
            }

            Row {
                anchors.centerIn: parent
                spacing: 6 * root.uiScale
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.backIcon
                    color: root.fgColor
                    font.family: root.iconFontFamily
                    font.pixelSize: Math.round(18 * root.uiScale)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.backText
                    color: root.fgColor
                    font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                    font.pixelSize: Math.round(14 * root.uiScale)
                    font.weight: Font.Medium
                }
            }

            MouseArea {
                id: backArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.backClicked()
            }
        }

        // Right half-pill (Next / Summary)
        Item {
            id: nextBtn
            width: 140 * root.uiScale
            height: 50 * root.uiScale
            scale: nextArea.pressed ? 0.94 : 1.0
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }

            property color btnColor: nextArea.pressed ? Qt.darker(root.containerColor, 1.12) : (nextArea.containsMouse ? Qt.lighter(root.containerColor, 1.06) : root.containerColor)
            Behavior on btnColor { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
            onBtnColorChanged: nextCanvas.requestPaint()

            property real leftR: (!root.showBack || nextArea.pressed) ? (height / 2) : (nextArea.containsMouse ? 8 * root.uiScale : 4 * root.uiScale)
            Behavior on leftR { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            onLeftRChanged: nextCanvas.requestPaint()

            Canvas {
                id: nextCanvas
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    var w = width
                    var h = height
                    var outerR = h / 2
                    var lr = nextBtn.leftR

                    ctx.fillStyle = nextBtn.btnColor
                    ctx.beginPath()
                    ctx.moveTo(lr, 0)
                    ctx.lineTo(w - outerR, 0)
                    ctx.arc(w - outerR, outerR, outerR, -Math.PI / 2, Math.PI / 2, false)
                    ctx.lineTo(lr, h)
                    ctx.quadraticCurveTo(0, h, 0, h - lr)
                    ctx.lineTo(0, lr)
                    ctx.quadraticCurveTo(0, 0, lr, 0)
                    ctx.closePath()
                    ctx.fill()
                }
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
            }

            Row {
                anchors.centerIn: parent
                spacing: 6 * root.uiScale
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.nextIcon
                    color: root.fgColor
                    font.family: root.iconFontFamily
                    font.pixelSize: Math.round(18 * root.uiScale)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.nextText
                    color: root.fgColor
                    font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                    font.pixelSize: Math.round(14 * root.uiScale)
                    font.weight: Font.Medium
                }
            }

            MouseArea {
                id: nextArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.nextClicked()
            }
        }
    }
}
