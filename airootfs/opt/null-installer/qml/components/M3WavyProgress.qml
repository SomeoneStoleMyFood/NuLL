import QtQuick

Item {
    id: root
    property real progress: 0.25 // 0.0 .. 1.0
    property real uiScale: 1.0
    property color activeColor: "#6750a4"
    property color trackColor: "#e6e0e9"

    implicitWidth: 800 * uiScale
    implicitHeight: 38 * uiScale

    property real displayProgress: progress
    Behavior on displayProgress {
        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
    }

    property real wavePhase: 0
    property real prevProgress: progress
    property real surgeBoost: 0

    FrameAnimation {
        running: root.visible
        onTriggered: {
            var dt = Math.max(0.001, frameTime)
            var dp = Math.max(0, root.displayProgress - root.prevProgress)
            root.prevProgress = root.displayProgress

            // Normalized advancement speed (0..1)
            var targetBoost = Math.min(1.0, (dp / dt) * 6.0)
            root.surgeBoost = root.surgeBoost * 0.88 + targetBoost * 0.12

            // Gentle swim with moderate surge while claiming territory
            root.wavePhase = (root.wavePhase + dt * (2.2 + root.surgeBoost * 5.5)) % (Math.PI * 200)
            canvas.requestPaint()
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        layer.enabled: true
        layer.samples: 4

        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()

            var w = width
            var h = height
            var cy = h / 2
            var p = Math.max(0.0, Math.min(1.0, root.displayProgress))
            var strokeW = Math.max(6, 12 * root.uiScale)
            var gap = 16 * root.uiScale
            var pad = strokeW / 2 + 4
            var usableW = Math.max(10, w - pad * 2)
            var splitX = pad + usableW * p

            // Active smooth rounded wavy segment
            if (splitX > pad + 2) {
                var amp = (3.5 + root.surgeBoost * 0.5) * root.uiScale
                var freq = 0.11 / Math.max(0.5, root.uiScale)
                ctx.strokeStyle = root.activeColor
                ctx.lineWidth = strokeW
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                ctx.beginPath()
                var endWaveX = Math.max(pad, Math.min(w - pad, splitX - (p < 0.99 ? gap / 2 : 0)))
                var step = 4
                var prevX = pad
                var prevY = cy + Math.sin(prevX * freq + root.wavePhase) * amp
                ctx.moveTo(prevX, prevY)
                for (var x = pad + step; x <= endWaveX; x += step) {
                    var y = cy + Math.sin(x * freq + root.wavePhase) * amp
                    var midX = (prevX + x) * 0.5
                    var midY = (prevY + y) * 0.5
                    ctx.quadraticCurveTo(prevX, prevY, midX, midY)
                    prevX = x
                    prevY = y
                }
                ctx.lineTo(endWaveX, cy + Math.sin(endWaveX * freq + root.wavePhase) * amp)
                ctx.stroke()
            }

            // End stop dot (only visible when < 99%, with clear gap before it)
            var dotR = 5 * root.uiScale
            var dotX = w - pad
            var dotGap = 14 * root.uiScale

            var trackStart = splitX + gap / 2
            var trackEnd = dotX - dotGap - strokeW / 2
            if (p < 0.99 && trackStart < trackEnd - 4) {
                ctx.strokeStyle = root.trackColor
                ctx.lineWidth = strokeW
                ctx.lineCap = "round"
                ctx.beginPath()
                ctx.moveTo(trackStart, cy)
                ctx.lineTo(trackEnd, cy)
                ctx.stroke()
            }

            if (p < 0.99) {
                ctx.fillStyle = root.activeColor
                ctx.beginPath()
                ctx.arc(dotX, cy, dotR, 0, Math.PI * 2)
                ctx.fill()
            }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }
}
