#!/bin/bash
# replay-meter v0 (Vértice / trustless-ai, CC0). Read-only resource record for a proof-check job, checker-agnostic.
# Usage, inside a Slurm job:  replay-meter.sh OUTDIR [INTERVAL_S] [COMM ...] &   ; set the phase with: echo NAME > OUTDIR/phase
# Writes OUTDIR/machine.txt once, then every INTERVAL_S (default 5):
#   cgroup-mem.tsv  the job-level memory cgroup (v1 or v2): peak, usage, anon/rss, file/cache, mapped_file, active/inactive file+anon
#   procs.tsv       per watched command name (default: antt antt-core tr leanchecker lean python3): process count, sum of
#                   RssAnon and RssFile, max VmHWM (kB), from /proc/PID/status
# and oom.txt (job-level oom_kill count) at start and on exit. Changes nothing it measures.
O=$1; I=${2:-5}; shift 2 2>/dev/null; C=${*:-antt antt-core tr leanchecker lean python3}
mkdir -p $O; [ -f $O/phase ] || echo start > $O/phase
D=$(find /sys/fs/cgroup/memory /sys/fs/cgroup -maxdepth 6 -type d -name "job_${SLURM_JOB_ID:-x}" 2>/dev/null | head -1)
if [ -f "$D/memory.max_usage_in_bytes" ]; then V=v1; elif [ -f "$D/memory.current" ]; then V=v2; else V=none; fi
{ echo "host $(hostname) arch $(uname -m) kernel $(uname -r) pagesize $(getconf PAGESIZE) cpus $(nproc)"
  echo "thp $(cat /sys/kernel/mm/transparent_hugepage/enabled 2>/dev/null)"; grep -E "MemTotal|Hugepagesize" /proc/meminfo
  echo "cgroup $V $D limit $(cat $D/memory.limit_in_bytes $D/memory.max 2>/dev/null | head -1)"
  echo "meter $(sha256sum < $0 | cut -c1-64) interval ${I}s watching: $C"; } > $O/machine.txt
oomk() { case $V in v1) awk '/oom_kill /{print $2}' $D/memory.oom_control;; v2) awk '/^oom_kill /{print $2}' $D/memory.events;; *) echo "?";; esac; }
echo "$(date -u +%FT%TZ) start oom_kill $(oomk)" >> $O/oom.txt
fin() { echo "$(date -u +%FT%TZ) end oom_kill $(oomk)" >> $O/oom.txt; }
trap 'fin; trap - EXIT; exit 0' TERM INT; trap fin EXIT
case $V in
  v1) echo "ts phase max_usage usage rss cache mapped_file active_file inactive_file active_anon inactive_anon" > $O/cgroup-mem.tsv;;
  v2) echo "ts phase peak current anon file file_mapped active_file inactive_file active_anon inactive_anon" > $O/cgroup-mem.tsv;;
esac
echo "ts phase comm nproc rss_anon_kb rss_file_kb max_vmhwm_kb" > $O/procs.tsv
while true; do t=$(date -u +%FT%TZ); p=$(cat $O/phase 2>/dev/null)
  case $V in
    v1) echo "$t $p $(cat $D/memory.max_usage_in_bytes) $(cat $D/memory.usage_in_bytes) $(awk '{v[$1]=$2}END{print v["total_rss"],v["total_cache"],v["total_mapped_file"],v["total_active_file"],v["total_inactive_file"],v["total_active_anon"],v["total_inactive_anon"]}' $D/memory.stat)" >> $O/cgroup-mem.tsv;;
    v2) echo "$t $p $(cat $D/memory.peak 2>/dev/null || echo -) $(cat $D/memory.current) $(awk '{v[$1]=$2}END{print v["anon"],v["file"],v["file_mapped"],v["active_file"],v["inactive_file"],v["active_anon"],v["inactive_anon"]}' $D/memory.stat)" >> $O/cgroup-mem.tsv;;
  esac
  for c in $C; do ps=$(pgrep -u $USER -x $c); [ -z "$ps" ] && continue
    for q in $ps; do awk '/^(VmHWM|RssAnon|RssFile):/{v[$1]=$2}END{print v["RssAnon:"]+0, v["RssFile:"]+0, v["VmHWM:"]+0}' /proc/$q/status 2>/dev/null; done |
      awk -v t=$t -v p="$p" -v c=$c '{n++; a+=$1; f+=$2; if($3>h)h=$3}END{if(n)print t,p,c,n,a,f,h}' >> $O/procs.tsv; done
  sleep $I; done
