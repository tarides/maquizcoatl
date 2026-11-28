#!/bin/sh
# Experiment #10: provenance of a bench-host run (no host name, no
# address, no absolute path). Usage: EXP=<exp> E10_CPUS=... E10_TIMED=... provenance.sh
set -eu
: "${EXP:?}" "${E10_CPUS:?}" "${E10_TIMED:?}"
echo "date_utc: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ //')"
echo "cpus_online: $(nproc --all)"
echo "kernel: $(uname -r)"
echo "os: $(. /etc/os-release && echo "$PRETTY_NAME")"
echo "gcc: $(gcc --version | head -1)"
echo "cmake: $(cmake --version | head -1)"
echo "python: $(python3 --version)"
echo "repo_commit: $(git -C "$EXP/repo" rev-parse HEAD)"
echo "main_commit: $(git -C "$EXP/repo" rev-parse origin/main)"
echo "upstream_commit: $(git -C "$EXP/repo/upstream" rev-parse HEAD)"
echo "job_cpus: $E10_CPUS"
echo "timed_cpu: $E10_TIMED"
echo "timed_cpu_governor: $(cat /sys/devices/system/cpu/cpu$E10_TIMED/cpufreq/scaling_governor 2>/dev/null || echo '?')"
echo "loadavg: $(cut -d' ' -f1-3 /proc/loadavg)"
echo "disk_free_gb: $(df --output=avail -BG "$EXP" | tail -1 | tr -dc 0-9)"
echo "binaries:"
(cd "$EXP/bin" && sha256sum cref-* dumpc | sed 's/^/  /')
