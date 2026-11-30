pragma Singleton
// one shared reader for CPU / memory / battery / disk: reads /proc and /sys directly, no shell per tick
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: root
    property int cpu: 0
    property int mem: 0
    property int bat: 100
    property int disk: 0
    property string batState: ""
    property string batPath: ""
    property real lastIdle: -1
    property real lastTotal: 0

    FileView {
        id: stat; path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
            if (f.length < 5) return
            const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0)
            if (root.lastIdle >= 0 && total > root.lastTotal)
                root.cpu = Math.max(0, Math.min(100, Math.floor(100 * (1 - (idle - root.lastIdle) / (total - root.lastTotal)))))
            root.lastIdle = idle; root.lastTotal = total
        }
    }
    FileView {
        id: meminfo; path: "/proc/meminfo"
        onLoaded: {
            const t = /MemTotal:\s+(\d+)/.exec(text()), a = /MemAvailable:\s+(\d+)/.exec(text())
            if (t && a) root.mem = Math.floor(100 * (t[1] - a[1]) / t[1])
        }
    }
    FileView { id: cap; path: root.batPath ? root.batPath + "/capacity" : ""; onLoaded: root.bat = parseInt(text()) || 0 }
    FileView { id: st;  path: root.batPath ? root.batPath + "/status"   : ""; onLoaded: root.batState = text().trim() }

    Process {   // battery name once at start
        running: true
        command: ["sh", "-c", "ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1"]
        stdout: StdioCollector { onStreamFinished: root.batPath = text.trim() }
    }
    Process {
        id: df; command: ["df", "--output=pcent", "/"]
        stdout: StdioCollector { onStreamFinished: root.disk = parseInt(text.replace(/\D/g, "")) || 0 }
    }
    Timer {
        interval: 2500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { stat.reload(); meminfo.reload(); if (root.batPath) { cap.reload(); st.reload() } }
    }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: df.running = true }
}
