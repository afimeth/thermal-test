#!/bin/bash
# usage: sample.sh <seconds>
# Prints one line per second: t temp_C avg_MHz pkg_W throttle_cnt
# Paths can be overridden with RAPL_ENERGY, TEMP_INPUT and THROTTLE_COUNT.
set -u
if [ $# -ne 1 ] || ! [[ $1 =~ ^[0-9]+$ ]]; then
  echo "usage: $0 <seconds>" >&2
  exit 2
fi
R=${RAPL_ENERGY:-/sys/class/powercap/intel-rapl:0/energy_uj}
if [ -z "${TEMP_INPUT:-}" ]; then
  hw=$(grep -l coretemp /sys/class/hwmon/hwmon*/name 2>/dev/null | head -1)
  [ -n "$hw" ] || { echo "no coretemp hwmon found; set TEMP_INPUT" >&2; exit 1; }
  TEMP_INPUT=$(dirname "$hw")/temp1_input
fi
T=$TEMP_INPUT
TH=${THROTTLE_COUNT:-/sys/devices/system/cpu/cpu0/thermal_throttle/package_throttle_count}
e0=$(cat "$R"); th0=$(cat "$TH")
for i in $(seq 1 "$1"); do
  sleep 1
  e1=$(cat "$R"); d=$((e1-e0)); [ $d -lt 0 ] && d=0; e0=$e1
  f=$(awk '{s+=$1} END{printf "%d", s/NR/1000}' /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq)
  echo "$i $(( $(cat "$T")/1000 )) $f $(awk -v d=$d 'BEGIN{printf "%.1f", d/1e6}') $(( $(cat "$TH")-th0 ))"
done
