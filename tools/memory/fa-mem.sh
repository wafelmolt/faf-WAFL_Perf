#!/bin/bash
# Once a minute: resident memory (RSS) and 32-bit address space used by the game.
# Linux only (reads /proc/<pid>/maps). Appends to ~/fa-mem.log. Author: Wafèlmolt.
# Optional: write a "=== title ===" line into the log before a game to split series.
while true; do
  p=$(for q in $(pgrep -f ForgedAlliance.exe); do echo "$(ps -o rss= -p "$q") $q"; done | sort -n | tail -1 | awk '{print $2}')
  if [ -n "$p" ]; then
    used=$(awk '{split($1,a,"-"); s=strtonum("0x" a[1]); e=strtonum("0x" a[2]); if (e <= 4294967296 && $2 != "---p") t += e - s} END {printf "%d", t/1048576}' /proc/"$p"/maps)
    echo "$(date +%T) rss=$(( $(ps -o rss= -p "$p") / 1024 ))Mo adresses32=${used}Mo" >> ~/fa-mem.log
  fi
  sleep 60
done
