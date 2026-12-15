--- Built-in default user configuration.

--- @class DiskConfig
--- @field Enabled? boolean -- disk widget enabled?
--- @field Partitions string[] -- partitions to monitor in disk widget
--- @field ShowTemperature? boolean -- show temperature of disks, if available
--- @field ShowModel? boolean -- show model of the current disk
--- @field ShowType? boolean -- show type of the current disk
--- @field UsageUpdateInterval? integer -- how often to update disk usage (in seconds)
--- @field TemperatureUpdateInterval? integer -- how often to update disk temperature (in seconds)
--- @field DeviceUpdateInterval? integer -- how often to update disk device information (in seconds)

--- @class ProcessesConfig
--- @field Enabled? boolean -- Proccesses widget enabled?
--- @field UseConkyNative? boolean -- use the native conky values for processes
--- @field UpdateInterval? integer -- how often to update processes (in seconds)
--- @field MaxProcesses? integer -- how many processes to show in maximum -- default is 10
--- @field SortBy? string -- how to sort the processes? ("pcpu" - CPU, "rss" - Memory, "pid" - process id, "comm" - process name), only available with UseConkyNative = false
--- @field Descending? boolean -- oort processes in descending or ascending order? Only available with UseConkyNative = false
--- @field Decimals? integer -- number of decimals on CPU and Memory values, only available with UseConkyNative = false
--- @field TrimPaths? boolean -- trim paths of proccess names, only available with UseConkyNative = false

--- @class ClockConfig
--- @field Enabled? boolean -- display clock widget?

--- @class SystemConfig
--- @field Enabled? boolean -- display system widget?

--- @class CPUConfig
--- @field Enabled? boolean -- display cpu widget?

--- @class RAMConfig
--- @field Enabled? boolean -- display RAM widget?

--- @class NetworkConfig
--- @field Enabled? boolean -- display Network widget?
--- @field Interface? string -- network interface to monitor (e.g. 'eth0' or 'wlan0')
--- @field DownloadMaxBytesPerSecond? integer -- maximum download speed in bytes per second
--- @field UploadMaxBytesPerSecond? integer -- maximum upload speed in bytes per second

--- @class GPUConfig
--- @field Enabled? boolean -- display RAM widget?
--- @field Driver string -- 'nvidia' or 'amd', other manufacturers are not supported
--- @field VideoCardName? string display as video card name, if nil or empty, an attempt will be made to determine the name
--- @field AMDGPUAddress? string -- optional PCI address of the AMD GPU to monitor - e.g. '0000:01:00.0'. If nil, the first supported AMD GPU is selected automatically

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
--- @field TemperatureUnit string
--- @field TemperatureDecimals number
--- @field GPU GPUConfig
return {
    LogPrefix = "[Anxiety] ",
    Language = "en",
    Theme = "theme_nebula",
    Clock = { Enabled = true },
    System = { Enabled = true },
    CPU = { Enabled = true },
    RAM = { Enabled = true },
    Disk = {
        Enabled = true,
        Partitions = { "/" },
        ShowTemperature = true,
        ShowModel = true,
        ShowType = true,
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
        Decimals = 1,
        TrimPaths = true,
    },
    Network = {
        Enabled = true,
        Interface = "eno1",
        DownloadMaxBytesPerSecond = 39321600,
        UploadMaxBytesPerSecond = 19660800,
    },

    TemperatureUnit = "C",
    TemperatureDecimals = 2,
    GPU = {
        Enabled = true,
        Driver = "nvidia",
        VideoCardName = nil,
    },
}
