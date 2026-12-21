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
    property bool kioskMode: false
    property color bgColor: "#1d1b20"
    property color surfaceColor: "#322f35"
    property color cardColor: "#2b2830"
    property color textPrimary: "#ffffff"
    property color textSubtle: "#e6e1e5"
    property string logoSource: "../assets/logo.png"
    property color accentColor: "#d0bcff"
    property color accentStrong: "#6750a4"
    property color accentContainer: "#e8def8"
    property color accentOnContainer: "#1d1b20"
    property bool isLightTheme: false
    property color btnBase: "#4a4459"
    property color btnHover: "#5a536c"
    property color btnPress: "#3c3749"
    property color btnText: "#ffffff"

    property var configData: ({})
    property var installPlan: ({ packages: [], services: [], packageCount: 0 })
    property var catUrls: []

    property string pcName: configData.hostname || "null-pc"
    property int totalSteps: Math.max(1, (installPlan.packages ? installPlan.packages.length : 20))
    property int currentStep: 0
    property int subProgress: 0
    property real totalProgress: 0.0
    property bool installFinished: false
    property string currentGroup: "base"
    property string currentSubPkg: "initializing..."
    property bool hasError: false
    property string errorMessage: "Something went wrong"
    property var logLines: []

    readonly property var funFacts: [
        "Did you know? NuLL keeps your system free of preinstalled bloat.",
        "Did you know? null update updates NuLL and all your packages in one command.",
        "Did you know? systemd-timesyncd keeps your clock synced with zero extra bloat.",
        "Did you know? nftables & ufw protect your ports out of the box.",
        "Did you know? Arch Linux lets you build everything your own way."
    ]
    property int factIndex: 0

    Connections {
        target: (typeof backend !== "undefined" && backend) ? backend : null
        function onCatsReady(urls) {
            root.catUrls = urls
        }
        function onInstallProgress(step, total, subPct, group, subPkg) {
            root.currentStep = step
            root.totalSteps = Math.max(1, total)
            root.subProgress = subPct
            root.currentGroup = group
            root.currentSubPkg = subPkg
            root.totalProgress = Math.min(1.0, (step + subPct / 100.0) / Math.max(1, total))
        }
        function onInstallLog(line) {
            logModel.append({ "lineText": line })
        }
        function onInstallError(msg) {
            root.errorMessage = msg
            root.hasError = true
        }
        function onInstallDone() {
            root.subProgress = 100
            root.totalProgress = 1.0
            root.installFinished = true
            root.currentGroup = "complete"
            root.currentSubPkg = "NuLL installation finished!"
        }
    }

    function enterScreen(cfg, plan) {
        configData = cfg || {}
        installPlan = plan || { packages: ["base", "linux", "networkmanager"], services: ["NetworkManager.service"], packageCount: 3 }
        pcName = configData.hostname || "null-pc"
        totalSteps = Math.max(1, installPlan.packages.length)
        currentStep = 0
        subProgress = 0
        totalProgress = 0.0
        installFinished = false
        currentGroup = installPlan.packages[0] || "base"
        currentSubPkg = "preparing..."
        hasError = false
        logModel.clear()
        logModel.append({ "lineText": ":: Initializing NuLL Installer for " + pcName + "..." })
        logModel.append({ "lineText": ":: Target disk: " + (configData.targetDisk || "/dev/nvme0n1") + " (" + (configData.filesystem || "btrfs") + ")" })
        logModel.append({ "lineText": ":: Kernel: " + (configData.kernel || "linux") + " | Desktop: " + (configData.desktop || "Pure TTY") })
        logModel.append({ "lineText": ":: Total clean packages: " + totalSteps })

        visible = true
        opacity = 0
        enterAnim.restart()
        factTimer.restart()

        if (typeof backend !== "undefined" && backend) {
            backend.fetchCatsAsync()
            backend.startInstallAsync(configData, installPlan)
        }
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: 480; easing.type: Easing.OutCubic }
    }

    Timer {
        id: factTimer
        interval: 8000
        repeat: true
        onTriggered: root.factIndex = (root.factIndex + 1) % root.funFacts.length
    }

    Rectangle {
        id: errorToast
        z: 50
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 24 * root.uiScale
        anchors.rightMargin: root.hasError ? (28 * root.uiScale) : (-width - 40 * root.uiScale)
        width: Math.min(parent.width * 0.45, 420 * root.uiScale)
        height: Math.max(74 * root.uiScale, errCol.height + 28 * root.uiScale)
        radius: 18 * root.uiScale
        color: root.surfaceColor
        opacity: root.hasError ? 1.0 : 0.0

        Behavior on anchors.rightMargin { NumberAnimation { duration: 420; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 280 } }

        Row {
            anchors.fill: parent
            anchors.margins: 14 * root.uiScale
            spacing: 14 * root.uiScale

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 40 * root.uiScale
                height: 40 * root.uiScale
                radius: width / 2
                color: root.accentContainer

                Text {
                    anchors.centerIn: parent
                    text: "!"
                    color: root.accentOnContainer
                    font.family: root.robotoMonoFont
                    font.pixelSize: Math.round(18 * root.uiScale)
                    font.weight: Font.Bold
                }
            }

            Column {
                id: errCol
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 54 * root.uiScale
                spacing: 2 * root.uiScale
                Text {
                    width: parent.width
                    text: "NuLL Installer"
                    color: root.textPrimary
                    font.pixelSize: Math.round(14 * root.uiScale)
                    font.weight: Font.Bold
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    text: root.errorMessage
                    color: root.textSubtle
                    font.pixelSize: Math.round(12 * root.uiScale)
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: 36 * root.uiScale
        anchors.rightMargin: 36 * root.uiScale
        anchors.topMargin: 26 * root.uiScale
        anchors.bottomMargin: 20 * root.uiScale

        Column {
            id: topBrand
            anchors.top: parent.top
            anchors.left: parent.left
            spacing: 6 * root.uiScale

            Image {
                width: 112 * root.uiScale
                height: 102 * root.uiScale
                source: root.logoSource
                fillMode: Image.PreserveAspectFit
                mipmap: true
                smooth: true
            }

            Text {
                text: "Installing NuLL..."
                color: root.textPrimary
                font.family: root.robotoMonoFont
                font.pixelSize: Math.round(38 * root.uiScale)
                font.weight: Font.Bold
            }

            Text {
                text: root.funFacts[root.factIndex]
                color: root.textSubtle
                font.family: root.robotoMonoFont
                font.pixelSize: Math.round(18 * root.uiScale)
                Behavior on text { SequentialAnimation { NumberAnimation { duration: 120 } } }
            }
        }

        Item {
            id: middleArea
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: topBrand.bottom
            anchors.topMargin: 18 * root.uiScale
            anchors.bottom: bottomProgressArea.top
            anchors.bottomMargin: 18 * root.uiScale

            readonly property bool isPortrait: root.width < root.height * 1.15

            M3MultiCarousel {
                id: catCarousel
                anchors.left: parent.left
                anchors.right: middleArea.isPortrait ? parent.right : undefined
                anchors.top: middleArea.isPortrait ? undefined : parent.top
                anchors.bottom: parent.bottom
                width: middleArea.isPortrait ? parent.width : parent.width * 0.57
                height: middleArea.isPortrait ? (parent.height * 0.40) : parent.height
                uiScale: root.uiScale
                bgMaskColor: root.bgColor
                cardBgColor: root.cardColor
                iconTintColor: root.textSubtle
                imageUrls: root.catUrls
            }

            Item {
                id: terminalWrap
                anchors.right: parent.right
                anchors.left: middleArea.isPortrait ? parent.left : undefined
                anchors.top: parent.top
                anchors.bottom: middleArea.isPortrait ? catCarousel.top : parent.bottom
                anchors.bottomMargin: middleArea.isPortrait ? (14 * root.uiScale) : 0
                width: middleArea.isPortrait ? parent.width : parent.width * 0.41

                readonly property real termR: 22 * root.uiScale

                Rectangle {
                    id: termBox
                    anchors.fill: parent
                    color: "#000000"
                    clip: true

                    Rectangle {
                        id: termBar
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 32 * root.uiScale
                        color: root.surfaceColor

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 16 * root.uiScale
                            text: "root@" + root.pcName
                            color: root.textSubtle
                            font.family: root.robotoMonoFont
                            font.pixelSize: Math.round(13 * root.uiScale)
                            font.weight: Font.Medium
                        }
                    }

                    ListModel {
                        id: logModel
                    }

                    ListView {
                        id: logListView
                        anchors.top: termBar.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 14 * root.uiScale
                        clip: true
                        model: logModel
                        onCountChanged: positionViewAtEnd()

                        delegate: Text {
                            width: logListView.width
                            wrapMode: Text.WrapAnywhere
                            text: lineText
                            color: root.accentColor
                            font.family: root.robotoMonoFont
                            font.pixelSize: Math.round(12 * root.uiScale)
                        }
                    }
                }

                Canvas {
                    z: 10
                    anchors.top: parent.top
                    anchors.left: parent.left
                    width: parent.termR
                    height: parent.termR
                    property color maskColor: root.bgColor
                    onMaskColorChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = maskColor
                        ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(width, 0)
                        ctx.arc(width, height, width, -Math.PI / 2, Math.PI, true); ctx.closePath(); ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                }
                Canvas {
                    z: 10
                    anchors.top: parent.top
                    anchors.right: parent.right
                    width: parent.termR
                    height: parent.termR
                    property color maskColor: root.bgColor
                    onMaskColorChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = maskColor
                        ctx.beginPath(); ctx.moveTo(width, 0); ctx.lineTo(0, 0)
                        ctx.arc(0, height, width, -Math.PI / 2, 0, false); ctx.closePath(); ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                }
                Canvas {
                    z: 10
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: parent.termR
                    height: parent.termR
                    property color maskColor: root.bgColor
                    onMaskColorChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = maskColor
                        ctx.beginPath(); ctx.moveTo(0, height); ctx.lineTo(width, height)
                        ctx.arc(width, 0, width, Math.PI / 2, Math.PI, false); ctx.closePath(); ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                }
                Canvas {
                    z: 10
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: parent.termR
                    height: parent.termR
                    property color maskColor: root.bgColor
                    onMaskColorChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = maskColor
                        ctx.beginPath(); ctx.moveTo(width, height); ctx.lineTo(0, height)
                        ctx.arc(0, 0, width, Math.PI / 2, 0, true); ctx.closePath(); ctx.fill()
                    }
                    onWidthChanged: requestPaint()
                }
            }
        }

        Column {
            id: bottomProgressArea
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 10 * root.uiScale

            Item {
                width: parent.width
                height: 58 * root.uiScale

                Column {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4 * root.uiScale

                    Row {
                        spacing: 10 * root.uiScale

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\ue2c4"
                            color: root.textPrimary
                            font.family: root.materialFont
                            font.pixelSize: Math.round(24 * root.uiScale)
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Installing  " + root.currentGroup + "  [" + root.currentStep + "/" + root.totalSteps + "]"
                            color: root.textPrimary
                            font.family: root.robotoMonoFont
                            font.pixelSize: Math.round(20 * root.uiScale)
                            font.weight: Font.Bold
                        }

                        Canvas {
                            id: spinnerCanvas
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28 * root.uiScale
                            height: 28 * root.uiScale
                            property real smoothPct: root.subProgress / 100.0
                            Behavior on smoothPct { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            onSmoothPctChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.reset()
                                var r = Math.min(width, height) / 2 - 3.5 * root.uiScale
                                var lw = Math.max(3, 5 * root.uiScale)
                                ctx.lineWidth = lw
                                ctx.lineCap = "round"

                                ctx.strokeStyle = "#36343b"
                                ctx.beginPath()
                                ctx.arc(width / 2, height / 2, r, 0, Math.PI * 2)
                                ctx.stroke()

                                ctx.strokeStyle = root.accentColor
                                ctx.beginPath()
                                ctx.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.05, smoothPct))
                                ctx.stroke()
                            }
                        }
                    }

                    Row {
                        spacing: 10 * root.uiScale

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 52 * root.uiScale
                            height: 22 * root.uiScale
                            radius: 11 * root.uiScale
                            color: root.accentContainer

                            Text {
                                anchors.centerIn: parent
                                text: root.subProgress + "%"
                                color: root.accentOnContainer
                                font.family: root.robotoMonoFont
                                font.pixelSize: Math.round(11 * root.uiScale)
                                font.weight: Font.Bold
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.currentSubPkg
                            color: "#cac4d0"
                            font.family: root.robotoMonoFont
                            font.pixelSize: Math.round(14 * root.uiScale)
                            font.italic: true
                        }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: "Do not turn off your PC!"
                    color: root.textPrimary
                    font.family: root.robotoMonoFont
                    font.pixelSize: Math.round(20 * root.uiScale)
                    font.weight: Font.Bold
                }
            }

            Item {
                width: parent.width
                height: 54 * root.uiScale

                Text {
                    id: totalPctLbl
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 58 * root.uiScale
                    text: Math.round(root.totalProgress * 100) + "%"
                    color: root.accentColor
                    font.family: root.robotoMonoFont
                    font.pixelSize: Math.round(18 * root.uiScale)
                    font.weight: Font.Bold
                }

                M3WavyProgress {
                    id: wavyBar
                    anchors.left: totalPctLbl.right
                    anchors.leftMargin: 10 * root.uiScale
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.installFinished
                           ? (parent.width - totalPctLbl.width - 10 * root.uiScale - finishBtn.width - 18 * root.uiScale)
                           : (parent.width - totalPctLbl.width - 10 * root.uiScale)
                    uiScale: root.uiScale
                    activeColor: root.accentStrong
                    trackColor: root.isLightTheme ? "#d8d4de" : "#36343b"
                    progress: root.totalProgress

                    Behavior on width {
                        NumberAnimation { duration: 540; easing.type: Easing.OutQuint }
                    }
                }

                M3Button {
                    id: finishBtn
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 170 * root.uiScale
                    height: 52 * root.uiScale
                    uiScale: root.uiScale
                    iconFontFamily: root.materialFont
                    text: "Finish"
                    iconGlyph: "\ue876"
                    baseColor: root.btnBase
                    hoverColor: root.btnHover
                    pressColor: root.btnPress
                    textColor: root.btnText
                    visible: opacity > 0.01
                    opacity: root.installFinished ? 1.0 : 0.0
                    scale: root.installFinished ? 1.0 : 0.86

                    Behavior on opacity { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 480; easing.type: Easing.OutQuint } }

                    onClicked: finishDialog.open()
                }
            }
        }
    }

    M3Dialog {
        id: finishDialog
        uiScale: root.uiScale
        accentColor: root.accentColor
        cardColor: root.cardColor
        borderColor: root.surfaceColor
        textColor: root.textPrimary
        subtleColor: root.textSubtle
        title: "Install finished!"
        message: "What to do now?"
        cancelText: "Shutdown"
        confirmText: "Reboot to NuLL"
        onCancelled: {
            console.log("[NuLL] Shutdown selected")
            if (typeof backend !== "undefined" && backend) backend.powerAction("shutdown")
            if (!root.kioskMode) Qt.quit()
        }
        onConfirmed: {
            console.log("[NuLL] Reboot to NuLL selected")
            if (typeof backend !== "undefined" && backend) backend.powerAction("reboot")
            if (!root.kioskMode) Qt.quit()
        }
    }
}
