import QtQuick

Item {
    id: root
    property var imageUrls: []
    property int currentIndex: 0
    property real uiScale: 1.0
    property color bgMaskColor: "#1d1b20"
    property color cardBgColor: "#2b2830"
    property color iconTintColor: "#7a7485"

    implicitWidth: 640 * uiScale
    implicitHeight: 220 * uiScale
    clip: true

    readonly property int totalCount: Math.max(6, imageUrls.length)
    readonly property real gap: 8 * uiScale
    readonly property real cornerR: 26 * uiScale

    readonly property real w0: (width - gap * 3) * 0.35
    readonly property real w1: (width - gap * 3) * 0.35
    readonly property real w2: (width - gap * 3) * 0.18
    readonly property real w3: (width - gap * 3) * 0.09

    readonly property real x0: 0
    readonly property real x1: w0 + gap
    readonly property real x2: x1 + w1 + gap
    readonly property real x3: x2 + w2 + gap

    Timer {
        interval: 10000
        repeat: true
        running: root.visible
        onTriggered: {
            root.currentIndex = (root.currentIndex + 1) % root.totalCount
        }
    }

    Repeater {
        model: root.totalCount

        delegate: Item {
            id: cardItem
            readonly property int rel: (index - root.currentIndex + root.totalCount) % root.totalCount
            readonly property string imgUrl: (index < root.imageUrls.length) ? root.imageUrls[index] : ""

            readonly property real targetW: rel === 0 ? root.w0
                                         : (rel === 1 ? root.w1
                                         : (rel === 2 ? root.w2
                                         : (rel === 3 ? root.w3 : root.w3)))

            readonly property real targetX: rel === 0 ? root.x0
                                         : (rel === 1 ? root.x1
                                         : (rel === 2 ? root.x2
                                         : (rel === 3 ? root.x3
                                         : (rel === root.totalCount - 1 ? -root.w0 - root.gap : root.width + root.gap))))

            readonly property real targetOpacity: rel <= 3 ? 1.0 : 0.0

            property bool animatePos: rel <= 4 || rel === root.totalCount - 1

            x: targetX
            y: 0
            width: targetW
            height: root.height
            opacity: targetOpacity
            z: rel <= 3 ? (10 - rel) : 0

            Behavior on x {
                enabled: cardItem.animatePos
                NumberAnimation { duration: 620; easing.type: Easing.OutQuint }
            }
            Behavior on width {
                NumberAnimation { duration: 620; easing.type: Easing.OutQuint }
            }
            Behavior on opacity {
                NumberAnimation { duration: 360; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.fill: parent
                radius: root.cornerR
                color: root.cardBgColor
                clip: true
                scale: slotArea.pressed ? 0.97 : 1.0
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }

                Text {
                    visible: catImg.status !== Image.Ready
                    anchors.centerIn: parent
                    text: "\ue3f4"
                    color: root.iconTintColor
                    font.pixelSize: Math.round((cardItem.rel === 3 ? 20 : 42) * root.uiScale)
                }

                Image {
                    id: catImg
                    anchors.fill: parent
                    source: cardItem.imgUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    opacity: status === Image.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
                }

                Canvas {
                    z: 5
                    anchors.top: parent.top
                    anchors.left: parent.left
                    width: root.cornerR
                    height: root.cornerR
                    property color maskColor: root.bgMaskColor
                    onMaskColorChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = maskColor
                        ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(width, 0)
                        ctx.arc(width, height, width, -Math.PI / 2, Math.PI, true); ctx.closePath(); ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                }
                Canvas {
                    z: 5
                    anchors.top: parent.top
                    anchors.right: parent.right
                    width: root.cornerR
                    height: root.cornerR
                    property color maskColor: root.bgMaskColor
                    onMaskColorChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = maskColor
                        ctx.beginPath(); ctx.moveTo(width, 0); ctx.lineTo(0, 0)
                        ctx.arc(0, height, width, -Math.PI / 2, 0, false); ctx.closePath(); ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                }
                Canvas {
                    z: 5
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: root.cornerR
                    height: root.cornerR
                    property color maskColor: root.bgMaskColor
                    onMaskColorChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = maskColor
                        ctx.beginPath(); ctx.moveTo(0, height); ctx.lineTo(width, height)
                        ctx.arc(width, 0, width, Math.PI / 2, Math.PI, false); ctx.closePath(); ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                }
                Canvas {
                    z: 5
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: root.cornerR
                    height: root.cornerR
                    property color maskColor: root.bgMaskColor
                    onMaskColorChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = maskColor
                        ctx.beginPath(); ctx.moveTo(width, height); ctx.lineTo(0, height)
                        ctx.arc(0, 0, width, Math.PI / 2, 0, true); ctx.closePath(); ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                }

                MouseArea {
                    id: slotArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.currentIndex = (root.currentIndex + 1) % root.totalCount
                    }
                }
            }
        }
    }
}
