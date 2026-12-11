# thermal-test

Status: proof of concept.

A small shell sampler that shows how CPU temperature, clock speed and package
power change under load on a Linux laptop with an Intel CPU. You can use it to
compare tuning settings such as turbo off or a power cap, all running the same
workload.

## How it works

Once per second, `sample.sh` reads:

- package energy from Intel RAPL (`/sys/class/powercap/intel-rapl:0/energy_uj`), turned into watts
- package temperature from the `coretemp` hwmon sensor
- the average `scaling_cur_freq` across all CPUs, in MHz
- the package thermal-throttle counter, as a delta from the start

Each output line has the format `t temp_C avg_MHz pkg_W throttle_cnt`.

## Run

```sh
# in one terminal: start a load (e.g. stress-ng --cpu 0, or a build)
./sample.sh 60 > run.log          # reading RAPL energy may need root
```

If the sysfs paths differ on your machine, override them:

```sh
RAPL_ENERGY=/sys/class/powercap/intel-rapl:0/energy_uj \
TEMP_INPUT=/sys/class/hwmon/hwmon4/temp1_input \
THROTTLE_COUNT=/sys/devices/system/cpu/cpu0/thermal_throttle/package_throttle_count \
./sample.sh 60
```

## Sample data

`samples/` holds example runs. Each one starts idle and the load begins about 5 s in.
The figures are measured from t > 5 (use the awk one-liner below):

| file | setting | length | max temp | avg MHz | avg W | throttle events |
|------|---------|--------|----------|---------|-------|-----------------|
| `baseline.log` | default | 100 s | 98 °C | 2735 | 18.8 | 1504 |
| `no-turbo.log` | turbo disabled | 130 s | 98 °C | 2543 | 19.6 | 2359 |
| `power-cap.log` | package power limit | 190 s | 98 °C | 2354 | 17.0 | 1846 |
| `tuned.log` | final tuned profile | 70 s | 92 °C | 2353 | 17.0 | 0 |

Quick summary of a run:

```sh
awk '$1>5 {t+=$2; f+=$3; w+=$4; n++} END {printf "avg %.0f C  %.0f MHz  %.1f W\n", t/n, f/n, w/n}' samples/baseline.log
```
