import QtQuick
import Quickshell
import "services" as Services
import "utils/SystemMetrics.js" as Metrics
import "utils/AppSearch.js" as Search

ShellRoot {
    function check(condition, label) { if (!condition) throw Error(label) }
    Timer {
        running: true
        interval: 500
        onTriggered: {
            const m = Services.SystemMonitor
            m.emptyScans = 0
            for (const interval of [60000,120000,300000,300000]) {
                m.acceptSensors([])
                check(m.discoverySampler.interval === interval, "backoff")
            }
            m.acceptSensors(Metrics.sensors("cpu\t/sys/class/hwmon/hwmon0/temp1_input\tCPU"))
            check(m.discoverySampler.interval === 60000 && m.sensorRecords.length === 1, "sensor return")
            m.acceptSensors([])
            check(m.sensorRecords.length === 0, "sensor removal")
            const now = Date.now()
            const series = m.appendHistory([{at:0,value:1},{at:now,value:2}], NaN, now)
            check(series.length === 1 && series[0].value === null, "expired and invalid")
            const saved = {cpuJson: JSON.stringify(series), memoryJson: JSON.stringify(series)}
            m.attachHistory(saved)
            check(m.cpuHistory[0].at === now && m.memoryHistory[0].value === null, "restore")
            check(!Metrics.cpuCounters("") && !Metrics.memory("MemTotal: 2 kB"), "missing data")
            check(Metrics.cpuPercent({total:20,idle:5},{total:1,idle:1}) === null, "reset")
            check(Metrics.cpuCounters("cpu 1 2 3 4\ncpu0 4 5").total === 10, "cpu")
            check(Metrics.memory("MemAvailable: 1 kB\nMemTotal: 4 kB").percent === 75, "ram")
            const apps = Search.indexApplications([{id:"a",name:"Alpha"},{id:"b",name:"Other Alpha"}])
            check(Search.search(apps,"",["b"],2)[0].id === "b", "pins")
            check(Search.search(apps,"alpha",["b"],2)[0].id === "a", "ranking")
            console.log("PASS metrics, history, pins")
            Qt.quit()
        }
    }
}
