--- Built-in default user configuration.

return {
    LogPrefix = "[Anxiety] ",
    Language = "en",
    Theme = "theme_nebula",
    Clock = { Enabled = true },
    System = { Enabled = true },
    CPU = { Enabled = true },
    RAM = { Enabled = true },
    Disk = { Enabled = true },
    Processes = { Enabled = true },
    Partitions = { "/" },
    Network = {
        Enabled = true,
        Interface = "eno1",
        DownloadMaxBytesPerSecond = 39321600,
        UploadMaxBytesPerSecond = 19660800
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
