"""Sample a single Quickshell PID, three consecutive 60 second windows."""
import json
import os
from pathlib import Path
import statistics
import sys
import time


def read(proc):
    status = {}
    for file in ('status', 'smaps_rollup'):
        for line in (proc / file).read_text().splitlines():
            k, _, v = line.partition(':')
            if k in ('Rss', 'Pss', 'Private_Dirty', 'Threads',
                     'voluntary_ctxt_switches', 'nonvoluntary_ctxt_switches'):
                status[k] = int(v.split()[0])
    status['fds'] = len(list((proc / 'fd').iterdir()))
    ticks = (proc / 'stat').read_text().rsplit(')', 1)[1].split()
    return time.monotonic(), sum(map(int, ticks[11:13])), status


def window(proc):
    t, cpu, first = read(proc)
    rates, samples = [], []
    for _ in range(60):
        time.sleep(1)
        now, ticks, row = read(proc)
        rates.append(100 * (ticks - cpu) / os.sysconf('SC_CLK_TCK') / (now - t))
        samples.append(row)
        t, cpu = now, ticks
    result = {k: (row[k] - first[k] if k.endswith('switches') else
                  statistics.median(s[k] for s in samples)) for k in row}
    result.update(cpu_mean=round(statistics.mean(rates), 3),
                  cpu_p95=round(sorted(rates)[56], 3))
    return result


if __name__ == '__main__':
    proc = Path('/proc') / str(int(sys.argv[1]))
    for _ in range(3):
        print(json.dumps(window(proc)), flush=True)
