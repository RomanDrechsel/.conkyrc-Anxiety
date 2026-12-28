local Hwmon = require("helpers.hwmon")

--- Caches filesystem usage, physical disks and Linux hwmon temperatures.
--- No privileged commands or SMART polling are required.
--- @class Storage
--- @field Mounts table<string, StorageDevice[]>
--- @field Devices table<string, StorageDevice>
--- @field Usage table<string, DiskUsage>
--- @field UsageTimer Timer
--- @field DiscoveryTimer Timer
--- @field TemperatureTimer Timer?
--- @field Hwmon Hwmon
local Storage = {}
Storage.__index = Storage

--- @type Storage|nil
local instance = nil


--- @class DiskUsage
--- @field size number Total bytes.
--- @field used number Used bytes.
--- @field percent number Usage percentage.
--- @field percentStr string Formatted usage percentage.

--- @class StorageDevice
--- @field Name string Kernel block device name.
--- @field Model string|nil Device model.
--- @field Transport string|nil Connection type.
--- @field Rotational boolean|nil Rotational medium indicator.
--- @field Kind string Display name of device type.
--- @field Sensor string|nil hwmon directory for this device.
--- @field Temperature Temperature|nil Cached reading.

local DISCOVER = "LC_ALL=C lsblk --json --tree -o NAME,KNAME,TYPE,TRAN,ROTA,MODEL,MOUNTPOINTS 2>/dev/null"

--- Creates or returns the shared Storage instance (Singleton).
--- @return Storage
function Storage:new()
    if not instance then
        instance = setmetatable({
            Usage = {},
            UsageTimer = Timer:new(Config.Disk.UsageUpdateInterval or 5, true),
            Mounts = {},
            Devices = {},
            Hwmon = Hwmon:new(),
            DiscoveryTimer = Timer:new(Config.Disk.DeviceUpdateInterval or 60, true),
            TemperatureTimer = Config.Disk.ShowTemperature == true and Timer:new(Config.Disk.TemperatureUpdateInterval or 30, true) or nil,
        }, self)
    end
    return instance
end

--- Updates filesystem usage, device information and temperatures.
function Storage:Update()
    if #Config.Disk.Partitions == 0 then
        return
    end

    if self.UsageTimer:Ready() then
        self:_updateUsage(Config.Disk.Partitions)
    end

    local showTemperature = Config.Disk.ShowTemperature == true
    local showDetails = showTemperature or Config.Disk.ShowModel == true or Config.Disk.ShowType == true

    if not showDetails then
        return
    end

    local newSensors = false

    if self.DiscoveryTimer:Ready() then
        local previousDevices = self.Devices

        if self:_discover(Config.Disk.Partitions) and showTemperature then
            newSensors = self:_discoverSensors(previousDevices)
        end
    end

    if showTemperature and self.TemperatureTimer then
        local ready = self.TemperatureTimer:Ready()

        if ready or newSensors then
            self:_updateTemperatures()
        end
    end
end

--- Returns cached filesystem usage for a mount point.
--- @param mount string Mount point.
--- @return DiskUsage|nil
function Storage:UsageForMount(mount)
    return self.Usage[mount]
end

--- Returns the most thermally stressed device for a mount point.
--- @param mount string Mount point.
--- @return Temperature|nil temperature
function Storage:TemperatureForMount(mount)
    local highest = nil
    local highestRank = -1
    local ranks = { invalid = 0, normal = 1, warning = 2, high = 3, critical = 4 }

    for _, device in ipairs(self:ForMount(mount)) do
        local temperature = device.Temperature
        if temperature then
            local rank = ranks[temperature:GetState()]
            if not highest or rank > highestRank or (rank == highestRank and (temperature.Value or -math.huge) > (highest.Value or -math.huge)) then
                highest = temperature
                highestRank = rank
            end
        end
    end

    return highest
end

--- Parses POSIX df output for the selected mount points.
--- @private
--- @param output string|nil Command output.
--- @param partitions string[] Configured mount points.
--- @return table<string, DiskUsage>
function Storage:_parseUsage(output, partitions)
    local usage = {}
    local selected = {}

    for _, mount in ipairs(partitions) do
        selected[mount] = true
    end

    for line in (output or ""):gmatch("[^\n]+") do
        local sizeText, usedText, mount = line:match("^.-%s+(%d+)%s+(%d+)%s+%-?%d+%s+%d+%%%s+(.+)$")
        local size = tonumber(sizeText)
        local used = tonumber(usedText)

        if mount and selected[mount] and size and size > 0 and used then
            local percent = used / size * 100

            usage[mount] = {
                size = size * 1024,
                used = used * 1024,
                percent = percent,
                percentStr = FormatPercentage(percent, Config.Disk.PartitionUsagePercentPrecisions or 2),
            }
        end
    end

    return usage
end

--- Reads filesystem usage only for configured mount points.
--- @private
--- @param partitions string[] Configured mount points.
function Storage:_updateUsage(partitions)
    local arguments = {}

    for _, mount in ipairs(partitions) do
        arguments[#arguments+1] = "'" .. mount:gsub("'", "'\\''") .. "'"
    end

    local output = ReadCli("LC_ALL=C df -kP -- " .. table.concat(arguments, " ") .. " 2>/dev/null")
    self.Usage = self:_parseUsage(output, partitions)
end

--- Returns the devices for a given mount.
--- @param mount string
--- @return StorageDevice[]
function Storage:ForMount(mount)
    return self.Mounts[mount] or {}
end

--- return a string representing the kind of device.
--- @private
--- @param name string Kernel block device name.
--- @param transport string|nil Connection type.
--- @param rotates boolean|nil Rotational medium indicator.
--- @return string
function Storage:_deviceKind(name, transport, rotates)
    if transport == "nvme" or name:match("^nvme%d") then
        return "NVMe SSD"
    end

    if transport == "mmc" or name:match("^mmcblk") then
        return "MMC"
    end

    local prefix = transport and transport:upper() .. " " or ""

    if rotates == true then
        return prefix .. "HDD"
    end

    -- USB flash drives cannot reliably be distinguished from external SSDs.
    if rotates == false and (transport == "sata" or transport == "ata" or transport == "sas") then
        return prefix .. "SSD"
    end

    return prefix .. "Storage"
end

--- Creates a device record from an lsblk node.
--- @private
--- @param node table The node to extract data from.
--- @param name string The name of the device.
--- @return table The device record.
function Storage:_createDevice(node, name)
    local transport = Trim(node.tran)
    local rotates = ParseBoolean(node.rota)

    return {
        Name = name,
        Model = Trim(node.model),
        Transport = transport,
        Rotational = rotates,
        Kind = self:_deviceKind(name, transport, rotates),
    }
end

--- Adds the physical disk to a selected mount, without duplicates.
--- @private
--- @param mounts table The mount cache.
--- @param mount string The mount point.
--- @param device table The device record.
function Storage:_addMount(mounts, mount, device)
    mounts[mount] = mounts[mount] or {}

    for _, existing in ipairs(mounts[mount]) do
        if existing.Name == device.Name then
            return
        end
    end

    mounts[mount][#mounts[mount]+1] = device
end

--- Adds selected mount points of a node to the device cache.
--- @private
--- @param node table The node record.
--- @param disk table? The disk record.
--- @param selected table The selected mount points.
--- @param mounts table The mount cache.
--- @param devices table The device cache.
function Storage:_indexMounts(node, disk, selected, mounts, devices)
    if not disk or type(node.mountpoints) ~= "table" then
        return
    end

    local name = Trim(disk.kname)

    if not name then
        return
    end

    -- JSON null entries can create gaps in the mountpoints array.
    for _, mount in pairs(node.mountpoints) do
        if type(mount) == "string" and mount ~= "" and (not selected or selected[mount]) then
            local device = devices[name] or self:_createDevice(disk, name)
            devices[name] = device
            self:_addMount(mounts, mount, device)
        end
    end
end

--- Walks the lsblk tree, retaining the physical parent of each partition.
--- @private
--- @param node table The node to walk.
--- @param disk table? The current disk.
--- @param selected table The selected devices.
--- @param mounts table The mountpoints.
--- @param devices table The devices.
function Storage:_indexNode(node, disk, selected, mounts, devices)
    if type(node) ~= "table" then
        return
    end

    if node.type == "disk" then
        disk = node
    end

    self:_indexMounts(node, disk, selected, mounts, devices)

    if type(node.children) ~= "table" then
        return
    end

    for _, child in ipairs(node.children) do
        self:_indexNode(child, disk, selected, mounts, devices)
    end
end

--- Builds an index containing only the selected mounts and their physical disks.
--- Repeated RAID/LVM nodes retain all physical ancestors.
--- @private
--- @param tree table
--- @param partitions? string[] Omit to index all mounted devices.
--- @return table<string, StorageDevice[]> mounts
--- @return table<string, StorageDevice> devices
function Storage:_index(tree, partitions)
    local mounts, devices = {}, {}
    local selected

    if partitions then
        selected = {}

        for _, mount in ipairs(partitions) do
            selected[mount] = true
        end
    end

    for _, node in ipairs(tree) do
        self:_indexNode(node, nil, selected, mounts, devices)
    end

    for _, list in pairs(mounts) do
        table.sort(list, function(a, b)
            return a.Name < b.Name
        end)
    end

    return mounts, devices
end

--- Associates the selected disks with their exact hwmon ancestors.
--- @private
--- @param devices table<string, StorageDevice>
--- @param output string|nil
function Storage:_associate(devices, output)
    local paths, sensors = self.Hwmon:Parse(output)

    for name, device in pairs(devices) do
        local driver = device.Kind == "NVMe SSD" and "nvme" or "drivetemp"
        device.Sensor = self.Hwmon:FindSensor(paths[name], driver, sensors)
    end
end

--- Checks upper drive limits, excluding unavailable NVMe sentinel values.
--- @param value number|nil
--- @return boolean
local function validDriveLimit(value)
    return type(value) == "number" and value == value and value > 0 and value <= 150
end

--- Reads the drive temperature and keeps warning and critical limits separate.
--- @private
--- @param sensor string The path to the sensor.
--- @param fallbackMax number Estimated upper operating threshold.
--- @param fallbackCritical number Estimated critical threshold.
--- @param warningMargin number Early warning margin below Max in Celsius.
--- @return Temperature|nil temperature
function Storage:_readTemperature(sensor, fallbackMax, fallbackCritical, warningMargin)
    local current = self.Hwmon:ReadTemperature(sensor .. "/temp1_input")
    if type(current) ~= "number" or current ~= current or current <= -273.15 or current >= 1000 then
        return nil
    end

    local max = self.Hwmon:ReadTemperature(sensor .. "/temp1_max")
    local critical = self.Hwmon:ReadTemperature(sensor .. "/temp1_crit")
    if not validDriveLimit(max) then
        max = nil
    end
    if not validDriveLimit(critical) then
        critical = nil
    end

    -- Prefer hardware limits. A missing critical limit uses the configured
    -- estimate, but must not contradict a reported upper operating limit.
    if not max then
        max = math.min(fallbackMax, critical or fallbackMax)
    end
    --- @cast max number

    if not critical then
        critical = math.max(max, fallbackCritical)
    end
    --- @cast critical number

    max = math.min(max, critical)
    local warning = math.max(max * 0.5, max - warningMargin)
    --- @cast warning number

    -- temp1_min is a cold operating limit, not a heat-warning baseline.
    return Temperature:new(current, nil, max, nil, Config.Disk.TemperaturePrecision, warning, critical)
end

--- Samples each selected physical sensor once, even for shared mount points.
--- @private
function Storage:_updateTemperatures()
    local sampled = {}
    local config = Config.Disk

    for _, device in pairs(self.Devices) do
        if device.Sensor then
            if sampled[device.Sensor] == nil then
                local fallbackMax, fallbackCritical
                if device.Rotational == true then
                    fallbackMax = config.FallbackMaxHDD or 55
                    fallbackCritical = config.FallbackCriticalHDD or 60
                elseif device.Kind == "NVMe SSD" then
                    fallbackMax = config.FallbackMaxNVMe or 75
                    fallbackCritical = config.FallbackCriticalNVMe or 85
                else
                    fallbackMax = config.FallbackMaxSSD or 70
                    fallbackCritical = config.FallbackCriticalSSD or 80
                end

                sampled[device.Sensor] = self:_readTemperature(device.Sensor, fallbackMax, fallbackCritical, config.TemperatureWarningMargin or 10) or false
            end

            device.Temperature = sampled[device.Sensor] or nil
        else
            device.Temperature = nil
        end
    end
end

--- Discovers physical disks for the selected mount points.
--- @private
--- @param partitions string[]
--- @return boolean
function Storage:_discover(partitions)
    local output = ReadCli(DISCOVER)
    local ok, tree = pcall(LunaJson.decode, output or "")

    self.Mounts = {}
    self.Devices = {}

    if not ok or type(tree) ~= "table" or type(tree.blockdevices) ~= "table" then
        return false
    end

    self.Mounts, self.Devices = self:_index(tree.blockdevices, partitions)
    return true
end

--- Resolves sensors only for selected physical disks.
--- @private
--- @param previousDevices table<string, StorageDevice>
--- @return boolean newSensors Whether a new sensor needs an immediate reading.
function Storage:_discoverSensors(previousDevices)
    local names = {}

    for name in pairs(self.Devices) do
        names[#names+1] = name
    end

    if #names == 0 then
        return false
    end

    table.sort(names)
    self:_associate(self.Devices, self.Hwmon:Discover(names))

    local newSensors = false

    -- Keep cached readings if the device and sensor have not changed.
    for name, device in pairs(self.Devices) do
        local previous = previousDevices[name]
        local unchanged = previous and previous.Sensor == device.Sensor and previous.Model == device.Model and previous.Transport == device.Transport

        if device.Sensor and unchanged then
            device.Temperature = previous.Temperature
        elseif device.Sensor then
            newSensors = true
        end
    end
    return newSensors
end

return Storage
