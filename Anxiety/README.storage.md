# Storage widget

The existing `Disk` widget handles mounted filesystems independently of the
underlying storage type. `helpers/storage.lua` uses Linux block-device topology
from `lsblk` and matches NVMe/drivetemp hwmon sensors by canonical sysfs paths.
There is no dependency on the CPU widget or its lm-sensors service.

## Configuration

Add the desired overrides to `customizable/config.lua` (merge them with your
existing returned table):

```lua
Disk = {
    Enabled = true,
    ShowTemperature = true,
    ShowModel = true,
    ShowType = true,
    UsageUpdateInterval = 5,
    TemperatureUpdateInterval = 30,
    DeviceUpdateInterval = 60,
    FallbackMaxHDD = 55,
    FallbackMaxSSD = 70,
},
Partitions = { "/", "/home", "/mnt/data" },
```

`Partitions` contains actual mounted filesystem paths, not `/dev` names. Use
`ShowModel = false` and `ShowType = false` for a more compact layout. Set
`ShowTemperature = false` to disable temperature reads. If all three detail flags
are false, the widget only queries capacity and does not discover devices.
`Disk.Enabled = false` prevents the widget and its storage helper from loading.

Intervals are positive integers in seconds. A new sensor or changed partition
selection can cause an immediate refresh. Several mount points using the same
sensor share one sample per refresh. Failed reads clear the corresponding cached
measurement. `df -kP` is invoked only for configured paths, without `--sync`.

All new config fields are optional. Missing user overrides inherit the defaults;
use `UNSET` to explicitly remove an optional inherited value. Removed display
flags disable their details, missing intervals use 5/30/60 seconds, and removed
fallback limits leave readings uncolored when no device limit is available.

## Temperature colors

The Nebula theme includes `Temperature.Disk`. The existing `Temperature` class
normalizes Celsius readings relative to an upper reference. If `temp1_max` and
`temp1_crit` exist, the lower positive value is used. If only one exists, it is
used. For drives without reported limits, the HDD/SSD reference can be configured
per type using `FallbackMaxHDD` and `FallbackMaxSSD`. These are visualization
references, not manufacturer specifications or safe operating limits.

To display temperatures with the normal text color, remove the profile in a
custom theme:

```lua
Theme = {
    Temperature = {
        Disk = UNSET,
    },
}
```

The existing `TemperatureUnit` and `TemperatureDecimals` settings control the
formatted output. The color calculation always uses Celsius.

## Linux support

* NVMe: the kernel's `nvme` hwmon device exposes its composite temperature if
  supported. Multiple namespaces on one controller can share the same reading.
* SATA HDDs/SSDs: Linux `drivetemp` can expose the drive temperature and optional
  limits. Load it if necessary: `sudo modprobe drivetemp`.
* SAS and USB: capacity is displayed; temperature requires a supported hwmon
  sensor. USB non-rotating media are labeled USB Storage because flash drives
  and external SSDs cannot reliably be distinguished from `ROTA` alone.
* RAID/LVM: repeated device-tree branches are combined rather than replaced.
  Complex multi-device Btrfs, multipath, virtual devices and unusual storage
  topologies may not expose every physical ancestor through `lsblk`. Unresolved
  devices keep capacity information and do not receive guessed temperatures.
* Network filesystems and other non-block filesystems: capacity only, when
  available via `df`.

The widget does not invoke `sudo`, `smartctl`, or `nvme-cli`. Reading `drivetemp`
may wake a sleeping HDD; disable temperatures for a system where standby is
important. A configured unavailable network mount can also block `df`, depending
on the kernel/filesystem. The code does not perform device-specific wakeups or
change hardware temperature limits.

## Tests

From `Anxiety/python`:

```bash
lua test_storage.lua
lua test_customization_loading.lua
```

The storage test uses simulated device trees, hwmon paths and sensor values,
checks the actual config/theme validation and exercises the widget with mocked
Cairo drawing functions. It does not need real disks, root, or Conky. To regenerate
the schema with your actual LunaJson submodule, run from `Anxiety`:

```bash
python3 python/generate_customization_schema.py
python3 python/generate_customization_schema.py --check
```
