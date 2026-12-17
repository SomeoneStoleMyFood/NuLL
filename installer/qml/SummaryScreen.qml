import QtQuick
import "components"

Item {
    id: root
    anchors.fill: parent
    visible: false
    opacity: 0

    property real uiScale: 1.0
    property string materialFont: ""
    property string robotoMonoFont: ""
    property color bgColor: "#1d1b20"
    property color surfaceColor: "#322f35"
    property color cardColor: "#2b2830"
    property color textPrimary: "#ffffff"
    property color accentColor: "#d0bcff"
    property color accentStrong: "#6750a4"
    property color btnBase: "#4a4459"
    property color btnHover: "#5a536c"
    property color btnPress: "#3c3749"
    property color btnText: "#ffffff"
    property bool isLightTheme: false
    property var configData: ({})
    property var installPlan: ({ packages: [], services: [], packageCount: 0 })

    signal backRequested()
    signal startInstallRequested(var config, var plan)

    function enterScreen(cfg) {
        configData = cfg || {}
        if (typeof backend !== "undefined" && backend) {
            installPlan = backend.buildInstallPlan(configData)
        }
        visible = true
        opacity = 0
        yOffset = 28 * uiScale
        enterAnim.restart()
    }

    function exitScreen(cb) {
        pendingCb = cb
        exitAnim.restart()
    }

    property var pendingCb: null
    property real yOffset: 0
    transform: Translate { y: root.yOffset }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: 420; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "yOffset"; to: 0; duration: 520; easing.type: Easing.OutQuint }
    }

    SequentialAnimation {
        id: exitAnim
        ParallelAnimation {
            NumberAnimation { target: root; property: "opacity"; to: 0; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "yOffset"; to: -24 * root.uiScale; duration: 380; easing.type: Easing.OutQuint }
        }
        ScriptAction {
            script: {
                root.visible = false
                if (root.pendingCb) {
                    var fn = root.pendingCb
                    root.pendingCb = null
                    fn()
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: 48 * root.uiScale

        Column {
            id: headerCol
            anchors.top: parent.top
            anchors.left: parent.left
            spacing: 6 * root.uiScale

            Text {
                text: "SUMMARY"
                color: root.accentColor
                font.family: root.robotoMonoFont
                font.pixelSize: Math.round(14 * root.uiScale)
                font.weight: Font.Bold
            }
            Text {
                text: "Ready to install NuLL"
                color: root.textPrimary
                font.family: root.robotoMonoFont
                font.pixelSize: Math.round(36 * root.uiScale)
                font.weight: Font.Bold
            }
        }

        M3GroupedList {
            id: summaryList
            anchors.top: headerCol.bottom
            anchors.topMargin: 28 * root.uiScale
            anchors.left: parent.left
            anchors.right: parent.right
            maxVisibleHeight: Math.max(240 * root.uiScale, parent.height - 210 * root.uiScale)
            uiScale: root.uiScale
            monoFont: root.robotoMonoFont
            isLightTheme: root.isLightTheme
            accentColor: root.accentColor
            accentStrong: root.accentStrong
            cardColor: root.cardColor
            bgMaskColor: root.bgColor
            modelDataList: [
                { title: "Region & Locale", subtitle: (root.configData.timezone || "Asia/Qyzylorda") + " • " + (root.configData.locale || "en_US.UTF-8"), rightText: "Time" },
                { title: "Target Storage", subtitle: (root.configData.targetDisk || "/dev/nvme0n1") + " (" + (root.configData.filesystem || "btrfs") + ", Swap " + (root.configData.swapSizeGb || 8) + " GB)", rightText: "GPT" },
                { title: "User & Hostname", subtitle: (root.configData.username || "root") + (root.configData.extraUsers && root.configData.extraUsers.length ? " + " + root.configData.extraUsers.length + " user(s)" : "") + " @ " + (root.configData.hostname || "null-pc"), rightText: "Users" },
                { title: "Kernel & Bootloader", subtitle: (root.configData.kernel || "linux") + " • " + (root.configData.bootloader || "systemd-boot"), rightText: "Boot" },
                { title: "Desktop & Packages", subtitle: (root.configData.desktop || "Pure TTY") + " • AUR: " + (root.configData.aurHelper || "paru") + " • " + (root.installPlan.packageCount || 0) + " base pkgs", rightText: "Clean" }
            ]
        }

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 16 * root.uiScale

            M3Button {
                anchors.verticalCenter: parent.verticalCenter
                uiScale: root.uiScale
                iconFontFamily: root.materialFont
                text: "Back"
                iconGlyph: "\ue5c4"
                baseColor: root.surfaceColor
                hoverColor: Qt.lighter(root.surfaceColor, 1.18)
                pressColor: Qt.darker(root.surfaceColor, 1.15)
                onClicked: {
                    root.exitScreen(function() { root.backRequested() })
                }
            }

            M3Button {
                anchors.verticalCenter: parent.verticalCenter
                uiScale: root.uiScale
                iconFontFamily: root.materialFont
                text: "Install"
                iconGlyph: "\ue2c4"
                baseColor: root.btnBase
                hoverColor: root.btnHover
                pressColor: root.btnPress
                textColor: root.btnText
                onClicked: {
                    root.exitScreen(function() {
                        root.startInstallRequested(root.configData, root.installPlan)
                    })
                }
            }
        }
    }
}
