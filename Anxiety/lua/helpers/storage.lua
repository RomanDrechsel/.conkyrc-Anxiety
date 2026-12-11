--- Resolves mounted filesystems to physical disks and reads Linux hwmon temperatures.
--- No privileged commands or SMART polling are required.
---@class Storage
---@field Mounts table<string, StorageDevice[]>
---@field Devices table<string, StorageDevice>
---@field Run fun(command: string): string|nil
---@field ReadFile fun(path: string): string|nil
---@field Decode fun(input: string): any
---@field Now fun(): number
---@field LastDiscovery number|nil
---@field LastTemperature number|nil
---@field Selection string|nil
local Storage = {}
Storage.__index = Storage

---@class StorageTemperature
---@field Current number
---@field Max number|nil Recommended upper temperature limit, Celsius.
---@field Critical number|nil Critical temperature limit, Celsius.

---@class StorageDevice
---@field Name string Kernel block device name.
---@field Model string|nil Device model.
---@field Transport string|nil Connection type.
---@field Rotational boolean|nil Rotational medium indicator.
---@field Kind string Display name of device type.
---@field Sensor string|nil hwmon directory for this device.
---@field Temperature StorageTemperature|nil Cached reading.

local DISCOVER = "LC_ALL=C lsblk --json --tree -o NAME,KNAME,TYPE,TRAN,ROTA,MODEL,MOUNTPOINTS 2>/dev/null"
local PATHS = [[
for p in /sys/class/block/*; do
    [ -e "$p" ] || continue
    r=$(readlink -f -- "$p") || continue
    printf 'block\t%s\t%s\n' "${p##*/}" "$r"
done
for p in /sys/class/hwmon/hwmon*; do
    [ -r "$p/name" ] || continue
    IFS= read -r driver < "$p/name" || continue
    case "$driver" in nvme|drivetemp) ;; *) continue ;; esac
    h=$(readlink -f -- "$p") || continue
    if [ -e "$p/device" ]; then
        r=$(readlink -f -- "$p/device") || continue
    else
        case "$h" in */hwmon/hwmon*) r=${h%/hwmon/*} ;; *) continue ;; esac
    fi
    printf 'sensor\t%s\t%s\t%s\n' "$h" "$r" "$driver"
done
]]

local function readFile(path)
    local handle = io.open(path, "r")
    if not handle then
        return nil
    end
    local value = handle:read("*l")
    handle:close()
    return value
end

local function clean(value)
    if type(value) ~= "string" then
        return nil
    end
    value = value:match("^%s*(.-)%s*$")
    return value ~= "" and value or nil
end

local function rotational(value)
    if value == true or value == 1 or value == "1" then
        return true
    end
    if value == false or value == 0 or value == "0" then
        return false
    end
    return nil
end

local function deviceKind(name, transport, rotates)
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
    if rotates == false then
        -- USB flash drives cannot reliably be distinguished from external SSDs.
        if transport == "usb" then
            return "USB Storage"
        end
        if transport == "sata" or transport == "ata" or transport == "sas" then
            return prefix .. "SSD"
        end
        return prefix .. "Storage"
    end
    return prefix .. "Storage"
end

--- Creates a cache with injectable I/O for unit tests.
---@param command? fun(command: string): string|nil
---@param file? fun(path: string): string|nil
---@param decode? fun(input: string): any
---@param clock? fun(): number
---@return Storage
function Storage:new(command, file, decode, clock)
    return setmetatable({
        Mounts = {},
        Devices = {},
        Run = command or ReadCli,
        ReadFile = file or readFile,
        Decode = decode or LunaJson.decode,
        Now = clock or os.time
    }, self)
end

--- Builds a mount-to-device index from lsblk's tree. A repeated RAID/LVM node
--- contributes every physical ancestor instead of replacing the previous one.
---@param tree table
---@return table<string, StorageDevice[]> mounts
---@return table<string, StorageDevice> devices
function Storage.index(tree)
    ---@type table<string, StorageDevice[]>
    local mounts = {}
    ---@type table<string, StorageDevice>
    local devices = {}
    local seen = {}
    ---@param node table
    ---@param parent StorageDevice|nil
    local function walk(node, parent)
        if type(node) ~= "table" then
            return
        end
        local device = parent
        local name = clean(node.kname)
        if node.type == "disk" and name then
            device = devices[name]
            if not device then
                local transport = clean(node.tran)
                local rotates = rotational(node.rota)
                device = {
                    Name = name,
                    Model = clean(node.model),
                    Transport = transport,
                    Rotational = rotates,
                    Kind = deviceKind(name, transport, rotates),
                }
                devices[name] = device
            end
        end
        if device and type(node.mountpoints) == "table" then
            -- LunaJson can represent null array elements as holes.
            for _, mount in pairs(node.mountpoints) do
                if type(mount) == "string" and mount ~= "" then
                    mounts[mount] = mounts[mount] or {}
                    seen[mount] = seen[mount] or {}
                    if not seen[mount][device.Name] then
                        seen[mount][device.Name] = true
                        mounts[mount][#mounts[mount] + 1] = device
                    end
                end
            end
        end
        if type(node.children) == "table" then
            for _, child in ipairs(node.children) do
                walk(child, device)
            end
        end
    end
    for _, node in ipairs(tree) do
        walk(node, nil)
    end
    for _, list in pairs(mounts) do
        table.sort(list, function(a, b) return a.Name < b.Name end)
    end
    return mounts, devices
end

--- Associates hwmon devices with their exact sysfs ancestors, never by order.
---@param devices table<string, StorageDevice>
---@param output string|nil
function Storage.associate(devices, output)
    local paths, sensors = {}, {}
    for line in (output or ""):gmatch("[^\n]+") do
        local kind, name, path, driver = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t?(.*)$")
        if kind == "block" then
            paths[name] = path
        elseif kind == "sensor" and name:match("^/sys/devices/.+/hwmon/hwmon%d+$") and (driver == "nvme" or driver == "drivetemp") then
            sensors[#sensors + 1] = { Path = name, Device = path, Driver = driver }
        end
    end
    for name, device in pairs(devices) do
        device.Sensor = nil
        local path = paths[name]
        local bestLength, ambiguous = 0, false
        if path then
            for _, sensor in ipairs(sensors) do
                local expected = device.Kind == "NVMe SSD" and "nvme" or "drivetemp"
                if sensor.Driver == expected and (path == sensor.Device or path:sub(1, #sensor.Device + 1) == sensor.Device .. "/") then
                    local length = #sensor.Device
                    if length > bestLength then
                        device.Sensor, bestLength, ambiguous = sensor.Path, length, false
                    elseif length == bestLength and device.Sensor ~= sensor.Path then
                        ambiguous = true
                    end
                end
            end
        end
        if ambiguous then
            device.Sensor = nil
        end
    end
end

local function celsius(value)
    local number = tonumber(value)
    if not number or number ~= number or math.abs(number) == math.huge then
        return nil
    end
    number = number / 1000
    -- Discard nonsensical/sentinel readings; do not infer missing limits.
    if number <= -273.15 then
        return nil
    end
    return number
end

--- Reads the drive/composite sensor and optional hardware-reported limits.
---@param sensor string
---@return StorageTemperature|nil
function Storage:readTemperature(sensor)
    local function read(field)
        return celsius(self.ReadFile(sensor .. "/temp1_" .. field))
    end
    local current = read("input")
    if current == nil then
        return nil
    end
    local max, critical = read("max"), read("crit")
    return { Current = current, Max = max and max > 0 and max or nil,
        Critical = critical and critical > 0 and critical or nil }
end

local function due(previous, now, interval)
    return previous == nil or now < previous or now - previous >= interval
end

--- Refreshes topology and temperature at separate intervals. Only requested disks
--- are read, and a failed refresh drops stale readings instead of displaying them.
---@param partitions string[]
---@param settings table
function Storage:Update(partitions, settings)
    local now = self.Now()
    local showTemperature = settings.ShowTemperature == true
    local showDetails = showTemperature or settings.ShowModel == true or settings.ShowType == true
    if not showDetails or #partitions == 0 then
        self.Mounts, self.Devices, self.LastDiscovery, self.LastTemperature = {}, {}, nil, nil
        return
    end
    local key = table.concat(partitions, "\0") .. tostring(showTemperature)
    if key ~= self.Selection or due(self.LastDiscovery, now, settings.DeviceUpdateInterval or 60) then
        local previousDevices = self.Devices
        local refreshTemperature = key ~= self.Selection
        self.Selection, self.LastDiscovery = key, now
        local output = self.Run(DISCOVER)
        local ok, tree = pcall(self.Decode, output or "")
        self.Mounts, self.Devices = {}, {}
        if ok and type(tree) == "table" and type(tree.blockdevices) == "table" then
            self.Mounts, self.Devices = Storage.index(tree.blockdevices)
            if showTemperature then
                Storage.associate(self.Devices, self.Run(PATHS))
                -- Preserve the sampling interval when topology is refreshed more often.
                -- New or changed sensors receive a fresh reading immediately.
                for _, mount in ipairs(partitions) do
                    for _, device in ipairs(self.Mounts[mount] or {}) do
                        local previous = previousDevices[device.Name]
                        if device.Sensor then
                            if previous and previous.Sensor == device.Sensor and previous.Model == device.Model and previous.Transport == device.Transport then
                                device.Temperature = previous.Temperature
                            else
                                refreshTemperature = true
                            end
                        end
                    end
                end
            end
        else
            refreshTemperature = true
        end
        if refreshTemperature then self.LastTemperature = nil end
    end
    if not showTemperature then
        for _, device in pairs(self.Devices) do
            device.Temperature = nil
        end
        self.LastTemperature = nil
        return
    end
    if due(self.LastTemperature, now, settings.TemperatureUpdateInterval or 30) then
        self.LastTemperature = now
        local sampled = {}
        for _, mount in ipairs(partitions) do
            for _, device in ipairs(self.Mounts[mount] or {}) do
                if device.Sensor then
                    if sampled[device.Sensor] == nil then
                        sampled[device.Sensor] = self:readTemperature(device.Sensor) or false
                    end
                    device.Temperature = sampled[device.Sensor] or nil
                end
            end
        end
    end
end

---@param mount string
---@return StorageDevice[]
function Storage:ForMount(mount)
    return self.Mounts[mount] or {}
end

--- Chooses a color reference. Prefer hardware limits over configurable estimates.
---@param device StorageDevice
---@param settings table
---@return number|nil
function Storage.reference(device, settings)
    local temp = device.Temperature
    if not temp then return nil end
    if temp.Max and temp.Critical then return math.min(temp.Max, temp.Critical) end
    if temp.Max or temp.Critical then return temp.Max or temp.Critical end
    if device.Rotational == true then return settings.FallbackMaxHDD end
    if device.Kind == "NVMe SSD" or (device.Rotational == false and
        (device.Transport == "sata" or device.Transport == "ata" or device.Transport == "sas")) then
        return settings.FallbackMaxSSD
    end
    return nil
end

return Storage
