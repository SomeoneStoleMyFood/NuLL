import QtQuick
import QtQuick.Window
import "components"

Window {
    id: root
    width: 1280
    height: 720
    minimumWidth: 640
    minimumHeight: 480
    visible: true
    title: "NuLL Installer"
    color: "#000000"

    property bool kioskMode: false

    onClosing: function(close) {
        if (kioskMode) {
            close.accepted = false
        }
    }

    readonly property real uiScale: Math.max(0.65, Math.min(1.15, Math.min(width / 1280, height / 720)))

    readonly property color bgBlack: "#000000"

    property int accentIndex: 1
    readonly property var accentThemes: [
        { name: "Green",  swatch: "#a6e3a1", bg: "#141c16", surface: "#222c24", card: "#29352c", text: "#ffffff", subtle: "#cde0d0", accent: "#a6e3a1", strong: "#2e7d32", btnBase: "#244228", btnHover: "#2f5735", btnPress: "#1a331d", btnText: "#ffffff", container: "#c8f5c4", onContainer: "#0b200d", isLight: false },
        { name: "Purple", swatch: "#d0bcff", bg: "#1d1b20", surface: "#322f35", card: "#2b2830", text: "#ffffff", subtle: "#e6e1e5", accent: "#d0bcff", strong: "#6750a4", btnBase: "#4a4459", btnHover: "#5a536c", btnPress: "#3c3749", btnText: "#ffffff", container: "#e8def8", onContainer: "#1d1b20", isLight: false },
        { name: "Orange", swatch: "#ffb787", bg: "#1f1713", surface: "#332620", card: "#2c211b", text: "#ffffff", subtle: "#ebd7cc", accent: "#ffb787", strong: "#d85a10", btnBase: "#4d3527", btnHover: "#614332", btnPress: "#3b271c", btnText: "#ffffff", container: "#ffdbc5", onContainer: "#2b1200", isLight: false },
        { name: "Black",  swatch: "#141216", bg: "#09090b", surface: "#18181c", card: "#141418", text: "#ffffff", subtle: "#b8b5c0", accent: "#ffffff", strong: "#36333d", btnBase: "#222228", btnHover: "#2e2e36", btnPress: "#16161a", btnText: "#ffffff", container: "#2b2830", onContainer: "#ffffff", isLight: false },
        { name: "White",  swatch: "#ffffff", bg: "#f5f3f8", surface: "#eae6f0", card: "#ffffff", text: "#1d1b20", subtle: "#49454f", accent: "#2d2a32", strong: "#1d1b20", btnBase: "#1d1b20", btnHover: "#322f35", btnPress: "#000000", btnText: "#ffffff", container: "#e0dde6", onContainer: "#1d1b20", isLight: true }
    ]
    readonly property var curTheme: accentThemes[accentIndex]
    readonly property color bgTarget: curTheme.bg
    readonly property color surfaceColor: curTheme.surface
    readonly property color cardColor: curTheme.card
    readonly property color textPrimary: curTheme.text
    readonly property color textSubtle: curTheme.subtle
    readonly property color btnBase: curTheme.btnBase
    readonly property color btnHover: curTheme.btnHover
    readonly property color btnPress: curTheme.btnPress
    readonly property color btnText: curTheme.btnText
    readonly property color accentColor: curTheme.accent
    readonly property color accentStrong: curTheme.strong
    readonly property color accentContainer: curTheme.container
    readonly property color accentOnContainer: curTheme.onContainer
    readonly property string logoSource: curTheme.isLight ? "../assets/logo_dark.png" : "../assets/logo.png"

    FontLoader {
        id: materialIconsFont
        source: "../fonts/MaterialIcons-Regular.ttf"
    }

    FontLoader {
        id: robotoMonoFont
        source: "../fonts/RobotoMono-Variable.ttf"
    }

    function replayIntro() {
        introSequence.stop()
        titleStaggerTimer.stop()
        subStaggerTimer.stop()
        titleStaggerTimer.idx = 0
        subStaggerTimer.idx = 0

        background.color = bgBlack
        logoWrap.opacity = 1
        logoWrap.scale = 1.0
        logoWrap.yOffset = 120 * uiScale

        for (var i = 0; i < titleRepeater.count; i++) {
            var tc = titleRepeater.itemAt(i)
            if (tc) tc.resetState()
        }
        for (var j = 0; j < subRepeater.count; j++) {
            var sc = subRepeater.itemAt(j)
            if (sc) sc.resetState()
        }

        accentPickerWrap.opacity = 0
        accentPickerWrap.yOffset = 22 * uiScale

        installBtnWrap.opacity = 0
        installBtnWrap.scale = 0.92
        installBtnWrap.yOffset = 46 * uiScale

        welcomeScreen.opacity = 1
        welcomeScreen.scale = 1.0
        welcomeScreen.visible = true
        if (setupLoader.item) setupLoader.item.visible = false
        if (summaryLoader.item) summaryLoader.item.visible = false
        if (installLoader.item) installLoader.item.visible = false

        introSequence.restart()
    }

    Item {
        id: keyHandler
        anchors.fill: parent
        focus: true
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_R) {
                root.replayIntro()
            } else if (event.key === Qt.Key_F11) {
                if (root.visibility === Window.FullScreen) {
                    root.showMaximized()
                } else {
                    root.showFullScreen()
                }
            } else if (event.key === Qt.Key_Escape && !root.kioskMode) {
                Qt.quit()
            }
        }
    }

    Rectangle {
        id: background
        anchors.fill: parent
        color: bgBlack
        property bool introDone: false

        Behavior on color {
            enabled: background.introDone
            ColorAnimation { duration: 320; easing.type: Easing.OutCubic }
        }

        Item {
            id: welcomeScreen
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.92, 920 * root.uiScale)
            height: logoWrap.height
                    + 18 * root.uiScale + titleRow.height
                    + 12 * root.uiScale + subtitleRow.height
                    + 42 * root.uiScale + accentPickerWrap.height
                    + 38 * root.uiScale + installBtnWrap.height

            Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

            Item {
                id: logoWrap
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: 200 * root.uiScale
                height: 182 * root.uiScale
                opacity: 1
                scale: 1.0

                property real yOffset: 120 * root.uiScale
                transform: Translate { y: logoWrap.yOffset }

                Image {
                    anchors.fill: parent
                    source: root.logoSource
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                    smooth: true
                }
            }

            Row {
                id: titleRow
                anchors.top: logoWrap.bottom
                anchors.topMargin: 18 * root.uiScale
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 2 * root.uiScale

                Repeater {
                    id: titleRepeater
                    model: ["N", "u", "L", "L"]

                    delegate: Text {
                        id: titleChar
                        text: modelData
                        color: root.textPrimary
                        font.family: robotoMonoFont.name
                        font.pixelSize: Math.round(104 * root.uiScale)
                        font.weight: Font.Bold
                        opacity: 0
                        scale: 0.65

                        property real yOffset: 28 * root.uiScale
                        transform: Translate { y: titleChar.yOffset }

                        ParallelAnimation {
                            id: charAnim
                            NumberAnimation {
                                target: titleChar
                                property: "opacity"
                                to: 1
                                duration: 380
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: titleChar
                                property: "scale"
                                to: 1.0
                                duration: 480
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.35
                            }
                            NumberAnimation {
                                target: titleChar
                                property: "yOffset"
                                to: 0
                                duration: 480
                                easing.type: Easing.OutCubic
                            }
                        }

                        function startAnim() { charAnim.start() }
                        function resetState() {
                            charAnim.stop()
                            opacity = 0
                            scale = 0.65
                            yOffset = 28 * root.uiScale
                        }
                    }
                }
            }

            Row {
                id: subtitleRow
                anchors.top: titleRow.bottom
                anchors.topMargin: 12 * root.uiScale
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0

                readonly property string subText: "Arch based distro without slop"

                Repeater {
                    id: subRepeater
                    model: subtitleRow.subText.length

                    delegate: Text {
                        id: subChar
                        text: subtitleRow.subText.charAt(index)
                        color: root.textSubtle
                        font.family: "JetBrainsMono Nerd Font, " + robotoMonoFont.name + ", monospace"
                        font.pixelSize: Math.round(28 * root.uiScale)
                        font.weight: Font.Normal
                        opacity: 0

                        property real yOffset: 14 * root.uiScale
                        transform: Translate { y: subChar.yOffset }

                        ParallelAnimation {
                            id: subAnim
                            NumberAnimation {
                                target: subChar
                                property: "opacity"
                                to: 1
                                duration: 280
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: subChar
                                property: "yOffset"
                                to: 0
                                duration: 320
                                easing.type: Easing.OutCubic
                            }
                        }

                        function startAnim() { subAnim.start() }
                        function resetState() {
                            subAnim.stop()
                            opacity = 0
                            yOffset = 14 * root.uiScale
                        }
                    }
                }
            }

            Item {
                id: accentPickerWrap
                anchors.top: subtitleRow.bottom
                anchors.topMargin: 42 * root.uiScale
                anchors.horizontalCenter: parent.horizontalCenter
                width: accentRow.width
                height: 44 * root.uiScale
                opacity: 0

                property real yOffset: 22 * root.uiScale
                transform: Translate { y: accentPickerWrap.yOffset }

                Row {
                    id: accentRow
                    anchors.centerIn: parent
                    spacing: 16 * root.uiScale

                    Repeater {
                        model: root.accentThemes

                        delegate: Rectangle {
                            id: swatchBtn
                            width: 38 * root.uiScale
                            height: 38 * root.uiScale
                            radius: height / 2
                            color: modelData.swatch
                            border.width: root.accentIndex === index ? Math.max(2, 3 * root.uiScale) : 1.5
                            border.color: root.accentIndex === index ? (root.curTheme.isLight ? "#1d1b20" : "#ffffff") : "#5a5563"
                            scale: swatchArea.pressed ? 0.88 : (root.accentIndex === index ? 1.15 : (swatchArea.containsMouse ? 1.08 : 1.0))

                            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                            Behavior on border.width { NumberAnimation { duration: 160 } }
                            Behavior on border.color { ColorAnimation { duration: 160 } }

                            MouseArea {
                                id: swatchArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.accentIndex = index
                            }
                        }
                    }
                }
            }

            Item {
                id: installBtnWrap
                anchors.top: accentPickerWrap.bottom
                anchors.topMargin: 38 * root.uiScale
                anchors.horizontalCenter: parent.horizontalCenter
                width: 280 * root.uiScale
                height: 82 * root.uiScale
                opacity: 0
                scale: 0.92

                property real yOffset: 46 * root.uiScale
                transform: Translate { y: installBtnWrap.yOffset }

                Rectangle {
                    id: installBtn
                    anchors.fill: parent
                    radius: btnArea.pressed ? (height / 2) : (btnArea.containsMouse ? 14 * root.uiScale : 28 * root.uiScale)
                    color: btnArea.pressed ? root.btnPress : (btnArea.containsMouse ? root.btnHover : root.btnBase)
                    scale: btnArea.pressed ? 0.94 : 1.0

                    Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 12 * root.uiScale

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\ue2c4"
                            color: root.btnText
                            font.family: materialIconsFont.name
                            font.pixelSize: Math.round(28 * root.uiScale)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Install"
                            color: root.btnText
                            font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                            font.pixelSize: Math.round(23 * root.uiScale)
                            font.weight: Font.Medium
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                    }

                    MouseArea {
                        id: btnArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            nextScreenTransition.start()
                        }
                    }
                }
            }
        }

        Loader {
            id: setupLoader
            anchors.fill: parent
            active: false
            source: "SetupScreen.qml"
            property bool pendingEnter: false
            onLoaded: {
                item.uiScale = Qt.binding(function() { return root.uiScale })
                item.materialFont = Qt.binding(function() { return materialIconsFont.name })
                item.robotoMonoFont = Qt.binding(function() { return robotoMonoFont.name })
                item.bgColor = Qt.binding(function() { return root.bgTarget })
                item.surfaceColor = Qt.binding(function() { return root.surfaceColor })
                item.textPrimary = Qt.binding(function() { return root.textPrimary })
                item.textSubtle = Qt.binding(function() { return root.textSubtle })
                item.logoSource = Qt.binding(function() { return root.logoSource })
                item.accentColor = Qt.binding(function() { return root.accentColor })
                item.accentStrong = Qt.binding(function() { return root.accentStrong })
                item.accentContainer = Qt.binding(function() { return root.accentContainer })
                item.accentOnContainer = Qt.binding(function() { return root.accentOnContainer })
                item.btnBase = Qt.binding(function() { return root.btnBase })
                item.btnHover = Qt.binding(function() { return root.btnHover })
                item.btnPress = Qt.binding(function() { return root.btnPress })
                item.cardColor = Qt.binding(function() { return root.cardColor })
                item.isLightTheme = Qt.binding(function() { return root.curTheme.isLight })
                item.backRequested.connect(function() {
                    welcomeScreen.visible = true
                    welcomeScreen.opacity = 1
                    welcomeScreen.scale = 1.0
                })
                item.summaryRequested.connect(function(cfg) {
                    summaryLoader.active = true
                    if (summaryLoader.item) summaryLoader.item.enterScreen(cfg)
                    else summaryLoader.pendingCfg = cfg
                })
                if (setupLoader.pendingEnter) {
                    setupLoader.pendingEnter = false
                    item.enterScreen()
                }
            }
        }

        Loader {
            id: summaryLoader
            anchors.fill: parent
            active: false
            source: "SummaryScreen.qml"
            property var pendingCfg: null
            onLoaded: {
                item.uiScale = Qt.binding(function() { return root.uiScale })
                item.materialFont = Qt.binding(function() { return materialIconsFont.name })
                item.robotoMonoFont = Qt.binding(function() { return robotoMonoFont.name })
                item.bgColor = Qt.binding(function() { return root.bgTarget })
                item.surfaceColor = Qt.binding(function() { return root.surfaceColor })
                item.cardColor = Qt.binding(function() { return root.cardColor })
                item.textPrimary = Qt.binding(function() { return root.textPrimary })
                item.accentColor = Qt.binding(function() { return root.accentColor })
                item.accentStrong = Qt.binding(function() { return root.accentStrong })
                item.btnBase = Qt.binding(function() { return root.btnBase })
                item.btnHover = Qt.binding(function() { return root.btnHover })
                item.btnPress = Qt.binding(function() { return root.btnPress })
                item.btnText = Qt.binding(function() { return root.btnText })
                item.isLightTheme = Qt.binding(function() { return root.curTheme.isLight })
                item.backRequested.connect(function() {
                    if (setupLoader.item) setupLoader.item.enterScreen()
                })
                item.startInstallRequested.connect(function(cfg, plan) {
                    installLoader.active = true
                    if (installLoader.item) installLoader.item.enterScreen(cfg, plan)
                    else {
                        installLoader.pendingCfg = cfg
                        installLoader.pendingPlan = plan
                    }
                })
                if (pendingCfg !== null) {
                    var c = pendingCfg
                    pendingCfg = null
                    item.enterScreen(c)
                }
            }
        }

        Loader {
            id: installLoader
            anchors.fill: parent
            active: false
            source: "InstallScreen.qml"
            property var pendingCfg: null
            property var pendingPlan: null
            onLoaded: {
                item.uiScale = Qt.binding(function() { return root.uiScale })
                item.kioskMode = Qt.binding(function() { return root.kioskMode })
                item.materialFont = Qt.binding(function() { return materialIconsFont.name })
                item.robotoMonoFont = Qt.binding(function() { return robotoMonoFont.name })
                item.bgColor = Qt.binding(function() { return root.bgTarget })
                item.surfaceColor = Qt.binding(function() { return root.surfaceColor })
                item.cardColor = Qt.binding(function() { return root.cardColor })
                item.textPrimary = Qt.binding(function() { return root.textPrimary })
                item.textSubtle = Qt.binding(function() { return root.textSubtle })
                item.logoSource = Qt.binding(function() { return root.logoSource })
                item.accentColor = Qt.binding(function() { return root.accentColor })
                item.accentStrong = Qt.binding(function() { return root.accentStrong })
                item.accentContainer = Qt.binding(function() { return root.accentContainer })
                item.accentOnContainer = Qt.binding(function() { return root.accentOnContainer })
                item.btnBase = Qt.binding(function() { return root.btnBase })
                item.btnHover = Qt.binding(function() { return root.btnHover })
                item.btnPress = Qt.binding(function() { return root.btnPress })
                item.cardColor = Qt.binding(function() { return root.cardColor })
                item.isLightTheme = Qt.binding(function() { return root.curTheme.isLight })
                item.btnBase = Qt.binding(function() { return root.btnBase })
                item.btnHover = Qt.binding(function() { return root.btnHover })
                item.btnPress = Qt.binding(function() { return root.btnPress })
                item.btnText = Qt.binding(function() { return root.btnText })
                if (pendingCfg !== null) {
                    var c = pendingCfg
                    var p = pendingPlan
                    pendingCfg = null
                    pendingPlan = null
                    item.enterScreen(c, p)
                }
            }
        }
    }

    M3Dialog {
        id: isoUpdateDialog
        property string remoteTag: ""
        property bool updating: false
        uiScale: root.uiScale
        accentColor: root.accentColor
        cardColor: root.cardColor
        borderColor: root.surfaceColor
        textColor: root.textPrimary
        subtleColor: root.textSubtle
        title: updating ? "Updating NuLL..." : "ISO Update Available"
        cancelText: updating ? "" : "Continue"
        confirmText: updating ? "Downloading..." : "Download & Update"
        onCancelled: {
            if (!updating) close()
        }
        onConfirmed: {
            if (updating) return
            updating = true
            message = "Downloading NuLL " + remoteTag + " from GitHub..."
            backend.applyIsoUpdateAsync(remoteTag)
        }
    }

    Connections {
        target: backend
        function onIsoUpdateAvailable(localVer, remoteTag) {
            isoUpdateDialog.remoteTag = remoteTag
            isoUpdateDialog.updating = false
            isoUpdateDialog.message = "Your Live ISO (v" + localVer + ") is outdated.\nNuLL " + remoteTag + " is available on GitHub.\n\nDownload and apply the update before installing, or continue with this ISO?"
            isoUpdateDialog.open()
        }
        function onIsoUpdateStatus(ok, msg) {
            if (ok) {
                backend.restartInstaller()
            } else {
                isoUpdateDialog.updating = false
                isoUpdateDialog.message = "Update failed: " + msg + "\n\nYou can continue with the current ISO."
            }
        }
    }

    Component.onCompleted: {
        backend.checkIsoUpdateAsync()
    }

    SequentialAnimation {
        id: nextScreenTransition
        ParallelAnimation {
            NumberAnimation { target: welcomeScreen; property: "opacity"; to: 0; duration: 280; easing.type: Easing.InCubic }
            NumberAnimation { target: welcomeScreen; property: "scale"; to: 0.97; duration: 280; easing.type: Easing.InCubic }
        }
        ScriptAction {
            script: {
                welcomeScreen.visible = false
                setupLoader.active = true
                if (setupLoader.item) setupLoader.item.enterScreen()
                else setupLoader.pendingEnter = true
            }
        }
    }

    SequentialAnimation {
        id: introSequence
        running: true

        PauseAnimation { duration: 350 }
        ParallelAnimation {
            ColorAnimation {
                target: background
                property: "color"
                from: root.bgBlack
                to: root.bgTarget
                duration: 750
                easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: logoWrap
                property: "yOffset"
                to: 0
                duration: 780
                easing.type: Easing.OutQuint
            }
        }
        ScriptAction {
            script: {
                background.introDone = true
                background.color = Qt.binding(function() { return root.bgTarget })
                setupLoader.active = true
            }
        }

        ScriptAction {
            script: titleStaggerTimer.start()
        }
        PauseAnimation { duration: 260 }

        ScriptAction {
            script: subStaggerTimer.start()
        }
        PauseAnimation { duration: 320 }

        ParallelAnimation {
            NumberAnimation { target: accentPickerWrap; property: "opacity"; to: 1; duration: 380; easing.type: Easing.OutCubic }
            NumberAnimation { target: accentPickerWrap; property: "yOffset"; to: 0; duration: 420; easing.type: Easing.OutQuint }
        }

        ParallelAnimation {
            NumberAnimation { target: installBtnWrap; property: "opacity"; to: 1; duration: 480; easing.type: Easing.OutCubic }
            NumberAnimation { target: installBtnWrap; property: "yOffset"; to: 0; duration: 540; easing.type: Easing.OutCubic }
            NumberAnimation { target: installBtnWrap; property: "scale"; to: 1.0; duration: 540; easing.type: Easing.OutCubic }
        }
    }

    Timer {
        id: titleStaggerTimer
        interval: 55
        repeat: true
        property int idx: 0
        onTriggered: {
            if (idx < titleRepeater.count) {
                var item = titleRepeater.itemAt(idx)
                if (item) item.startAnim()
                idx++
            } else {
                stop()
            }
        }
    }

    Timer {
        id: subStaggerTimer
        interval: 14
        repeat: true
        property int idx: 0
        onTriggered: {
            if (idx < subRepeater.count) {
                var item = subRepeater.itemAt(idx)
                if (item) item.startAnim()
                idx++
            } else {
                stop()
            }
        }
    }
}
