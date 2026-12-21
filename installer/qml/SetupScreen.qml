import QtQuick
import "components"

Item {
    id: root
    anchors.fill: parent
    visible: false

    property real uiScale: 1.0
    property string materialFont: ""
    property string robotoMonoFont: ""
    property color bgColor: "#1d1b20"
    property color surfaceColor: "#322f35"
    onSurfaceColorChanged: {
        topEar.requestPaint()
        botEar.requestPaint()
    }
    property color textPrimary: "#ffffff"
    property color textSubtle: "#e6e1e5"
    property string logoSource: "../assets/logo.png"
    property color accentColor: "#d0bcff"
    property color accentStrong: "#6750a4"
    property color accentContainer: "#e8def8"
    property color accentOnContainer: "#1d1b20"
    property color btnBase: "#4a4459"
    property color btnHover: "#5a536c"
    property color btnPress: "#3c3749"
    property color cardColor: "#2b2830"
    property bool isLightTheme: false

    signal backRequested()
    signal summaryRequested(var config)

    property int currentCategory: 0
    property int transitionDir: 1
    property string timezoneSearch: ""
    property string timezone: "UTC"
    property string locale: "en_US.UTF-8"
    property string keymap: "us"
    property bool ntpEnabled: true

    property string selectedNetwork: ""
    property string selectedNetworkSub: "Select an interface or Wi-Fi network"
    property bool useFastMirrors: true
    property bool scanningNet: false

    property string targetDisk: "/dev/nvme0n1"
    property string filesystem: "btrfs"
    property bool wipeDisk: true
    property int swapSizeGb: 8

    property string hostname: "null-pc"
    property string sudoUsername: "root"
    property string sudoPassword: ""
    property var extraUsers: []
    property var userListModel: []

    property string selectedKernel: "linux-null"
    property string bootloader: "systemd-boot"
    property bool installBootSplash: true

    property string aurHelper: "paru"
    property string selectedDesktop: "Pure TTY"
    property string selectedDm: "Auto"
    property bool enableMultilib: true
    property bool compileFromSource: false
    property bool stackDev: false
    property bool stackGaming: false
    property bool installMatugen: false
    property bool installQuickshell: false
    property string extraPackages: ""
    readonly property bool isWmSelected: selectedDesktop === "Hyprland" || selectedDesktop === "Niri" || selectedDesktop === "Sway"

    property var allTimezones: []
    property var filteredTimezones: []
    property var networkList: [
        { title: "Scanning networks...", subtitle: "Please wait", rightText: "...", kind: "none" }
    ]
    property var diskList: []

    readonly property var localeOptions: [
        { title: "en_US.UTF-8", subtitle: "English (United States)", rightText: "UTF-8" },
        { title: "ru_RU.UTF-8", subtitle: "Russian (Russia)", rightText: "UTF-8" },
        { title: "uk_UA.UTF-8", subtitle: "Ukrainian (Ukraine)", rightText: "UTF-8" },
        { title: "de_DE.UTF-8", subtitle: "German (Germany)", rightText: "UTF-8" }
    ]

    readonly property var fsOptions: [
        { title: "btrfs", subtitle: "Modern CoW filesystem with snapshots", rightText: "Default" },
        { title: "ext4", subtitle: "Classic, rock-solid Linux filesystem", rightText: "Stable" },
        { title: "xfs", subtitle: "High-performance journaling filesystem", rightText: "Fast" }
    ]

    readonly property var kernelOptions: [
        { title: "linux-null", subtitle: "NuLL modified CachyOS kernel (ThinLTO + v3 + Rust)", rightText: "Default" },
        { title: "linux", subtitle: "Standard stable Arch Linux kernel", rightText: "Arch" },
        { title: "linux-cachyos", subtitle: "CachyOS BORE scheduler performance kernel", rightText: "CachyOS" },
        { title: "linux-zen", subtitle: "Tuned for desktop & gaming responsiveness", rightText: "Zen" },
        { title: "linux-lts", subtitle: "Long-term support kernel", rightText: "LTS" }
    ]

    readonly property var desktopOptions: [
        { title: "Pure TTY", subtitle: "Clean terminal only, no GUI", rightText: "Minimal" },
        { title: "Hyprland", subtitle: "Dynamic tiling Wayland compositor", rightText: "Wayland" },
        { title: "Niri", subtitle: "Scrollable-tiling Wayland compositor", rightText: "Wayland" },
        { title: "Sway", subtitle: "i3-compatible Wayland compositor", rightText: "Wayland" },
        { title: "KDE Plasma", subtitle: "Modern full-featured desktop", rightText: "DE" },
        { title: "GNOME", subtitle: "Clean, distraction-free desktop", rightText: "DE" },
        { title: "XFCE", subtitle: "Lightweight classic X11 desktop", rightText: "DE" }
    ]

    readonly property var dmOptions: [
        { title: "Auto", subtitle: "Default for chosen DE (or TTY for WMs)", rightText: "Auto" },
        { title: "sddm", subtitle: "Modern Qt/QML display manager", rightText: "Wayland/X11" },
        { title: "gdm", subtitle: "GNOME display manager", rightText: "Wayland/X11" },
        { title: "lightdm", subtitle: "Lightweight GTK greeter", rightText: "X11" },
        { title: "ly", subtitle: "Minimal console TUI display manager", rightText: "TUI" },
        { title: "None", subtitle: "No display manager (login via TTY)", rightText: "Clean" }
    ]

    readonly property var bootloaderOptions: [
        { title: "systemd-boot", subtitle: "Minimal UEFI boot manager", rightText: "UEFI" },
        { title: "GRUB", subtitle: "Classic BIOS + UEFI bootloader", rightText: "BIOS/UEFI" }
    ]

    readonly property var aurOptions: [
        { title: "paru", subtitle: "Feature-packed Rust AUR helper", rightText: "AUR" },
        { title: "yay", subtitle: "Yet Another Yogurt (Go AUR helper)", rightText: "AUR" },
        { title: "None", subtitle: "Official Arch repositories only", rightText: "Clean" }
    ]

    readonly property var categories: [
        { name: "Region & Time", icon: "\ue894" },
        { name: "Network", icon: "\ue63e" },
        { name: "Disk & Partitions", icon: "\ue1db" },
        { name: "User & Hostname", icon: "\ue7fd" },
        { name: "Kernel & Boot", icon: "\ue322" },
        { name: "Packages", icon: "\ue5c3" }
    ]

    readonly property real sidebarWidth: Math.max(210 * uiScale, Math.min(280 * uiScale, width * 0.22))
    readonly property real hugRadius: 20 * uiScale

    property var pendingExitCallback: null
    property bool dataLoadedOnce: false

    Connections {
        target: (typeof backend !== "undefined" && backend) ? backend : null
        function onTimezonesReady(zones) {
            root.allTimezones = zones
            root.updateTimezoneFilter()
        }
        function onNetworksReady(items) {
            root.networkList = items
            root.scanningNet = false
            for (var i = 0; i < items.length; i++) {
                if (items[i].connected) {
                    root.selectedNetwork = items[i].title
                    root.selectedNetworkSub = items[i].subtitle + " (" + items[i].rightText + ")"
                    break
                }
            }
        }
        function onDisksReady(disks) {
            root.diskList = disks
            if (disks.length > 0) {
                root.targetDisk = disks[0].device
            }
        }
    }

    function rebuildUserList() {
        var list = []
        list.push({
            title: sudoUsername,
            subtitle: "Primary sudo user (cannot be deleted)",
            rightText: sudoPassword.length > 0 ? "Password set" : "Set password",
            kind: "primary"
        })
        for (var i = 0; i < extraUsers.length; i++) {
            var u = extraUsers[i]
            list.push({
                title: u.username,
                subtitle: u.isSudo ? "Additional sudo user" : "Standard user",
                rightText: "Edit / Remove",
                kind: "extra",
                extraIdx: i
            })
        }
        list.push({
            title: "+ Create new user",
            subtitle: "Add another user account",
            rightText: "Add",
            kind: "add"
        })
        userListModel = list
    }

    function updateTimezoneFilter() {
        var q = timezoneSearch.toLowerCase().trim()
        var out = []
        for (var i = 0; i < allTimezones.length; i++) {
            var tz = allTimezones[i]
            if (q === "" || tz.toLowerCase().indexOf(q) !== -1) {
                var parts = tz.split("/")
                out.push({
                    title: tz,
                    subtitle: parts.length > 1 ? parts[0] : "UTC",
                    rightText: tz === timezone ? "Active" : ""
                })
                if (out.length >= 40) break
            }
        }
        filteredTimezones = out
    }

    function switchCategory(idx, dir) {
        if (idx === currentCategory) return
        transitionDir = dir
        currentCategory = idx
        pageTransition.restart()
    }

    function enterScreen() {
        rebuildUserList()
        topEar.requestPaint()
        botEar.requestPaint()
        if (!dataLoadedOnce && typeof backend !== "undefined" && backend) {
            dataLoadedOnce = true
            backend.loadAllAsync()
        }
        visible = true
        sidebarGroup.x = -sidebarWidth - hugRadius
        contentGroup.opacity = 0
        contentGroup.xOffset = 44 * uiScale
        enterAnim.restart()
    }

    function exitScreen(onDone) {
        pendingExitCallback = onDone
        exitAnim.restart()
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: sidebarGroup; property: "x"; to: 0; duration: 600; easing.type: Easing.OutQuint }
        NumberAnimation { target: contentGroup; property: "opacity"; to: 1; duration: 480; easing.type: Easing.OutCubic }
        NumberAnimation { target: contentGroup; property: "xOffset"; to: 0; duration: 600; easing.type: Easing.OutQuint }
    }

    SequentialAnimation {
        id: exitAnim
        ParallelAnimation {
            NumberAnimation { target: sidebarGroup; property: "x"; to: -root.sidebarWidth - root.hugRadius; duration: 500; easing.type: Easing.OutQuint }
            NumberAnimation { target: contentGroup; property: "opacity"; to: 0; duration: 360; easing.type: Easing.OutCubic }
            NumberAnimation { target: contentGroup; property: "xOffset"; to: 40 * root.uiScale; duration: 480; easing.type: Easing.OutQuint }
        }
        ScriptAction {
            script: {
                root.visible = false
                if (root.pendingExitCallback) {
                    var cb = root.pendingExitCallback
                    root.pendingExitCallback = null
                    cb()
                }
            }
        }
    }

    ParallelAnimation {
        id: pageTransition
        NumberAnimation { target: pagesContainer; property: "opacity"; from: 0; to: 1; duration: 340; easing.type: Easing.OutCubic }
        NumberAnimation { target: pagesContainer; property: "xOffset"; from: root.transitionDir * 36 * root.uiScale; to: 0; duration: 460; easing.type: Easing.OutQuint }
    }

    Item {
        id: sidebarGroup
        x: 0
        y: 0
        width: root.sidebarWidth + root.hugRadius
        height: parent.height

        Rectangle {
            id: sidebarPanel
            x: 0
            y: 0
            width: root.sidebarWidth
            height: parent.height
            color: root.surfaceColor

            Row {
                id: sideHeader
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 24 * root.uiScale
                anchors.leftMargin: 20 * root.uiScale
                spacing: 10 * root.uiScale

                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28 * root.uiScale
                    height: 26 * root.uiScale
                    source: root.logoSource
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                    smooth: true
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "NuLL"
                    color: root.textPrimary
                    font.family: root.robotoMonoFont
                    font.pixelSize: Math.round(22 * root.uiScale)
                    font.weight: Font.Bold
                }
            }

            Column {
                anchors.top: sideHeader.bottom
                anchors.topMargin: 24 * root.uiScale
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 4 * root.uiScale

                Repeater {
                    model: root.categories

                    delegate: Rectangle {
                        id: catItem
                        width: sidebarPanel.width
                        height: 50 * root.uiScale
                        color: root.currentCategory === index ? (root.isLightTheme ? root.accentContainer : root.accentStrong) : "transparent"

                        Behavior on color { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 18 * root.uiScale
                            spacing: 12 * root.uiScale

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: index < root.currentCategory ? "\ue876" : modelData.icon
                                color: root.currentCategory === index
                                       ? (root.isLightTheme ? "#1d1b20" : "#ffffff")
                                       : (index < root.currentCategory ? root.accentColor : (root.isLightTheme ? "#625b71" : "#8b8594"))
                                font.family: root.materialFont
                                font.pixelSize: Math.round(20 * root.uiScale)
                                Behavior on color { ColorAnimation { duration: 220 } }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name
                                color: root.currentCategory === index
                                       ? (root.isLightTheme ? "#1d1b20" : "#ffffff")
                                       : (index < root.currentCategory ? root.textPrimary : (root.isLightTheme ? "#625b71" : "#8b8594"))
                                font.family: "Inter, Noto Sans, DejaVu Sans, sans-serif"
                                font.pixelSize: Math.round(14 * root.uiScale)
                                font.weight: root.currentCategory === index ? Font.Medium : Font.Normal
                                Behavior on color { ColorAnimation { duration: 220 } }
                            }
                        }
                    }
                }
            }
        }

        Canvas {
            id: topEar
            x: root.sidebarWidth
            y: 0
            width: root.hugRadius
            height: root.hugRadius
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.fillStyle = root.surfaceColor
                ctx.beginPath()
                ctx.moveTo(0, 0)
                ctx.lineTo(width, 0)
                ctx.arc(width, height, width, -Math.PI / 2, Math.PI, true)
                ctx.closePath()
                ctx.fill()
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }

        Canvas {
            id: botEar
            x: root.sidebarWidth
            y: parent.height - root.hugRadius
            width: root.hugRadius
            height: root.hugRadius
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.fillStyle = root.surfaceColor
                ctx.beginPath()
                ctx.moveTo(0, height)
                ctx.lineTo(width, height)
                ctx.arc(width, 0, width, Math.PI / 2, Math.PI, false)
                ctx.closePath()
                ctx.fill()
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }
    }

    Item {
        id: contentGroup
        anchors.left: parent.left
        anchors.leftMargin: root.sidebarWidth + 44 * root.uiScale
        anchors.right: parent.right
        anchors.rightMargin: 44 * root.uiScale
        anchors.top: parent.top
        anchors.topMargin: 34 * root.uiScale
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30 * root.uiScale

        property real xOffset: 0
        transform: Translate { x: contentGroup.xOffset }

        Column {
            id: pageHeader
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 4 * root.uiScale

            Text {
                text: (root.currentCategory + 1) + " / " + root.categories.length
                color: root.accentColor
                font.family: root.robotoMonoFont
                font.pixelSize: Math.round(14 * root.uiScale)
                font.weight: Font.Bold
            }

            Text {
                text: root.categories[root.currentCategory].name
                color: root.textPrimary
                font.family: root.robotoMonoFont
                font.pixelSize: Math.round(34 * root.uiScale)
                font.weight: Font.Bold
            }
        }

        Item {
            id: pagesContainer
            anchors.top: pageHeader.bottom
            anchors.topMargin: 28 * root.uiScale
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: bottomNav.top
            anchors.bottomMargin: 20 * root.uiScale

            property real xOffset: 0
            transform: Translate { x: pagesContainer.xOffset }

            Row {
                visible: root.currentCategory === 0
                anchors.fill: parent
                spacing: 32 * root.uiScale

                Column {
                    width: (parent.width - parent.spacing) * 0.54
                    spacing: 16 * root.uiScale

                    M3TextField {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        borderColor: root.surfaceColor
                        accentStrong: root.accentStrong
                    surfaceColor: root.surfaceColor
                        width: parent.width
                        uiScale: root.uiScale
                        iconFontFamily: root.materialFont
                        leadingIcon: "\ue8b6"
                        pillStyle: true
                        label: "Search Timezone (" + root.timezone + ")"
                        text: root.timezoneSearch
                        onTextChanged: {
                            root.timezoneSearch = text
                            root.updateTimezoneFilter()
                        }
                    }

                    M3GroupedList {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        accentStrong: root.accentStrong
                        accentContainer: root.accentContainer
                        isLightTheme: root.isLightTheme
                        bgMaskColor: root.bgColor
                        width: parent.width
                        uiScale: root.uiScale
                        monoFont: root.robotoMonoFont
                        maxVisibleHeight: Math.max(220 * root.uiScale, pagesContainer.height - 86 * root.uiScale)
                        modelDataList: root.filteredTimezones
                        selectedValue: root.timezone
                        onItemPicked: function(idx, item) {
                            root.timezone = item.title
                            root.updateTimezoneFilter()
                        }
                    }
                }

                Column {
                    width: (parent.width - parent.spacing) * 0.46
                    spacing: 18 * root.uiScale

                    Text {
                        text: "System Locale"
                        color: "#cac4d0"
                        font.family: root.robotoMonoFont
                        font.pixelSize: Math.round(15 * root.uiScale)
                    }

                    M3GroupedList {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        accentStrong: root.accentStrong
                        accentContainer: root.accentContainer
                        isLightTheme: root.isLightTheme
                        bgMaskColor: root.bgColor
                        width: parent.width
                        uiScale: root.uiScale
                        monoFont: root.robotoMonoFont
                        maxVisibleHeight: 288 * root.uiScale
                        modelDataList: root.localeOptions
                        selectedValue: root.locale
                        onItemPicked: function(idx, item) {
                            root.locale = item.title
                        }
                    }

                    Row {
                        spacing: 14 * root.uiScale
                        M3Switch {
                            activeTrack: root.accentStrong
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            checked: root.ntpEnabled
                            onToggled: function(val) { root.ntpEnabled = val }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "NTP Time Sync (systemd-timesyncd)"
                            color: "#e6e1e5"
                            font.pixelSize: Math.round(16 * root.uiScale)
                        }
                    }
                }
            }

            Row {
                visible: root.currentCategory === 1
                anchors.fill: parent
                spacing: 32 * root.uiScale

                Column {
                    width: (parent.width - parent.spacing) * 0.58
                    spacing: 16 * root.uiScale

                    Row {
                        width: parent.width
                        spacing: 16 * root.uiScale

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Available Interfaces & Wi-Fi"
                            color: "#cac4d0"
                            font.family: root.robotoMonoFont
                            font.pixelSize: Math.round(15 * root.uiScale)
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 112 * root.uiScale
                            height: 36 * root.uiScale
                            radius: 18 * root.uiScale
                            color: scanArea.pressed ? root.btnPress : (scanArea.containsMouse ? root.btnHover : root.btnBase)
                            scale: scanArea.pressed ? 0.95 : 1.0
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutQuint } }
                            Text {
                                anchors.centerIn: parent
                                text: root.scanningNet ? "Scanning..." : "Rescan"
                                color: "#ffffff"
                                font.pixelSize: Math.round(13 * root.uiScale)
                            }
                            MouseArea {
                                id: scanArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!root.scanningNet && typeof backend !== "undefined" && backend) {
                                        root.scanningNet = true
                                        backend.rescanNetworksAsync()
                                    }
                                }
                            }
                        }
                    }

                    M3GroupedList {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        accentStrong: root.accentStrong
                        accentContainer: root.accentContainer
                        isLightTheme: root.isLightTheme
                        bgMaskColor: root.bgColor
                        width: parent.width
                        uiScale: root.uiScale
                        monoFont: root.robotoMonoFont
                        maxVisibleHeight: Math.max(240 * root.uiScale, pagesContainer.height - 64 * root.uiScale)
                        modelDataList: root.networkList
                        selectedValue: root.selectedNetwork
                        onItemPicked: function(idx, item) {
                            root.selectedNetwork = item.title
                            root.selectedNetworkSub = item.subtitle + " (" + item.rightText + ")"
                        }
                    }
                }

                Column {
                    width: (parent.width - parent.spacing) * 0.42
                    spacing: 20 * root.uiScale

                    Text {
                        text: "Connection & Mirrors"
                        color: "#cac4d0"
                        font.family: root.robotoMonoFont
                        font.pixelSize: Math.round(15 * root.uiScale)
                    }

                    Rectangle {
                        width: parent.width
                        height: netInfoCol.height + 36 * root.uiScale
                        radius: 22 * root.uiScale
                        color: root.cardColor

                        Column {
                            id: netInfoCol
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 20 * root.uiScale
                            spacing: 8 * root.uiScale

                            Text {
                                text: root.selectedNetwork !== "" ? root.selectedNetwork : "No selection"
                                color: "#ffffff"
                                font.family: root.robotoMonoFont
                                font.pixelSize: Math.round(18 * root.uiScale)
                                font.weight: Font.Bold
                            }
                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: root.selectedNetworkSub
                                color: "#cac4d0"
                                font.pixelSize: Math.round(14 * root.uiScale)
                            }
                        }
                    }

                    Row {
                        spacing: 14 * root.uiScale
                        M3Switch {
                            activeTrack: root.accentStrong
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            checked: root.useFastMirrors
                            onToggled: function(val) { root.useFastMirrors = val }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Auto-rank fastest Arch mirrors"
                            color: "#e6e1e5"
                            font.pixelSize: Math.round(16 * root.uiScale)
                        }
                    }
                }
            }

            Row {
                visible: root.currentCategory === 2
                anchors.fill: parent
                spacing: 32 * root.uiScale

                Column {
                    width: (parent.width - parent.spacing) * 0.54
                    spacing: 18 * root.uiScale

                    Text {
                        text: "Target Storage Device"
                        color: "#cac4d0"
                        font.family: root.robotoMonoFont
                        font.pixelSize: Math.round(15 * root.uiScale)
                    }

                    M3GroupedList {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        accentStrong: root.accentStrong
                        accentContainer: root.accentContainer
                        isLightTheme: root.isLightTheme
                        bgMaskColor: root.bgColor
                        width: parent.width
                        uiScale: root.uiScale
                        monoFont: root.robotoMonoFont
                        maxVisibleHeight: Math.max(220 * root.uiScale, pagesContainer.height * 0.42)
                        modelDataList: root.diskList
                        selectedValue: root.targetDisk
                        onItemPicked: function(idx, item) {
                            root.targetDisk = item.device
                        }
                    }

                    Text {
                        text: "Root Filesystem"
                        color: "#cac4d0"
                        font.family: root.robotoMonoFont
                        font.pixelSize: Math.round(15 * root.uiScale)
                    }

                    M3GroupedList {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        accentStrong: root.accentStrong
                        accentContainer: root.accentContainer
                        isLightTheme: root.isLightTheme
                        bgMaskColor: root.bgColor
                        width: parent.width
                        uiScale: root.uiScale
                        monoFont: root.robotoMonoFont
                        maxVisibleHeight: 220 * root.uiScale
                        modelDataList: root.fsOptions
                        selectedValue: root.filesystem
                        onItemPicked: function(idx, item) {
                            root.filesystem = item.title
                        }
                    }
                }

                Column {
                    width: (parent.width - parent.spacing) * 0.46
                    spacing: 22 * root.uiScale

                    Row {
                        spacing: 14 * root.uiScale
                        M3Switch {
                            activeTrack: root.accentStrong
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            checked: root.wipeDisk
                            onToggled: function(val) { root.wipeDisk = val }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Wipe drive & create GPT layout"
                            color: "#e6e1e5"
                            font.pixelSize: Math.round(16 * root.uiScale)
                        }
                    }

                    Row {
                        spacing: 24 * root.uiScale
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10 * root.uiScale
                            Text {
                                text: "Swap / ZRAM Size: " + root.swapSizeGb + " GB"
                                color: "#e6e1e5"
                                font.family: root.robotoMonoFont
                                font.pixelSize: Math.round(15 * root.uiScale)
                            }
                            M3Slider {
                            accentColor: root.accentColor
                            accentStrong: root.accentStrong
                                uiScale: root.uiScale
                                minimumValue: 0
                                maximumValue: 32
                                stepSize: 1
                                value: root.swapSizeGb
                                onMoved: function(v) { root.swapSizeGb = Math.round(v) }
                            }
                        }
                        M3NumberPicker {
                            accentColor: root.accentColor
                        cardColor: root.cardColor
                        borderColor: root.surfaceColor
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            fontFamily: root.robotoMonoFont
                            unit: "GB"
                            minimumValue: 0
                            maximumValue: 32
                            value: root.swapSizeGb
                            onValueEdited: function(v) { root.swapSizeGb = v }
                        }
                    }
                }
            }

            Column {
                visible: root.currentCategory === 3
                spacing: 20 * root.uiScale
                width: Math.min(620 * root.uiScale, parent.width)

                Row {
                    width: parent.width
                    spacing: 12 * root.uiScale

                    M3TextField {
                        id: hostField
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        borderColor: root.surfaceColor
                        accentStrong: root.accentStrong
                    surfaceColor: root.surfaceColor
                        width: parent.width - 68 * root.uiScale
                        uiScale: root.uiScale
                        iconFontFamily: root.materialFont
                        label: "Hostname"
                        text: root.hostname
                        maxLength: 20
                        supportingText: "Machine name on the network"
                        onTextChanged: root.hostname = text
                    }

                    Rectangle {
                        id: diceBtn
                        width: 56 * root.uiScale
                        height: 56 * root.uiScale
                        radius: diceArea.pressed ? (height / 2) : (diceArea.containsMouse ? 14 * root.uiScale : 18 * root.uiScale)
                        color: diceArea.pressed ? root.btnPress : (diceArea.containsMouse ? root.btnHover : root.btnBase)
                        scale: diceArea.pressed ? 0.92 : 1.0

                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutQuint } }

                        readonly property var hostPool: ["larp", "null-pc", "arch-box", "void-rig", "cyber-larp", "zen-node", "neko-work", "ghost-tty"]
                        property real spinAngle: 0

                        Text {
                            anchors.centerIn: parent
                            text: "\ueb40" // casino / dice
                            color: "#ffffff"
                            font.family: root.materialFont
                            font.pixelSize: Math.round(24 * root.uiScale)
                            rotation: diceBtn.spinAngle
                            Behavior on rotation { NumberAnimation { duration: 360; easing.type: Easing.OutQuint } }
                        }

                        MouseArea {
                            id: diceArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                diceBtn.spinAngle += 180
                                var pool = diceBtn.hostPool
                                var pick = pool[Math.floor(Math.random() * pool.length)]
                                if (pick === root.hostname) {
                                    pick = pool[(pool.indexOf(pick) + 1) % pool.length]
                                }
                                root.hostname = pick
                                hostField.text = pick
                            }
                        }
                    }
                }

                Text {
                    id: userReqHint
                    property bool showError: false
                    text: showError
                          ? "Required: set root password AND create at least one regular user!"
                          : "User Accounts (set root password + add at least one regular user)"
                    color: showError ? "#f2b8b5" : "#cac4d0"
                    font.family: root.robotoMonoFont
                    font.pixelSize: Math.round(14 * root.uiScale)
                }

                M3GroupedList {
                    accentColor: root.accentColor
                    accentStrong: root.accentStrong
                    cardColor: root.cardColor
                    accentContainer: root.accentContainer
                    width: parent.width
                    uiScale: root.uiScale
                    monoFont: root.robotoMonoFont
                    maxVisibleHeight: Math.max(240 * root.uiScale, pagesContainer.height - 140 * root.uiScale)
                    modelDataList: root.userListModel
                    onItemPicked: function(idx, item) {
                        if (item.kind === "primary") {
                            userModal.openForPrimary(root.sudoUsername, root.sudoPassword)
                        } else if (item.kind === "extra") {
                            var u = root.extraUsers[item.extraIdx]
                            userModal.openForEditExtra(item.extraIdx, u.username, u.password, u.isSudo)
                        } else if (item.kind === "add") {
                            userModal.openForCreate()
                        }
                    }
                }
            }

            Row {
                visible: root.currentCategory === 4
                anchors.fill: parent
                spacing: 32 * root.uiScale

                Column {
                    width: (parent.width - parent.spacing) * 0.52
                    spacing: 14 * root.uiScale

                    Text {
                        text: "Kernel"
                        color: "#cac4d0"
                        font.family: root.robotoMonoFont
                        font.pixelSize: Math.round(15 * root.uiScale)
                    }

                    M3GroupedList {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        accentStrong: root.accentStrong
                        accentContainer: root.accentContainer
                        isLightTheme: root.isLightTheme
                        bgMaskColor: root.bgColor
                        width: parent.width
                        uiScale: root.uiScale
                        monoFont: root.robotoMonoFont
                        maxVisibleHeight: Math.max(295 * root.uiScale, pagesContainer.height - 40 * root.uiScale)
                        modelDataList: root.kernelOptions
                        selectedValue: root.selectedKernel
                        onItemPicked: function(idx, item) {
                            root.selectedKernel = item.title
                        }
                    }
                }

                Column {
                    width: (parent.width - parent.spacing) * 0.48
                    spacing: 14 * root.uiScale

                    Text {
                        text: "Bootloader"
                        color: "#cac4d0"
                        font.family: root.robotoMonoFont
                        font.pixelSize: Math.round(15 * root.uiScale)
                    }

                    M3GroupedList {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        accentStrong: root.accentStrong
                        accentContainer: root.accentContainer
                        isLightTheme: root.isLightTheme
                        bgMaskColor: root.bgColor
                        width: parent.width
                        uiScale: root.uiScale
                        monoFont: root.robotoMonoFont
                        maxVisibleHeight: 180 * root.uiScale
                        modelDataList: root.bootloaderOptions
                        selectedValue: root.bootloader
                        onItemPicked: function(idx, item) {
                            root.bootloader = item.title
                        }
                    }

                    Row {
                        spacing: 14 * root.uiScale
                        M3Switch {
                            activeTrack: root.accentStrong
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            checked: root.installBootSplash
                            onToggled: function(val) { root.installBootSplash = val }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Install NuLL boot splash logo (Plymouth)"
                            color: root.textSubtle
                            font.pixelSize: Math.round(15 * root.uiScale)
                        }
                    }
                }
            }

            Row {
                visible: root.currentCategory === 5
                anchors.fill: parent
                spacing: 32 * root.uiScale

                Flickable {
                    width: (parent.width - parent.spacing) * 0.48
                    height: parent.height
                    contentWidth: width
                    contentHeight: leftPkgCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: leftPkgCol
                        width: parent.width
                        spacing: 14 * root.uiScale

                        Text {
                            text: "Desktop / Window Manager"
                            color: "#cac4d0"
                            font.family: root.robotoMonoFont
                            font.pixelSize: Math.round(15 * root.uiScale)
                        }

                        M3GroupedList {
                            accentColor: root.accentColor
                            cardColor: root.cardColor
                            accentStrong: root.accentStrong
                            accentContainer: root.accentContainer
                            isLightTheme: root.isLightTheme
                            bgMaskColor: root.bgColor
                            width: parent.width
                            uiScale: root.uiScale
                            monoFont: root.robotoMonoFont
                            maxVisibleHeight: 600 * root.uiScale
                            modelDataList: root.desktopOptions
                            selectedValue: root.selectedDesktop
                            onItemPicked: function(idx, item) {
                                root.selectedDesktop = item.title
                            }
                        }

                        Text {
                            text: "Display Manager"
                            color: "#cac4d0"
                            font.family: root.robotoMonoFont
                            font.pixelSize: Math.round(15 * root.uiScale)
                        }

                        M3GroupedList {
                            accentColor: root.accentColor
                            cardColor: root.cardColor
                            accentStrong: root.accentStrong
                            accentContainer: root.accentContainer
                            isLightTheme: root.isLightTheme
                            bgMaskColor: root.bgColor
                            width: parent.width
                            uiScale: root.uiScale
                            monoFont: root.robotoMonoFont
                            maxVisibleHeight: 520 * root.uiScale
                            modelDataList: root.dmOptions
                            selectedValue: root.selectedDm
                            onItemPicked: function(idx, item) {
                                root.selectedDm = item.title
                            }
                        }
                    }
                }

                Flickable {
                    width: (parent.width - parent.spacing) * 0.52
                    height: parent.height
                    contentWidth: width
                    contentHeight: rightPkgCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: rightPkgCol
                        width: parent.width
                        spacing: 14 * root.uiScale

                    Text {
                        text: "AUR Helper"
                        color: "#cac4d0"
                        font.family: root.robotoMonoFont
                        font.pixelSize: Math.round(15 * root.uiScale)
                    }

                    M3GroupedList {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        accentStrong: root.accentStrong
                        accentContainer: root.accentContainer
                        isLightTheme: root.isLightTheme
                        bgMaskColor: root.bgColor
                        width: parent.width
                        uiScale: root.uiScale
                        monoFont: root.robotoMonoFont
                        maxVisibleHeight: 260 * root.uiScale
                        modelDataList: root.aurOptions
                        selectedValue: root.aurHelper
                        onItemPicked: function(idx, item) {
                            root.aurHelper = item.title
                        }
                    }

                    Row {
                        spacing: 14 * root.uiScale
                        M3Switch {
                            activeTrack: root.accentStrong
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            checked: root.enableMultilib
                            onToggled: function(val) { root.enableMultilib = val }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Enable [multilib] repository"
                            color: "#e6e1e5"
                            font.pixelSize: Math.round(15 * root.uiScale)
                        }
                    }

                    Row {
                        spacing: 14 * root.uiScale
                        M3Switch {
                            activeTrack: root.accentStrong
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            checked: root.compileFromSource
                            onToggled: function(val) { root.compileFromSource = val }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Compile from source (makepkg / PKGBUILDs)"
                            color: "#e6e1e5"
                            font.pixelSize: Math.round(15 * root.uiScale)
                        }
                    }

                    Row {
                        spacing: 14 * root.uiScale
                        M3Switch {
                            activeTrack: root.accentStrong
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            checked: root.stackDev
                            onToggled: function(val) { root.stackDev = val }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Dev Stack (git, neovim, docker, base-devel)"
                            color: "#e6e1e5"
                            font.pixelSize: Math.round(15 * root.uiScale)
                        }
                    }

                    Row {
                        spacing: 14 * root.uiScale
                        M3Switch {
                            activeTrack: root.accentStrong
                            anchors.verticalCenter: parent.verticalCenter
                            uiScale: root.uiScale
                            checked: root.stackGaming
                            onToggled: function(val) { root.stackGaming = val }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Gaming & Media (PipeWire, Mesa, Vulkan)"
                            color: "#e6e1e5"
                            font.pixelSize: Math.round(15 * root.uiScale)
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: 12 * root.uiScale
                        visible: root.isWmSelected

                        Row {
                            spacing: 14 * root.uiScale
                            M3Switch {
                                anchors.verticalCenter: parent.verticalCenter
                                uiScale: root.uiScale
                                activeTrack: root.accentStrong
                                checked: root.installMatugen
                                onToggled: function(val) { root.installMatugen = val }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "matugen (Material You color generator)"
                                color: "#e6e1e5"
                                font.pixelSize: Math.round(15 * root.uiScale)
                            }
                        }

                        Row {
                            spacing: 14 * root.uiScale
                            M3Switch {
                                anchors.verticalCenter: parent.verticalCenter
                                uiScale: root.uiScale
                                activeTrack: root.accentStrong
                                checked: root.installQuickshell
                                onToggled: function(val) { root.installQuickshell = val }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "quickshell (qs — QtQuick Wayland shell)"
                                color: "#e6e1e5"
                                font.pixelSize: Math.round(15 * root.uiScale)
                            }
                        }
                    }

                    M3TextField {
                        accentColor: root.accentColor
                        cardColor: root.cardColor
                        borderColor: root.surfaceColor
                        accentStrong: root.accentStrong
                    surfaceColor: root.surfaceColor
                        width: parent.width
                        uiScale: root.uiScale
                        iconFontFamily: root.materialFont
                        leadingIcon: "\ue8b6"
                        pillStyle: true
                        label: "Extra packages"
                        text: root.extraPackages
                        supportingText: "Space-separated pacman / AUR packages"
                        onTextChanged: root.extraPackages = text
                    }
                    }
                }
            }
        }

        M3SplitNav {
            id: bottomNav
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            uiScale: root.uiScale
            iconFontFamily: root.materialFont
            containerColor: root.accentContainer
            fgColor: root.accentOnContainer
            showBack: root.currentCategory > 0
            backText: "Back"
            nextText: root.currentCategory === root.categories.length - 1 ? "Summary" : "Next"
            nextIcon: root.currentCategory === root.categories.length - 1 ? "\ue876" : "\ue5c8"

            onBackClicked: {
                if (root.currentCategory > 0) {
                    root.switchCategory(root.currentCategory - 1, -1)
                }
            }

            onNextClicked: {
                if (root.currentCategory === 3 && (root.sudoPassword.length === 0 || root.extraUsers.length === 0)) {
                    userReqHint.showError = true
                    return
                }
                userReqHint.showError = false
                if (root.currentCategory < root.categories.length - 1) {
                    root.switchCategory(root.currentCategory + 1, 1)
                } else {
                    root.exitScreen(function() {
                        root.summaryRequested({
                            timezone: root.timezone,
                            locale: root.locale,
                            targetDisk: root.targetDisk,
                            username: root.sudoUsername,
                            password: root.sudoPassword,
                            extraUsers: root.extraUsers,
                            hostname: root.hostname,
                            kernel: root.selectedKernel,
                            bootloader: root.bootloader,
                            bootSplash: root.installBootSplash,
                            desktop: root.selectedDesktop,
                            dm: root.selectedDm,
                            aurHelper: root.aurHelper,
                            enableMultilib: root.enableMultilib,
                            compileFromSource: root.compileFromSource,
                            stackDev: root.stackDev,
                            stackGaming: root.stackGaming,
                            installMatugen: root.installMatugen,
                            installQuickshell: root.installQuickshell,
                            extraPackages: root.extraPackages
                        })
                    })
                }
            }
        }
    }

    Item {
        id: userModal
        anchors.fill: parent
        visible: opacity > 0.01
        opacity: 0
        z: 120

        property string mode: "primary"
        property int editIdx: -1
        property string uName: ""
        property string uPass: ""
        property bool uSudo: false

        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        function openForPrimary(name, pass) {
            mode = "primary"
            uName = name
            uPass = pass
            uSudo = true
            modalUserField.text = name
            modalPassField.text = pass
            modalPassField.showPassword = false
            opacity = 1
            modalCard.scale = 1.0
        }

        function openForCreate() {
            mode = "create"
            uName = ""
            uPass = ""
            uSudo = false
            modalUserField.text = ""
            modalPassField.text = ""
            modalPassField.showPassword = false
            opacity = 1
            modalCard.scale = 1.0
        }

        function openForEditExtra(idx, name, pass, isSudo) {
            mode = "edit"
            editIdx = idx
            uName = name
            uPass = pass
            uSudo = isSudo
            modalUserField.text = name
            modalPassField.text = pass
            modalPassField.showPassword = false
            opacity = 1
            modalCard.scale = 1.0
        }

        function close() {
            opacity = 0
            modalCard.scale = 0.92
            uName = ""
            uPass = ""
            modalUserField.text = ""
            modalPassField.text = ""
            modalPassField.showPassword = false
        }

        Rectangle {
            anchors.fill: parent
            color: "#88000000"
            MouseArea {
                anchors.fill: parent
                onClicked: userModal.close()
            }
        }

        Rectangle {
            id: modalCard
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.85, 440 * root.uiScale)
            height: modalCol.height + 48 * root.uiScale
            radius: 28 * root.uiScale
            color: root.cardColor
            border.width: 1
            border.color: root.surfaceColor
            scale: 0.92

            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

            Column {
                id: modalCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 24 * root.uiScale
                spacing: 16 * root.uiScale

                Text {
                    text: userModal.mode === "primary"
                          ? "Primary Sudo User"
                          : (userModal.mode === "create" ? "Create New User" : "Edit User")
                    color: "#ffffff"
                    font.family: root.robotoMonoFont
                    font.pixelSize: Math.round(20 * root.uiScale)
                    font.weight: Font.Bold
                }

                M3TextField {
                    id: modalUserField
                    accentColor: root.accentColor
                    accentStrong: root.accentStrong
                    surfaceColor: root.surfaceColor
                    cardColor: root.cardColor
                    borderColor: root.surfaceColor
                    visible: userModal.mode !== "primary"
                    width: parent.width
                    uiScale: root.uiScale
                    iconFontFamily: root.materialFont
                    label: "Username"
                    text: userModal.uName
                    maxLength: 20
                    onTextChanged: userModal.uName = text
                }

                Text {
                    visible: userModal.mode === "primary"
                    text: "Username: root (locked)"
                    color: "#cac4d0"
                    font.family: root.robotoMonoFont
                    font.pixelSize: Math.round(14 * root.uiScale)
                }

                M3TextField {
                    id: modalPassField
                    accentColor: root.accentColor
                    accentStrong: root.accentStrong
                    surfaceColor: root.surfaceColor
                    cardColor: root.cardColor
                    borderColor: root.surfaceColor
                    width: parent.width
                    uiScale: root.uiScale
                    iconFontFamily: root.materialFont
                    label: "Password"
                    passwordMode: true
                    text: userModal.uPass
                    onTextChanged: userModal.uPass = text
                }

                Row {
                    visible: userModal.mode !== "primary"
                    spacing: 12 * root.uiScale
                    M3Switch {
                        activeTrack: root.accentStrong
                        anchors.verticalCenter: parent.verticalCenter
                        uiScale: root.uiScale
                        checked: userModal.uSudo
                        onToggled: function(v) { userModal.uSudo = v }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Grant sudo (wheel) access"
                        color: "#e6e1e5"
                        font.pixelSize: Math.round(14 * root.uiScale)
                    }
                }

                Row {
                    anchors.right: parent.right
                    spacing: 14 * root.uiScale

                    Text {
                        visible: userModal.mode === "edit"
                        text: "Delete"
                        color: "#f2b8b5"
                        font.pixelSize: Math.round(14 * root.uiScale)
                        font.weight: Font.Medium
                        padding: 8 * root.uiScale
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var arr = root.extraUsers.slice()
                                arr.splice(userModal.editIdx, 1)
                                root.extraUsers = arr
                                root.rebuildUserList()
                                userModal.close()
                            }
                        }
                    }

                    Text {
                        text: "Cancel"
                        color: "#cac4d0"
                        font.pixelSize: Math.round(14 * root.uiScale)
                        padding: 8 * root.uiScale
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: userModal.close()
                        }
                    }

                    Text {
                        text: "Save"
                        color: root.accentColor
                        font.pixelSize: Math.round(14 * root.uiScale)
                        font.weight: Font.Bold
                        padding: 8 * root.uiScale
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var cleanName = userModal.uName.trim() || "user"
                                if (userModal.mode === "primary") {
                                    root.sudoUsername = "root"
                                    root.sudoPassword = userModal.uPass
                                } else if (userModal.mode === "create") {
                                    var arr = root.extraUsers.slice()
                                    arr.push({ username: cleanName, password: userModal.uPass, isSudo: userModal.uSudo })
                                    root.extraUsers = arr
                                } else if (userModal.mode === "edit") {
                                    var arr2 = root.extraUsers.slice()
                                    arr2[userModal.editIdx] = { username: cleanName, password: userModal.uPass, isSudo: userModal.uSudo }
                                    root.extraUsers = arr2
                                }
                                root.rebuildUserList()
                                userModal.close()
                            }
                        }
                    }
                }
            }
        }
    }
}
