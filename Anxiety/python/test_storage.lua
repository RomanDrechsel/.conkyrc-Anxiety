--- Storage regression tests. Run in Anxiety/python with Lua 5.3+; no hardware needed.
package.path = "../lua/?.lua;../lua/?/init.lua;" .. package.path

local definitions = require("loader.widget_definitions")
local WidgetLoader = require("loader.widget_loader")
local allOff = {}
for _, definition in ipairs(definitions) do allOff[definition.Name] = { Enabled = false } end
WidgetLoader:new():Load(definitions, allOff)
assert(package.loaded["helpers.storage"] == nil and package.loaded["widgets.harddisk"] == nil)

local Storage = require("helpers.storage")
local function disk(name, transport, rotates, model, children)
    return { kname = name, type = "disk", tran = transport, rota = rotates, model = model, children = children }
end
local function part(mounts, children)
    return { type = "part", mountpoints = mounts, children = children }
end
local function raid()
    return { type = "raid1", kname = "md0", mountpoints = { "/raid" } }
end
local tree = {
    disk("nvme0n1", "nvme", false, " First NVMe ", { part({ "/", [3] = "/home" }) }),
    disk("nvme1n1", "nvme", 0, "Second NVMe", { part({ "/fast" }) }),
    disk("sda", "sata", 1, "HDD", { part({ "/data with space" }), part({}, { raid() }) }),
    disk("sdb", "sata", false, "SSD", { part({}, { raid() }) }),
    disk("sdc", "usb", false, "Flash", { part({ "/usb" }) }),
    disk("sdd", "sata", true, "Unselected", { part({ "/other" }) }),
}
local function hw(base, index)
    return base .. "/hwmon/hwmon" .. index
end
local a, b = "/sys/devices/pci/nvme/nvme0", "/sys/devices/pci/nvme/nvme1"
local c, d, e = "/sys/devices/ata1/0:0:0:0", "/sys/devices/ata1/0:0:0:1", "/sys/devices/ata2/1:0:0:0"
local sensorA, sensorB, sensorC, sensorD, sensorE = hw(a, 2), hw(b, 5), hw(c, 9), hw(d, 1), hw(e, 8)
local paths = table.concat({
    "block\tnvme0n1\t" .. a .. "/nvme0n1",
    "block\tnvme1n1\t" .. b .. "/nvme1n1",
    "block\tsda\t" .. c .. "/block/sda",
    "block\tsdb\t" .. d .. "/block/sdb",
    "block\tsdd\t" .. e .. "/block/sdd",
    -- Reverse the order to catch accidental first-match selection.
    "sensor\t" .. sensorB .. "\t" .. b .. "\tnvme",
    "sensor\t" .. sensorA .. "\t" .. a .. "\tnvme",
    "sensor\t" .. sensorD .. "\t" .. d .. "\tdrivetemp",
    "sensor\t" .. sensorC .. "\t" .. c .. "\tdrivetemp",
    "sensor\t" .. sensorE .. "\t" .. e .. "\tdrivetemp",
}, "\n")
local mounts, devices = Storage.index(tree)
assert(mounts["/"][1] == mounts["/home"][1])
assert(#mounts["/raid"] == 2 and mounts["/raid"][1].Name == "sda" and mounts["/raid"][2].Name == "sdb")
assert(devices.nvme0n1.Model == "First NVMe")
assert(devices.nvme0n1.Kind == "NVMe SSD" and devices.sda.Kind == "SATA HDD" and devices.sdb.Kind == "SATA SSD" and devices.sdc.Kind == "USB Storage")
Storage.associate(devices, paths)
assert(devices.nvme0n1.Sensor == sensorA and devices.nvme1n1.Sensor == sensorB)
assert(devices.sda.Sensor == sensorC and devices.sdb.Sensor == sensorD and devices.sdc.Sensor == nil)
Storage.associate(devices, paths .. "\nsensor\t" .. hw(a, 99) .. "\t" .. a .. "\tnvme")
assert(devices.nvme0n1.Sensor == nil, "Ambiguous sensors must not be assigned")

local now, commands, readings = 100, 0, 0
local values = {
    [sensorA .. "/temp1_input"] = "42850", [sensorA .. "/temp1_max"] = "80000", [sensorA .. "/temp1_crit"] = "90000",
    [sensorB .. "/temp1_input"] = "51000", [sensorB .. "/temp1_crit"] = "85000",
    [sensorC .. "/temp1_input"] = "47000", [sensorC .. "/temp1_max"] = "0",
    [sensorD .. "/temp1_input"] = "39000", [sensorD .. "/temp1_max"] = "70000",
}
local failDiscovery = false
local storage = Storage:new(function(command)
    commands = commands + 1
    if command:find("lsblk", 1, true) then return failDiscovery and "broken" or "fixture" end
    return paths
end, function(path)
    assert(not path:find(sensorE, 1, true), "Unselected disks must not be sampled")
    readings = readings + 1
    return values[path]
end, function(input)
    assert(input == "fixture", "Invalid JSON fixture")
    return { blockdevices = tree }
end, function() return now end)
local settings = { ShowTemperature = true, DeviceUpdateInterval = 10, TemperatureUpdateInterval = 30, FallbackMaxHDD = 55, FallbackMaxSSD = 70 }
local partitions = { "/", "/home", "/fast", "/raid", "/usb" }
storage:Update(partitions, settings)
assert(commands == 2 and readings == 12, "Each selected sensor is sampled only once")
assert(storage:ForMount("/")[1].Temperature.Current == 42.85)
assert(storage:ForMount("/fast")[1].Temperature.Current == 51)
assert(Storage.reference(storage.Devices.nvme0n1, settings) == 80)
assert(Storage.reference(storage.Devices.nvme1n1, settings) == 85)
assert(Storage.reference(storage.Devices.sda, settings) == 55)
assert(Storage.reference(storage.Devices.sdb, settings) == 70)
assert(storage.Devices.sdc.Temperature == nil)
now = 105
storage:Update(partitions, settings)
assert(commands == 2 and readings == 12)
now = 110
storage:Update(partitions, settings)
assert(commands == 4 and readings == 12, "Discovery must not reset the sampling interval")
assert(storage.Devices.nvme0n1.Temperature.Current == 42.85)
now = 130
values[sensorA .. "/temp1_input"] = nil
storage:Update(partitions, settings)
assert(storage.Devices.nvme0n1.Temperature == nil, "Failed readings must not be stale")
assert(storage.Devices.sda.Temperature.Current == 47)
now = 140
failDiscovery = true
storage:Update(partitions, settings)
assert(#storage:ForMount("/") == 0)
settings.ShowTemperature, settings.ShowType = false, true
failDiscovery = false
local before = readings
storage:Update(partitions, settings)
assert(readings == before and storage.Devices.nvme0n1.Temperature == nil)
settings.ShowType = false
local oldCommands = commands
storage:Update(partitions, settings)
assert(commands == oldCommands and #storage:ForMount("/") == 0)

-- Test the actual widget without Cairo or CLI dependencies.
require("helpers.functions")
LunaJson = { decode = function() return {} end }
local Customization = require("loader.customization")
local rules = require("loader.customization_rules")
local schema = require("loader.customization_schema")
Config = assert(Customization.read("../lua/buildIn/default_config.lua", "Config"))
local theme = assert(Customization.read("../lua/buildIn/themes/theme_nebula.lua", "Theme"))
assert(Customization.validate(Config, schema.config, "Config"))
assert(rules.config.validate(Config))
assert(Customization.validate(theme, schema.theme, "Theme"))
assert(rules.theme.validate(theme, Config))
local disabledDisk = Customization.merge(Config, { Disk = { Enabled = false, ShowModel = Customization.UNSET, FallbackMaxHDD = Customization.UNSET } }, schema.config)
assert(Customization.validate(disabledDisk, schema.config, "Config"))
assert(disabledDisk.Disk.ShowModel == nil and disabledDisk.Disk.FallbackMaxHDD == nil)
for _, bad in ipairs({ 0, -1, 1.5, math.huge }) do
    assert(not rules.config.validate({ Disk = { TemperatureUpdateInterval = bad } }))
end
assert(not rules.config.validate({ Disk = { FallbackMaxSSD = 0 } }))
local noDiskProfile = Customization.merge(theme, { Temperature = { Disk = Customization.UNSET } }, schema.theme)
assert(Customization.validate(noDiskProfile, schema.theme, "Theme") and rules.theme.validate(noDiskProfile, Config))
require("loader.theme_loader"):apply(Config, theme)
Locale = assert(Customization.read("../lua/buildIn/languages/en.lua", "Locale"))
local Disk = require("widgets.harddisk")
local parsed = Disk.parseUsage([[Filesystem 1024-blocks Used Available Capacity Mounted on
/dev/sda1 1000 0 1000 0% /data with space
/dev/nvme0n1p2 2000 1000 1000 50% /
/dev/sda2 100 50 50 50% /not-selected]], { "/", "/data with space" })
assert(parsed["/data with space"].used == 0 and parsed["/"].percent == 50 and parsed["/"].percentStr == "50.00%" and parsed["/not-selected"] == nil)
assert(Disk:Usage(0, 1000) ~= "")
Config.Partitions = { "/" }
Config.BarGraph = nil
Disk._df = parsed
local rows = {}
Draw = {
    Header = function(_, _, _, y) return y + 10 end,
    Font = function() end,
    LeftText = function(_, _, text, y) assert(type(text) == "string"); return 0, y + 10 end,
    Row = function(_, _, y, left, _, _, _, right, font)
        rows[#rows + 1] = { left, right, font and font.FontColor }
        return y + 10
    end,
}
TextWidth = function() return 20 end
local sample = { Name = "nvme0n1", Kind = "NVMe SSD", Model = "SSD test", Temperature = { Current = 79, Max = 80 } }
Disk.Storage = { ForMount = function() return { sample } end }
assert(Disk:Display({}, 0) > 0)
assert(rows[2][1] == "nvme0n1 · NVMe SSD" and rows[2][2]:find("79", 1, true) and rows[2][3] == "#FF647C")
assert(rows[3][1] == "SSD test")
assert(Config.Text.Info.FontColor ~= "#FF647C", "Shared font must not be mutated")
local graphValue
BarGraph = { new = function() return { Draw = function(_, _, _, _, value) graphValue = value end } end }
Config.BarGraph = { Graph = { Color = "#FFFFFF" } }
Disk:Display({}, 0)
assert(type(graphValue) == "number" and graphValue == 50, "BarGraph requires a numeric value, not a percent string")
Config.BarGraph = nil
rows = {}
Config.Disk.ShowTemperature, Config.Disk.ShowModel, Config.Disk.ShowType = false, false, false
Disk:Display({}, 0)
assert(#rows == 1, "All device details disabled")
rows = {}
Config.Disk.ShowTemperature = true
Config.Temperature.Disk = nil
Disk:Display({}, 0)
assert(rows[2][3] == Config.Text.Info.FontColor, "Missing color profile falls back to the normal font")
-- Verify usage updates and that shell metacharacters in mount points are quoted.
local originalTime = os.time
local updateTime, dfCommands, storageUpdates = 200, {}, 0
os.time = function() return updateTime end
ReadCli = function(command)
    dfCommands[#dfCommands + 1] = command
    return "/dev/sda1 1000 500 500 50% /data with ' quote"
end
Disk.Storage = { Update = function(_, selected) storageUpdates = storageUpdates + 1 end }
Disk._lastUsage = nil
Config.Partitions = { "/data with ' quote" }
Config.Disk.UsageUpdateInterval = 5
Disk:Update()
assert(#dfCommands == 1 and dfCommands[1]:find("'/data with '\\'' quote'", 1, true))
assert(Disk._df[Config.Partitions[1]].used == 500 * 1024)
updateTime = 202
Disk:Update()
assert(#dfCommands == 1 and storageUpdates == 2)
updateTime = 205
Disk:Update()
assert(#dfCommands == 2 and storageUpdates == 3)
Config.Partitions = nil
Disk:Update()
assert(#dfCommands == 2 and storageUpdates == 4 and next(Disk._df) == nil)
os.time = originalTime
print("Storage regression tests passed (" .. _VERSION .. ")")
