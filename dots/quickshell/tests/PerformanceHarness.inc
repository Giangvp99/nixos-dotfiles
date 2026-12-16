import QtQuick
import Quickshell
import "services" as Services
import "modules/dashboard" as Dashboard
import "utils/AppSearch.js" as Search
import "utils/SystemMetrics.js" as Metrics

ShellRoot {
    id: root
    property var monitor: Services.SystemMonitor
    property int samples: 0
    property int scans: 0
    property int cycles: 0
    Connections {
        target: root.monitor.sampler
        function onTriggered() { ++root.samples }
    }
    Connections {
        target: root.monitor.discovery
        function onRunningChanged() { if (root.monitor.discovery.running) ++root.scans }
    }
    Loader {
        id: loader
        active: false
        sourceComponent: Dashboard.DashboardContent { width: 1100; height: 750 }
    }
    Timer {
        id: cycle
        interval: 100
        repeat: true
        onTriggered: {
            loader.active = !loader.active
            if (loader.active !== !!loader.item) throw Error("loader mismatch")
            if (!loader.active && ++root.cycles % 25 === 0) {
                console.log("CYCLES", root.cycles)
                if (root.cycles === 100) { stop(); finish.start() }
            }
        }
    }
    Timer {
        id: finish
        interval: 3000
        onTriggered: { console.log("DONE", root.cycles); Qt.quit() }
    }
    Timer {
        interval: 180500
        running: true
        onTriggered: {
            console.log("MONITOR", root.samples, root.scans, root.monitor.cpuHistory.length,
                        root.monitor.memoryHistory.length, root.monitor.discoverySampler.interval)
            root.benchmark()
            cycle.start()
        }
    }
    function benchmark() {
        const catalog = Array.from({length:300}, (_, i) => ({name:"Editor Tool "+i,id:"test"+i}))
        const index = Search.indexApplications(catalog)
        const pins = ["test2","test1"]
        const queries = ["", "edit", "too", "tor", "test2", "unknown"]
        let times = [], answers = []
        for (let i=0; i<100; ++i) {
            const start = Date.now()
            for (const q of queries) {
                const rows = Search.search(index,q,pins,10)
                if (!i) answers.push(rows.map(r=>r.id))
            }
            times.push(Date.now()-start)
        }
        times.sort((a,b)=>a-b)
        console.log("SEARCH", times.reduce((a,b)=>a+b,0), times[94], JSON.stringify(answers))
        let series = [], start = Date.now()
        for (let i=0; i<10000; ++i)
            series = monitor.appendHistory(series,i%101,i*2000)
        console.log("HISTORY", Date.now()-start, series.length)
        if (series.length !== 90 || series[0].at !== 9910*2000) throw Error("history")
    }
}
