--- Built-in default user configuration.

--- @class DiskConfig
--- @field Enabled? boolean -- disk widget enabled?
--- @field Partitions string[] -- partitions to monitor in disk widget
--- @field ShowTemperature? boolean -- show temperature of disks, if available
--- @field ShowModel? boolean -- show model of the current disk
--- @field ShowType? boolean -- show type of the current disk
--- @field PartitionUsagePrecision? DataSizePrecisionConfig|integer -- number of decimals to display disk usage, overrides global DataSizePrecision
--- @field PartitionUsagePercentPrecisions? integer -- numer of decimals to display the procentual usage of a partition, default is 2
--- @field TemperaturePrecision? integer -- number of decimals to display the temperature of a partition, default is 2
--- @field UsageUpdateInterval? integer -- how often to update disk usage (in seconds)
--- @field TemperatureUpdateInterval? integer -- how often to update disk temperature (in seconds)
--- @field DeviceUpdateInterval? integer -- how often to update disk device information (in seconds)

--- @class ProcessesConfig
--- @field Enabled? boolean -- Proccesses widget enabled?
--- @field UseConkyNative? boolean -- use the native conky values for processes
--- @field UpdateInterval? integer -- how often to update processes (in seconds)
--- @field MaxProcesses? integer -- how many processes to show in maximum -- default is 10
--- @field SortBy? string -- how to sort the processes? ("pcpu" - CPU, "rss" - Memory, "pid" - process id, "comm" - process name), only available with UseConkyNative = false
--- @field Descending? boolean -- sort processes in descending or ascending order? Only available with UseConkyNative = false
--- @field TrimPaths? boolean -- trim paths of proccess names, only available with UseConkyNative = false
--- @field CPUPrecisions? integer -- number of decimals to display cpu usage of a process, overrides global DataSizePrecision, only available with UseConkyNative = false
--- @field MemoryPrecisions? DataSizePrecisionConfig|integer --  number of decimals to display memory usage of a process, overrides global DataSizePrecision, only available with UseConkyNative = false

--- @class ClockConfig
--- @field Enabled? boolean -- display clock widget?

--- @class SystemConfig
--- @field Enabled? boolean -- display system widget?

--- @class CPUConfig
--- @field Enabled? boolean -- display cpu widget?
--- @field CoreUsageDecimals integer|number -- number of decimals to display usage for each core
--- @field TotalUsageDecimals integer|number -- number of decimals to display the overall usage
--- @field UseConkyNative? boolean -- use conky's native cpu usage function instead of the custom one

--- @class RAMConfig
--- @field Enabled? boolean -- display RAM widget?

--- @class NetworkConfig
--- @field Enabled? boolean -- display Network widget?
--- @field Interface? string -- network interface to monitor (e.g. 'eth0' or 'wlan0')
--- @field DownloadMaxBytesPerSecond? integer -- maximum download speed in bytes per second
--- @field UploadMaxBytesPerSecond? integer -- maximum upload speed in bytes per second
--- @field SpeedPrecision? DataSizePrecisionConfig|integer -- number of decimals to display the current speed of up- and download, overrides global DataSizePrecision
--- @field TrafficPrecision? DataSizePrecisionConfig|integer -- number of decimals to display amount of up- and downloaded traffic, overrides global DataSizePrecision

--- @class GPUConfig
--- @field Enabled? boolean -- display RAM widget?
--- @field UtilizationPrecision? integer -- number of decimals to display GPU utilization, default is 1
--- @field MemoryUsagePrecision? DataSizePrecisionConfig|integer -- number of decimals to display memory usage, overrides global DataSizePrecision
--- @field PowerConsumptionPrecision? integer -- number of decimals to display power consumption, default is 1
--- @field PowerConsumptionPercentagePrecision? integer -- number of decimals to display power consumption percentage, default is 1
--- @field FanSpeedPrecision? integer -- number of decimals to display fan speed (in percent), default is 0
--- @field Driver string -- 'nvidia' or 'amd', other manufacturers are not supported
--- @field VideoCardName? string display as video card name, if nil or empty, an attempt will be made to determine the name
--- @field AMDGPUAddress? string -- optional PCI address of the AMD GPU to monitor - e.g. '0000:01:00.0'. If nil, the first supported AMD GPU is selected automatically

--- @class DataSizePrecisionConfig -- number of decimals to display for data size, default is 1, if one unit is not set, the decimals of the predecessor is used
--- @field B integer -- decimals for bytes
--- @field KiB integer -- decimals for kilobytes
--- @field MiB integer -- decimals for megabytes
--- @field GiB integer -- decimals for gigabytes
--- @field TiB integer -- decimals for terabytes
--- @field PiB integer -- decimals for petabytes

--- @class DefaultConfig
--- @field LogPrefix string -- prefix for all log messages
--- @field Language string -- language to use for translations ('en' or 'de', or file name without extension in customizable/languages/)
--- @field Theme string -- theme file name without extension in in customizable/themes/
--- @field Clock ClockConfig
--- @field System SystemConfig
--- @field CPU CPUConfig
--- @field RAM RAMConfig
--- @field Disk DiskConfig
--- @field Processes ProcessesConfig
--- @field Network NetworkConfig
--- @field GPU GPUConfig
--- @field TemperatureUnit string
--- @field TemperatureDecimals number
--- @field DataSizePrecision DataSizePrecisionConfig

return {
    LogPrefix = "[Anxiety] ",
    Language = "en",
    Theme = "theme_nebula",
    Clock = { Enabled = true },
    System = { Enabled = true },
    CPU = {
        Enabled = true,
        CoreUsageDecimals = 0,
        TotalUsageDecimals = 1,
        UseConkyNative = false,
    },
    RAM = { Enabled = true },
    Disk = {
        Enabled = true,
        Partitions = { "/" },
        ShowTemperature = true,
        ShowModel = true,
        ShowType = true,
        PartitionUsagePrecision = nil,
        PartitionUsagePercentPrecisions = 1,
        TemperaturePrecision = 3,
        UsageUpdateInterval = 5,
        TemperatureUpdateInterval = 3,
        DeviceUpdateInterval = 60,
    },
    Processes = {
        Enabled = true,
        UseConkyNative = false,
        UpdateInterval = 2,
        MaxProcesses = 10,
        SortBy = "CPU",
        Descending = true,
        TrimPaths = true,
        CPUPrecisions = 1,
        MemoryPrecisions = {
            B = 0,
            KiB = 0,
            MiB = 1,
            GiB = 1,
            TiB = 1,
            PiB = 1,
        },
    },
    Network = {
        Enabled = true,
        Interface = "eno1",
        DownloadMaxBytesPerSecond = 39321600,
        UploadMaxBytesPerSecond = 19660800,
        SpeedPrecision = nil,
        TrafficPrecision = nil,
    },
    GPU = {
        Enabled = true,
        Driver = "nvidia",
        UtilizationPrecision = 2,
        MemoryUsagePrecision = nil,
        PowerConsumptionPrecision = 3,
        PowerConsumptionPercentagePrecision = 2,
        FanSpeedPrecision = 2,
        VideoCardName = nil,
    },
    TemperatureUnit = "C",
    TemperatureDecimals = 2,
    DataSizePrecision = {
        B = 0,
        KiB = 0,
        MiB = 2,
        GiB = 2,
        TiB = 2,
        PiB = 2,
    },
}
