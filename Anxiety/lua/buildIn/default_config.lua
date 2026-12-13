--- Built-in default user configuration.

--- @class DiskConfig
--- @field Enabled? boolean
--- @field ShowTemperature? boolean
--- @field ShowModel? boolean
--- @field ShowType? boolean
--- @field UsageUpdateInterval? number
--- @field TemperatureUpdateInterval? number
--- @field DeviceUpdateInterval? number
--- @field FallbackMaxHDD? number
--- @field FallbackMaxSSD? number

--- @class DefaultConfig
--- @field LogPrefix string
--- @field Language string
--- @field Theme string
--- @field Clock { Enabled: boolean? }
--- @field System { Enabled: boolean? }
--- @field CPU { Enabled: boolean? }
--- @field RAM { Enabled: boolean? }
--- @field Disk DiskConfig
--- @field Processes { Enabled: boolean?, UpdateInterval: number, MaxProcesses: number, SortBy: string, Descending: boolean, Decimals: integer }
--- @field Partitions string[]
--- @field Network { Enabled: boolean?, Interface: string, DownloadMaxBytesPerSecond: number, UploadMaxBytesPerSecond: number }
--- @field AMDGPUAddress string|nil
--- @field TemperatureUnit string
--- @field TemperatureDecimals number
--- @field GPU { Enabled: boolean?, Driver: string, VideoCardName: string|nil}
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
        ShowTemperature = true,
        ShowModel = true,
        ShowType = true,
        UsageUpdateInterval = 5,
        TemperatureUpdateInterval = 3,
        DeviceUpdateInterval = 60,
    },
    Processes = {
        Enabled = true,
        UseConkyNative = false,  -- //TODO: add this and use conky_parse()
        UpdateInterval = 2,
        MaxProcesses = 10,
        SortBy = "CPU",
        Descending = true,
        Decimals = 1,
    },
    Partitions = { "/" },
    Network = {
        Enabled = true,
        Interface = "eno1",
        DownloadMaxBytesPerSecond = 39321600,
        UploadMaxBytesPerSecond = 19660800,
    },

    AMDGPUAddress = nil,
    TemperatureUnit = "C",
    TemperatureDecimals = 2,
    GPU = {
        Enabled = true,
        Driver = "nvidia",
        VideoCardName = nil,
    },
}
