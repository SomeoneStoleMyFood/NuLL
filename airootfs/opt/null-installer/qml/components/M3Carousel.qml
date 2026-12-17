import QtQuick

Item {
    id: root
    property var items: [
        { title: "Clean Base", subtitle: "Pure Arch Linux CLI", badge: "01" },
        { title: "Dev Stack", subtitle: "git, neovim, docker, ripgrep", badge: "02" },
        { title: "Gaming & Media", subtitle: "PipeWire, Mesa, Vulkan, Fonts", badge: "03" }
    ]
    property int currentIndex: 0
    property real uiScale: 1.0
    property string monoFont: "monospace"

    signal itemSelected(int index)

    implicitWidth: 480 * uiScale
    implicitHeight: 156 * uiScale

    readonly property real gap: 8 * uiScale
    readonly property real peekW: 58 * uiScale

    Row {
        anchors.fill: parent
        spacing: root.gap

        Repeater {
            model: root.items.length

            delegate: Rectangle {
                id: cardItem
                readonly property bool isCurrent: index === root.currentIndex
                readonly property bool isLeftPeek: index === root.currentIndex - 1
                readonly property bool isRightPeek: index === root.currentIndex + 1
                readonly property bool isShown: isCurrent || isLeftPeek || isRightPeek

                readonly property int peekCount: (root.currentIndex > 0 ? 1 : 0) + (root.currentIndex < root.items.length - 1 ? 1 : 0)
                readonly property real heroW: root.width - peekCount * (root.peekW + root.gap)

                width: isCurrent ? heroW : (isShown ? root.peekW : 0)
                height: root.height
                visible: width > 1
                clip: true
                radius: 24 * root.uiScale
                color: isCurrent ? "#2b2830" : (cardArea.containsMouse ? "#3c3747" : "#322f35")
                border.width: 1
                border.color: isCurrent ? "#6750a4" : "#49454f"
                scale: cardArea.pressed ? 0.96 : 1.0

                Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.OutQuint } }
                Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on border.color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }

                // Hero content
                Column {
                    anchors.centerIn: parent
                    width: Math.max(0, parent.width - 36 * root.uiScale)
                    spacing: 8 * root.uiScale
                    opacity: cardItem.isCurrent ? 1.0 : 0.0
                    visible: opacity > 0.02

                    Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.items[index].badge
                        color: "#d0bcff"
                        font.family: root.monoFont
                        font.pixelSize: Math.round(13 * root.uiScale)
                        font.weight: Font.Bold
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.items[index].title
                        color: "#ffffff"
                        font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                        font.pixelSize: Math.round(22 * root.uiScale)
                        font.weight: Font.Bold
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: root.items[index].subtitle
                        color: "#cac4d0"
                        font.family: root.monoFont
                        font.pixelSize: Math.round(13 * root.uiScale)
                    }
                }

                // Peek badge
                Text {
                    anchors.centerIn: parent
                    text: root.items[index].badge
                    color: "#d0bcff"
                    font.family: root.monoFont
                    font.pixelSize: Math.round(15 * root.uiScale)
                    font.weight: Font.Bold
                    opacity: (!cardItem.isCurrent && cardItem.isShown) ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }

                MouseArea {
                    id: cardArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.currentIndex !== index) {
                            root.currentIndex = index
                            root.itemSelected(index)
                        }
                    }
                }
            }
        }
    }
}
