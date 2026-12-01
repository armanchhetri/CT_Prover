#!/bin/bash
cd $(dirname $0)
echo "launch $(date -Iseconds)" > launch.log
# P5_1, with a memory watchdog for the stock arm (it reached 366 GB before)
( ./run_p51.sh sie ) &
( setsid ./run_p51.sh stock & pid=$!
  while kill -0 $pid 2>/dev/null; do
    kb=$(ps -o rss= -g $pid 2>/dev/null | awk '{s+=$1} END {print s+0}')
    if [ "$kb" -gt 209715200 ]; then echo "P5_1 stock killed by watchdog at $kb KB $(date -Iseconds)" >> launch.log; pkill -9 -g $pid; fi
    sleep 20
  done ) &
xargs -P 48 -L 1 ./run_one.sh < jobs.txt
wait
echo "done $(date -Iseconds)" >> launch.log
