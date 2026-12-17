import QtQuick
import QtQuick.Window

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

    // Responsive scale factor adapted to monitor resolution & window size
    readonly property real uiScale: Math.max(0.5, Math.min(2.6, Math.min(width / 1280, height / 720)))

    // Theme palette
    readonly property color bgBlack: "#000000"

    // 5 selectable full themes: Green, Purple, Orange, Black, White
    property int accentIndex: 1
    readonly property var accentThemes: [
        { name: "Green",  swatch: "#a6e3a1", bg: "#141c16", surface: "#222c24", card: "#29352c", text: "#ffffff", subtle: "#cde0d0", accent: "#a6e3a1", strong: "#2e7d32", btnBase: "#244228", btnHover: "#2f5735", btnPress: "#1a331d", btnText: "#ffffff", container: "#c8f5c4", onContainer: "#0b200d", isLight: false },
        { name: "Purple", swatch: "#d0bcff", bg: "#1d1b20", surface: "#322f35", card: "#2b2830", text: "#ffffff", subtle: "#e6e1e5", accent: "#d0bcff", strong: "#6750a4", btnBase: "#4a4459", btnHover: "#5a536c", btnPress: "#3c3749", btnText: "#ffffff", container: "#e8def8", onContainer: "#1d1b20", isLight: false },
        { name: "Orange", swatch: "#ffb787", bg: "#1f1713", surface: "#332620", card: "#2c211b", text: "#ffffff", subtle: "#ebd7cc", accent: "#ffb787", strong: "#d85a10", btnBase: "#4d3527", btnHover: "#614332", btnPress: "#3b271c", btnText: "#ffffff", container: "#ffdbc5", onContainer: "#2b1200", isLight: false },
        { name: "Black",  swatch: "#141216", bg: "#09090b", surface: "#18181c", card: "#141418", text: "#ffffff", subtle: "#b8b5c0", accent: "#ffffff", strong: "#36333d", btnBase: "#222228", btnHover: "#2e2e36", btnPress: "#16161a", btnText: "#ffffff", container: "#2b2830", onContainer: "#ffffff", isLight: false },
        { name: "White",  swatch: "#ffffff", bg: "#f4f2f7", surface: "#e6e2ec", card: "#ffffff", text: "#1d1b20", subtle: "#49454f", accent: "#6750a4", strong: "#6750a4", btnBase: "#1d1b20", btnHover: "#322f35", btnPress: "#000000", btnText: "#ffffff", container: "#1d1b20", onContainer: "#ffffff", isLight: true }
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
        setupScreen.visible = false
        summaryScreen.visible = false
        installScreen.visible = false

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

    // Main background rect that smoothly fades from black boot screen to active theme bg
    Rectangle {
        id: background
        anchors.fill: parent
        color: bgBlack
        property bool introDone: false

        Behavior on color {
            enabled: background.introDone
            ColorAnimation { duration: 320; easing.type: Easing.OutCubic }
        }

        // Centered content wrapper anchored to screen center (Welcome Screen)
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

            // 1. Logo (starts visible at screen center matching Plymouth splash, then glides into place)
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

            // 2. "NuLL" per-letter pop animation (Roboto Mono)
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

            // 3. Subtitle "Arch based distro without slop" smooth wave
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

            // 3.5 Accent Color Picker (between subtitle and Install button)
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

            // 4. Install Button (lower down, slides out smoothly)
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
                    // Base: large rounding (28); Hover: smaller rounding (14), no scale-up; Pressed: full pill (height/2) + slight pull-back (0.94)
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

        SetupScreen {
            id: setupScreen
            uiScale: root.uiScale
            materialFont: materialIconsFont.name
            robotoMonoFont: robotoMonoFont.name
            bgColor: root.bgTarget
            surfaceColor: root.surfaceColor
            textPrimary: root.textPrimary
            textSubtle: root.textSubtle
            logoSource: root.logoSource
            accentColor: root.accentColor
            accentStrong: root.accentStrong
            accentContainer: root.accentContainer
            accentOnContainer: root.accentOnContainer
            onBackRequested: {
                welcomeScreen.visible = true
                welcomeScreen.opacity = 1
                welcomeScreen.scale = 1.0
            }
            onSummaryRequested: function(cfg) {
                summaryScreen.enterScreen(cfg)
            }
        }

        SummaryScreen {
            id: summaryScreen
            uiScale: root.uiScale
            materialFont: materialIconsFont.name
            robotoMonoFont: robotoMonoFont.name
            bgColor: root.bgTarget
            textPrimary: root.textPrimary
            accentColor: root.accentColor
            accentStrong: root.accentStrong
            btnBase: root.btnBase
            btnHover: root.btnHover
            btnPress: root.btnPress
            btnText: root.btnText
            onBackRequested: setupScreen.enterScreen()
            onStartInstallRequested: function(cfg, plan) {
                installScreen.enterScreen(cfg, plan)
            }
        }

        InstallScreen {
            id: installScreen
            uiScale: root.uiScale
            kioskMode: root.kioskMode
            materialFont: materialIconsFont.name
            robotoMonoFont: robotoMonoFont.name
            bgColor: root.bgTarget
            textPrimary: root.textPrimary
            textSubtle: root.textSubtle
            logoSource: root.logoSource
            accentColor: root.accentColor
            accentStrong: root.accentStrong
            btnBase: root.btnBase
            btnHover: root.btnHover
            btnPress: root.btnPress
            btnText: root.btnText
        }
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
                setupScreen.enterScreen()
            }
        }
    }

    // Master boot-to-welcome animation choreography
    SequentialAnimation {
        id: introSequence
        running: true

        // Step 1: Black boot screen -> #1d1b20 while logo smoothly glides from center into installer position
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
            }
        }

        // Step 3: Trigger staggered "NuLL" letters
        ScriptAction {
            script: titleStaggerTimer.start()
        }
        PauseAnimation { duration: 260 }

        // Step 4: Trigger staggered subtitle letters
        ScriptAction {
            script: subStaggerTimer.start()
        }
        PauseAnimation { duration: 320 }

        // Step 4.5: Accent picker glides in
        ParallelAnimation {
            NumberAnimation { target: accentPickerWrap; property: "opacity"; to: 1; duration: 380; easing.type: Easing.OutCubic }
            NumberAnimation { target: accentPickerWrap; property: "yOffset"; to: 0; duration: 420; easing.type: Easing.OutQuint }
        }

        // Step 5: Install button slides up smoothly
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
