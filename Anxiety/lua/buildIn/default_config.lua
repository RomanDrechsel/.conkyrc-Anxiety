--- Built-in default user configuration.

--- @class ClockConfig
--- @field Enabled? boolean display clock widget?
--- @field TimeFormatOverride? string format string for the time, overrides the Locale.ClockWidget_TimeFormat
--- @field DateFormatOverride? string format string for the date, overrides the Locale.ClickWidget_DateFormat

--- @class SystemConfig
--- @field Enabled? boolean display system widget?

--- @class CPUConfig
--- @field Enabled? boolean display cpu widget?
--- @field CoreUsageDecimals? integer number of decimals to display usage for each core
--- @field TotalUsageDecimals? integer number of decimals to display the overall usage
--- @field TemperatureDecimals? integer number of decimals to display the overall temperature
--- @field UseConkyNative? boolean use conky's native cpu usage function instead of the custom one
--- @field DiscoverTemperatureSensorsInterval integer how often to scan for temperature sensors in seconds, default is 60
--- @field LineGraphMaxSamples? integer how many samples to store for the line graph, overrides Theme.LineGraph.MaxSamples and Config.LineGraph.MaxSamples

--- @class RAMConfig
--- @field Enabled? boolean display RAM widget?
--- @field MemoryUsagePrecisions? DataSizePrecisionConfig|integer number of decimals to display memory usage
--- @field MemoryPercentagePrecision? integer number of decimals to display the memory usage percentage, default is 1
--- @field LineGraphMaxSamples? integer how many samples to store for the line graph, overrides Theme.LineGraph.MaxSamples and Config.LineGraph.MaxSamples

--- @class GPUConfig
--- @field Enabled? boolean display GPU widget?
--- @field UtilizationPrecision? integer number of decimals to display GPU utilization, default is 2
--- @field MemoryUsagePrecision? DataSizePrecisionConfig|integer number of decimals to display memory usage, overrides global DataSizePrecision
--- @field MemoryTemperaturePrecision? integer number of decimals to display temperature, default is 2
--- @field PowerConsumptionPrecision? integer number of decimals to display power consumption, default is 2
--- @field PowerConsumptionPercentagePrecision? integer number of decimals to display power consumption percentage, default is 1
--- @field FanSpeedPrecision? integer number of decimals to display fan speed (in percent), default is 2
--- @field Driver? string 'nvidia' or 'amd', other manufacturers are not supported
--- @field VideoCardNameOverride? string display as video card name, if nil or empty, an attempt will be made to determine the name
--- @field AMDGPUAddress? string optional PCI address of the AMD GPU to monitor - e.g. '0000:01:00.0'. If nil, the first supported AMD GPU is selected automatically
--- @field LineGraphMaxSamples? integer how many samples to store for the line graph, overrides Theme.LineGraph.MaxSamples and Config.LineGraph.MaxSamples

--- @class DiskConfig
--- @field Enabled? boolean disk widget enabled?
--- @field Partitions? string[] partitions to monitor in disk widget
--- @field ShowTemperature? boolean show temperature of disks, if available
--- @field ShowModel? boolean show model of the current disk
--- @field ShowType? boolean show type of the current disk
--- @field PartitionUsagePrecision? DataSizePrecisionConfig|integer number of decimals to display disk usage, overrides global DataSizePrecision
--- @field PartitionUsagePercentPrecisions? integer number of decimals to display partition usage percentage, default is 1
--- @field TemperaturePrecision? integer number of decimals to display the temperature of a partition, default is 3
--- @field UsageUpdateInterval? integer how often to update disk usage (in seconds)
--- @field TemperatureUpdateInterval? integer how often to update disk temperature (in seconds)
--- @field DeviceUpdateInterval? integer how often to update disk device information (in seconds)
--- @field FallbackMaxHDD? number estimated upper operating threshold in Celsius when hardware limits are unavailable
--- @field FallbackCriticalHDD? number estimated critical threshold in Celsius when hardware limits are unavailable
--- @field FallbackMaxSSD? number estimated upper operating threshold in Celsius when hardware limits are unavailable
--- @field FallbackCriticalSSD? number estimated critical threshold in Celsius when hardware limits are unavailable
--- @field FallbackMaxNVMe? number estimated upper operating threshold in Celsius when hardware limits are unavailable
--- @field FallbackCriticalNVMe? number estimated critical threshold in Celsius when hardware limits are unavailable
--- @field TemperatureWarningMargin? number early warning margin below the upper threshold in Celsius

--- @class NetworkConfig
--- @field Enabled? boolean display Network widget?
--- @field Interface? string network interface to monitor (e.g. 'eth0' or 'wlan0')
--- @field DownloadMaxBytesPerSecond? integer maximum download speed in bytes per second
--- @field UploadMaxBytesPerSecond? integer maximum upload speed in bytes per second
--- @field SpeedPrecision? DataSizePrecisionConfig|integer number of decimals to display the current speed of up- and download, overrides global DataSizePrecision
--- @field TrafficPrecision? DataSizePrecisionConfig|integer number of decimals to display amount of up- and downloaded traffic, overrides global DataSizePrecision
--- @field PingPrecision? integer number of decimals to display ping, default is 1
--- @field LineGraphMaxSamples? integer how many samples to store for the line graph, overrides Theme.LineGraph.MaxSamples and Config.LineGraph.MaxSamples

--- @class ProcessesConfig
--- @field Enabled? boolean Proccesses widget enabled?
--- @field UseConkyNative? boolean use the native conky values for processes, default is false
--- @field NormalizeCPUUsage? boolean normalize process CPU usage to total CPU capacity, true = CPU-Usage realtive to all cpu cores, false = CPU-Usage relative to the single cpu core, only available with UseConkyNative = false, default is false
--- @field UpdateInterval? integer shared CPU and process sampling interval in seconds when custom process monitoring is enabled, default is 2
--- @field MaxProcesses? integer how many processes to show in maximum default is 10
--- @field SortBy? string how to sort the processes? ("CPU" or "pcpu" - CPU, "rss" - Memory, "pid" - process id, "comm" - process name), only available with UseConkyNative = false
--- @field Descending? boolean sort processes in descending or ascending order? Only available with UseConkyNative = false
--- @field TrimPaths? boolean trim paths of proccess names, only available with UseConkyNative = false
--- @field CPUPrecisions? integer number of decimals to display cpu usage of a process, overrides global DataSizePrecision, only available with UseConkyNative = false
--- @field MemoryPrecisions? DataSizePrecisionConfig|integer  number of decimals to display memory usage of a process, overrides global DataSizePrecision, only available with UseConkyNative = false

--- @class DataSizePrecisionConfig number of decimals to display for data size, default is 1, if one unit is not set, the decimals of the predecessor is used
--- @field B? integer decimals for bytes
--- @field KiB? integer decimals for kilobytes
--- @field MiB? integer decimals for megabytes
--- @field GiB? integer decimals for gigabytes
--- @field TiB? integer decimals for terabytes
--- @field PiB? integer decimals for petabytes

--- @class LineGraphConfig line graph configuration
--- @field MaxSamples? integer maximum number of samples to store in the graph, default is 120

--- @alias WidgetName "Clock"|"System"|"CPU"|"RAM"|"GPU"|"Disk"|"Network"|"Processes"|nil

--- @class DefaultConfig
--- @field LogPrefix? string prefix for all log messages
--- @field Language string language to use for translations ('en' or 'de', or file name without extension in customizable/languages/)
--- @field Theme string theme file name without extension in in customizable/themes/
--- @field Widgets? WidgetName[] names and order of widgets to display
--- @field LineGraph LineGraphConfig line graph configuration
--- @field Clock ClockConfig clock widget configuration
--- @field System SystemConfig system widget configuration
--- @field CPU CPUConfig cpu widget configuration
--- @field RAM RAMConfig ram widget configuration
--- @field GPU GPUConfig gpu widget configuration
--- @field Disk DiskConfig disk widget configuration
--- @field Network NetworkConfig network widget configuration
--- @field Processes ProcessesConfig processes widget configuration
--- @field TemperatureUnit? SupportedTemperatureUnit unit for temperature, 'C' for Celsius, 'F' for Fahrenheit, 'K' for Kelvin
--- @field DecimalSeparator? string overrides Locale.DecimalSeparator if set
--- @field ThousandsSeparator? string overrides Locale.ThousandsSeparator if set
--- @field DataSizePrecision DataSizePrecisionConfig number of decimals for data size
return {
    LogPrefix = "[Anxiety] ",
    Language = "en",
    Theme = "theme_nebula",
    Widgets = {
        "Clock",
        -- "System",
        "CPU",
        -- "RAM",
        -- "GPU",
        -- "Disk",
        -- "Network",
        -- "Processes",
    },
    LineGraph = {
        MaxSamples = 120,
    },
    Clock = {
        Enabled = true,
        TimeFormatOverride = nil,
        DateFormatOverride = nil,
    },
    System = {
        Enabled = true,
    },
    CPU = {
        Enabled = true,
        CoreUsageDecimals = 0,
        TotalUsageDecimals = 1,
        TemperatureDecimals = 1,
        DiscoverTemperatureSensorsInterval = 60,
        UseConkyNative = false,
        LineGraphMaxSamples = nil,
    },
    RAM = {
        Enabled = true,
        MemoryUsagePrecisions = nil,
        MemoryPercentagePrecision = 1,
        LineGraphMaxSamples = nil,
    },
    GPU = {
        Enabled = true,
        Driver = "nvidia",
        UtilizationPrecision = 2,
        MemoryUsagePrecision = nil,
        MemoryTemperaturePrecision = 2,
        PowerConsumptionPrecision = 2,
        PowerConsumptionPercentagePrecision = 2,
        FanSpeedPrecision = 2,
        VideoCardNameOverride = nil,
        LineGraphMaxSamples = nil,
    },
    Disk = {
        Enabled = true,
        Partitions = { "/" },
        ShowTemperature = true,
        ShowModel = true,
        ShowType = true,
        PartitionUsagePrecision = nil,
        PartitionUsagePercentPrecisions = 1,
        TemperaturePrecision = 1,
        UsageUpdateInterval = 5,
        TemperatureUpdateInterval = 2,
        DeviceUpdateInterval = 60,
        FallbackMaxHDD = 55,
        FallbackCriticalHDD = 60,
        FallbackMaxSSD = 70,
        FallbackCriticalSSD = 80,
        FallbackMaxNVMe = 75,
        FallbackCriticalNVMe = 85,
        TemperatureWarningMargin = 10,
    },
    Network = {
        Enabled = true,
        Interface = "eno1",
        DownloadMaxBytesPerSecond = 39321600,
        UploadMaxBytesPerSecond = 19660800,
        SpeedPrecision = nil,
        TrafficPrecision = nil,
        PingPrecision = 1,
        LineGraphMaxSamples = nil,
    },
    Processes = {
        Enabled = true,
        UseConkyNative = false,
        NormalizeCPUUsage = false,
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
    TemperatureUnit = "C",
    DecimalSeparator = nil,
    ThousandsSeparator = nil,
    DataSizePrecision = {
        B = 0,
        KiB = 0,
        MiB = 2,
        GiB = 2,
        TiB = 2,
        PiB = 2,
    },
}
