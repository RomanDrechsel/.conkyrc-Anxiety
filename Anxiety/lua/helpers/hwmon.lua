--- @class HwmonSensor
--- @field Path string Resolved hwmon directory.
--- @field Device string Resolved physical device path.
--- @field Driver string hwmon driver name.

local DISCOVER = [[
for p in /sys/class/hwmon/hwmon*; do
    [ -r "$p/name" ] || continue

    IFS= read -r driver < "$p/name" || continue

    h=$(readlink -f -- "$p") || continue

    r=${h%/*}
    r=${r%/hwmon}

    printf 'sensor\t%s\t%s\t%s\n' "$h" "$r" "$driver"
done
]]

--- Reads Linux hardware monitoring data without lm-sensors.
--- @class Hwmon
local Hwmon = {}
Hwmon.__index = Hwmon


--- @type Hwmon|nil
local instance = nil


--- Creates or returns the shared Hwmon instance (Singleton).
--- @return Hwmon
function Hwmon:new()
    if not instance then
        instance = setmetatable({}, self)
    end
    return instance
end

--- Reads a temperature attribute in degrees Celsius.
--- @param path string
--- @return number|nil
function Hwmon:ReadTemperature(path)
    local value = ReadNumberFromFile(path)

    if value == nil or not (math.abs(value) < math.huge) or value < -273150 then
        return nil
    end

    return value / 1000
end

--- Discovers sensors and resolves only the requested block device paths.
--- @param names? string[] Kernel block device names.
--- @return string|nil
function Hwmon:Discover(names)
    local arguments = {}

    for _, name in ipairs(names or {}) do
        -- Quote kernel names before passing them to the shell.
        arguments[#arguments+1] = "'" .. name:gsub("'", "'\\''") .. "'"
    end

    local blocks = ""

    if #arguments > 0 then
        blocks = "for name in " .. table.concat(arguments, " ") .. [[; do
    r=$(readlink -f -- "/sys/class/block/$name") || continue
    printf 'block\t%s\t%s\n' "$name" "$r"
done
]]
    end

    return ReadCli(blocks .. DISCOVER)
end

--- Parses discovery output into block paths and sensor records.
--- @param output string|nil
--- @return table<string, string> paths
--- @return HwmonSensor[] sensors
function Hwmon:Parse(output)
    local paths, sensors = {}, {}

    for line in (output or ""):gmatch("[^\n]+") do
        local kind, name, path, driver = line:match(
            "^([^\t]+)\t([^\t]+)\t([^\t]+)\t?(.*)$")

        if kind == "block" then
            paths[name] = path
        elseif kind == "sensor" and name:match("^/sys/devices/.+/hwmon%d+$") and
            driver ~= "" then
            sensors[#sensors+1] = {
                Path = name,
                Device = path,
                Driver = driver,
            }
        end
    end

    return paths, sensors
end

--- Finds the closest matching ancestor; ambiguous matches are rejected.
--- @param path string|nil
--- @param driver string
--- @param sensors HwmonSensor[]
--- @return string|nil
function Hwmon:FindSensor(path, driver, sensors)
    if not path then return nil end

    local best, bestLength, ambiguous = nil, 0, false

    for _, sensor in ipairs(sensors) do
        local matches = path == sensor.Device or path:sub(1, #sensor.Device + 1) == sensor.Device .. "/"

        if sensor.Driver == driver and matches then
            local length = #sensor.Device

            if length > bestLength then
                best, bestLength, ambiguous = sensor.Path, length, false
            elseif length == bestLength and best ~= sensor.Path then
                ambiguous = true
            end
        end
    end

    if ambiguous then return nil end

    return best
end

return Hwmon
