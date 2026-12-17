import QtQuick

Item {
    id: root
    property var modelDataList: []
    property int selectedIndex: -1
    property string selectedValue: ""
    property real uiScale: 1.0
    property string monoFont: "monospace"
    property int maxVisibleHeight: 340 * uiScale
    property color bgMaskColor: "#1d1b20"
    property color accentColor: "#d0bcff"
    property color accentStrong: "#4a4459"
    property color accentContainer: "#e0dde6"
    property color cardColor: "#2b2830"
    property bool isLightTheme: false

    signal itemPicked(int index, var item)

    implicitWidth: 520 * uiScale
    implicitHeight: Math.min(maxVisibleHeight, listView.contentHeight)

    readonly property real outerRadius: 22 * uiScale

    ListView {
        id: listView
        anchors.fill: parent
        clip: true
        interactive: true
        spacing: 4 * root.uiScale
        model: root.modelDataList
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 2000

        property real targetY: 0
        NumberAnimation {
            id: scrollAnim
            target: listView
            property: "contentY"
            to: listView.targetY
            duration: 240
            easing.type: Easing.OutCubic
        }

        delegate: Item {
            id: rowWrap
            width: listView.width
            height: 68 * root.uiScale

            readonly property bool isFirst: index === 0
            readonly property bool isLast: index === listView.count - 1
            readonly property bool isSelected: (root.selectedIndex === index) || (root.selectedValue !== "" && (modelData.title === root.selectedValue || modelData.device === root.selectedValue))

            property color cardColor: isSelected
                                      ? (root.isLightTheme ? root.accentContainer : root.accentStrong)
                                      : (rowArea.containsMouse ? (root.isLightTheme ? "#ece8f2" : Qt.lighter(root.cardColor, 1.2)) : (root.isLightTheme ? "#ffffff" : root.cardColor))
            Behavior on cardColor { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
            onCardColorChanged: bgCanvas.requestPaint()

            Item {
                id: cardContainer
                anchors.fill: parent
                scale: rowArea.pressed ? 0.982 : 1.0
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }

                Canvas {
                    id: bgCanvas
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var w = width
                        var h = height
                        var outerR = Math.min(h / 2, root.outerRadius)
                        var innerR = 8 * root.uiScale

                        var tl = rowWrap.isFirst ? outerR : innerR
                        var tr = rowWrap.isFirst ? outerR : innerR
                        var bl = rowWrap.isLast ? outerR : innerR
                        var br = rowWrap.isLast ? outerR : innerR

                        ctx.fillStyle = rowWrap.cardColor
                        ctx.beginPath()
                        ctx.moveTo(tl, 0)
                        ctx.lineTo(w - tr, 0)
                        ctx.quadraticCurveTo(w, 0, w, tr)
                        ctx.lineTo(w, h - br)
                        ctx.quadraticCurveTo(w, h, w - br, h)
                        ctx.lineTo(bl, h)
                        ctx.quadraticCurveTo(0, h, 0, h - bl)
                        ctx.lineTo(0, tl)
                        ctx.quadraticCurveTo(0, 0, tl, 0)
                        ctx.closePath()
                        ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                }

                Item {
                    anchors.fill: parent
                    anchors.leftMargin: 22 * root.uiScale
                    anchors.rightMargin: 22 * root.uiScale

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: rightLbl.left
                        anchors.rightMargin: 12 * root.uiScale
                        spacing: 3 * root.uiScale

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: modelData.title || ""
                            color: root.isLightTheme ? "#1d1b20" : "#ffffff"
                            font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                            font.pixelSize: Math.round(16 * root.uiScale)
                            font.weight: isSelected ? Font.Bold : Font.Medium
                        }

                        Text {
                            visible: (modelData.subtitle || "") !== ""
                            width: parent.width
                            elide: Text.ElideRight
                            text: modelData.subtitle || ""
                            color: root.isLightTheme ? "#49454f" : "#cac4d0"
                            font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                            font.pixelSize: Math.round(13 * root.uiScale)
                        }
                    }

                    Text {
                        id: rightLbl
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        text: modelData.rightText || ""
                        color: isSelected ? root.accentColor : (root.isLightTheme ? "#49454f" : "#cac4d0")
                        font.family: root.monoFont
                        font.pixelSize: Math.round(14 * root.uiScale)
                        font.weight: Font.Medium
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                }

                MouseArea {
                    id: rowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedIndex = index
                        root.selectedValue = modelData.title || ""
                        root.itemPicked(index, modelData)
                    }
                }
            }
        }
    }

    WheelHandler {
        target: null
        onWheel: function(event) {
            if (listView.contentHeight <= listView.height) return
            var maxY = listView.contentHeight - listView.height
            var base = scrollAnim.running ? listView.targetY : listView.contentY
            var next = Math.max(0, Math.min(maxY, base - event.angleDelta.y * 0.9))
            listView.targetY = next
            scrollAnim.restart()
        }
    }

    Canvas {
        z: 10
        anchors.top: parent.top
        anchors.left: parent.left
        width: root.outerRadius
        height: root.outerRadius
        property color maskColor: root.bgMaskColor
        onMaskColorChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = maskColor
            ctx.beginPath()
            ctx.moveTo(0, 0)
            ctx.lineTo(width, 0)
            ctx.arc(width, height, width, -Math.PI / 2, Math.PI, true)
            ctx.closePath()
            ctx.fill()
        }
        onWidthChanged: requestPaint()
    }

    Canvas {
        z: 10
        anchors.top: parent.top
        anchors.right: parent.right
        width: root.outerRadius
        height: root.outerRadius
        property color maskColor: root.bgMaskColor
        onMaskColorChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = maskColor
            ctx.beginPath()
            ctx.moveTo(width, 0)
            ctx.lineTo(0, 0)
            ctx.arc(0, height, width, -Math.PI / 2, 0, false)
            ctx.closePath()
            ctx.fill()
        }
        onWidthChanged: requestPaint()
    }

    Canvas {
        z: 10
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: root.outerRadius
        height: root.outerRadius
        property color maskColor: root.bgMaskColor
        onMaskColorChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = maskColor
            ctx.beginPath()
            ctx.moveTo(0, height)
            ctx.lineTo(width, height)
            ctx.arc(width, 0, width, Math.PI / 2, Math.PI, false)
            ctx.closePath()
            ctx.fill()
        }
        onWidthChanged: requestPaint()
    }

    Canvas {
        z: 10
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: root.outerRadius
        height: root.outerRadius
        property color maskColor: root.bgMaskColor
        onMaskColorChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = maskColor
            ctx.beginPath()
            ctx.moveTo(width, height)
            ctx.lineTo(0, height)
            ctx.arc(0, 0, width, Math.PI / 2, 0, true)
            ctx.closePath()
            ctx.fill()
        }
        onWidthChanged: requestPaint()
    }
}
