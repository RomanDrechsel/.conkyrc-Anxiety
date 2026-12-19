--- Writes a prefixed diagnostic message.
--- @param str any Value to log.
function Log(str)
    print(((Config and Config.LogPrefix) or "") .. VarDump(str, false))
end

--- Converts a value to text and removes surrounding whitespace.
--- @param s any Value to convert to text.
--- @return string text
function Trim(s)
    return tostring(s):match("^%s*(.-)%s*$")
end

--- Checks whether a value is nil or an empty string.
--- @param string string|nil Value to check.
--- @return boolean empty
function IsEmpty(string)
    return string == nil or string == ""
end

--- Checks whether a color is a six- or eight-digit hexadecimal string.
--- @param color string|nil Hexadecimal color.
--- @return boolean valid
function IsHexColor(color)
    if not color or type(color) ~= "string" then
        return false
    end

    color = color:gsub("^#", "")
    if (#color ~= 6 and #color ~= 8) or not color:match("^%x+$") then
        return false
    end

    return true
end

--- Converts a hexadecimal color into normalized RGBA components.
--- @param color string|nil Hexadecimal color.
--- @return number|nil red
--- @return number|nil green
--- @return number|nil blue
--- @return number|nil alpha
function SplitHexColor(color)
    if not color or not IsHexColor(color) then
        return nil, nil, nil, nil
    end

    color = color:gsub("^#", "")
    local r = tonumber(color:sub(1, 2), 16) / 255
    local g = tonumber(color:sub(3, 4), 16) / 255
    local b = tonumber(color:sub(5, 6), 16) / 255
    local a = (tonumber(color:sub(7, 8), 16) or 255) / 255

    return r, g, b, a
end

--- Returns the configured precision for the given data size.
--- Undefined units inherit the precision of the preceding unit.
--- @param bytes number|integer
--- @param precisionConfig DataSizePrecisionConfig|nil The precision configuration to use, if nil Config.DataSizePrecision is used.
--- @return integer
local function getDataSizePrecision(bytes, precisionConfig)
    if precisionConfig == nil then
        precisionConfig = Config.DataSizePrecision
    end

    if not precisionConfig then
        return 2
    end

    local dataSizeExponents = {
        B = 0,
        KiB = 1,
        MiB = 2,
        GiB = 3,
        TiB = 4,
        PiB = 5,
        EiB = 6,
        ZiB = 7,
        YiB = 8,
        RiB = 9,
        QiB = 10,
    }
    local precision = 2
    local bestExponent = -1

    bytes = math.abs(bytes)

    for unit, decimals in pairs(precisionConfig) do
        local exponent = dataSizeExponents[unit]

        if exponent and exponent > bestExponent and (exponent == 0 or bytes >= 1024 ^ exponent) then
            precision = decimals
            bestExponent = exponent
        end
    end

    return precision
end

--- Formats a byte count using localized binary units.
--- @param bytes number|integer|string|nil Numeric byte count to format.
--- @param decimals number|integer|DataSizePrecisionConfig|nil Number of decimal places to use.
--- @return string text
function FormatBytes(bytes, decimals)
    if type(bytes) == "string" then
        bytes = tonumber(bytes)
    end

    if not bytes then
        return Locale.NA
    end

    local precisionConfig = nil
    if type(decimals) == "table" then
        precisionConfig = decimals
        decimals = nil
    end

    if not decimals then
        decimals = getDataSizePrecision(bytes, precisionConfig)
    end
    local str_size = "%." .. decimals .. "f"

    if bytes then
        bytes = tonumber(Trim(bytes))
        if bytes > 1073741824 then
            return string.format(str_size, bytes / 1073741824) .. " " .. Locale.GiB
        elseif bytes > 1048576 then
            return string.format(str_size, bytes / 1048576) .. " " .. Locale.MiB
        elseif bytes > 1024 then
            return string.format(str_size, bytes / 1024) .. " " .. Locale.KiB
        else
            return string.format("%.0f", bytes) .. " " .. Locale.Byte
        end
    end
    return Locale.NA
end

--- format percentage values with a given number of decimals
--- @param percentage number|integer|nil percentage to be formatted
--- @param decimals integer|number|nil number of decimals to be used
--- @return string formatted percentage
function FormatPercentage(percentage, decimals)
    if not percentage then
        return Locale.NA
    end

    if not decimals then
        decimals = 0
    end

    return string.format("%." .. decimals .. "f%%", percentage)
end

--- format a watt value wit ha given number of decimals
--- @param value number|integer|nil value to be formatted
--- @param decimals integer|number|nil number of decimals to be used
--- @return string formatted value
function FormatWatts(value, decimals)
    if not value then
        return Locale.NA
    end

    if not decimals then
        decimals = 1
    end
    return string.format("%." .. decimals .. "f W", value)
end

--- Returns the home directory with a trailing slash, or an empty string.
--- @return string path
function HomePath()
    local home = os.getenv("HOME") or os.getenv("USERPROFILE")
    if home then
        return home .. "/"
    end
    return ""
end

--- Runs a shell command and reads its standard output, stripping trailing newlines.
--- @param command string Shell command or executable name.
--- @return string|nil output
function ReadCli(command)
    local handle = io.popen(command, "r")

    if not handle then
        return nil
    end

    local output = handle:read("*a")
    handle:close()

    if output then
        output = output:gsub("[\r\n]+$", "")
    end

    return output
end

--- Checks whether a validated executable name is available in PATH.
--- @param command string Shell command or executable name.
--- @return boolean exists
function CommandExists(command)
    if type(command) ~= "string" or command == "" then
        return false
    end

    -- Prevent shell command injection.
    if not command:match("^[%w_%.%-]+$") then
        return false
    end

    return os.execute("command -v " .. command .. " >/dev/null 2>&1") == true
end

--- Recursively copies a table and its nested tables.
--- @generic T: table
--- @param t T Table to copy.
--- @return T copy
function TableCopy(t)
    local ret = {};
    for k, v in pairs(t) do
        if type(v) == "table" then
            ret[k] = TableCopy(v);
        else
            ret[k] = v;
        end
    end
    return ret;
end

local cache_dir = HomePath() .. ".cache/Anxiety-Conky/"
--- Writes content to a file in the Anxiety cache directory.
--- @param file string File name.
--- @param content string|number Content to write.
function WriteToCacheFile(file, content)
    os.execute("mkdir -p '" .. cache_dir .. "'")

    local cache_file = io.open(cache_dir .. file, "w")
    if cache_file then
        cache_file:write(content)
        cache_file:close()
    end
end

--- Reads the contents of an Anxiety cache file.
--- @param file string File name.
--- @return string|nil content
function ReadFromCacheFile(file)
    local cache_file = io.open(cache_dir .. file, "r")
    if cache_file then
        local content = cache_file:read("*a")
        cache_file:close()
        return content
    end

    return nil
end

--- Reads the first line of a file
--- @param file string file path
--- @param default string|nil default value
--- @return string|nil line or default value if file does not exist
function ReadLineFromFile(file, default)
    local handle = io.open(file, "r")
    if handle then
        local line = handle:read("*l")
        handle:close()
        if line and line ~= "" then
            return line
        end
    end

    return default
end

--- Reads a simple number from a file
--- @param file string file path
--- @param default number|nil default value
--- @return number|nil number or default value if file does not exist or does not contains a number
function ReadNumberFromFile(file, default)
    local handle = io.open(file, "r")
    if handle then
        local number = handle:read("n")
        handle:close()
        if number and math.abs(number) < math.huge then
            return number
        end
    end

    return default
end

--- Removes surrounding whitespace.
--- @param value any Value to trim.
--- @return string|nil trimmed
function Trim(value)
    if type(value) == "number" then
        value = tostring(value)
    end

    if type(value) ~= "string" then
        return nil
    end

    value = value:match("^%s*(.-)%s*$")

    if value ~= "" then
        return value
    end

    return nil
end

--- Parses a value to a boolean
--- Supported values: true, false, 1, 0, "1", "0", "true", "false" (case insensitive)
--- @param value any Value to parse.
--- @return boolean|nil
function ParseBoolean(value)
    if type(value) == "string" then
        value = value.lower()
    end

    if value == true or value == 1 or value == "1" or value == "true" then
        return true
    end

    if value == false or value == 0 or value == "0" or value == "false" then
        return false
    end

    return nil
end

--- Converts a value into a diagnostic string recursively.
--- @param o any Value to process.
--- @param print_output boolean|nil if nil or true, prints the string to console. Else returns the string.
--- @return string|nil text
function VarDump(o, print_output)
    local text = ""
    if type(o) == "table" then
        text = "{ "
        for k, v in pairs(o) do
            local key = k
            if type(key) ~= "number" then
                key = '"' .. tostring(key) .. '"'
            end
            text = text .. "[" .. key .. "] = " .. VarDump(v, false) .. ","
        end

        text = text .. "} "
    else
        text = tostring(o)
    end

    if print_output == nil or print_output == true then
        print(text)
        return
    end

    return text
end

--- Recursively copies defaults and applies table overrides.
--- @param defaults table|nil Default values.
--- @param overrides table|nil Values overriding defaults.
--- @return table result
function TableMerge(defaults, overrides)
    local result = TableCopy(defaults or {})

    if type(overrides) ~= "table" then
        return result
    end

    for key, value in pairs(overrides) do
        if type(value) == "table" then
            if type(result[key]) == "table" then
                result[key] = TableMerge(result[key], value)
            else
                result[key] = TableCopy(value)
            end
        else
            result[key] = value
        end
    end

    return result
end

--- Formats Celsius input in the selected unit and limits decimal precision.
--- @param value number|string|nil Temperature in degrees Celsius.
--- @param unit "C"|"F"|nil Output unit; nil uses configuration.
--- @param precision integer|nil Maximum decimal places; negative or nil uses configuration.
--- @return string|nil text
function FormatTemperature(value, unit, precision)
    local text = tostring(value):gsub(",", ".")
    local number = tonumber(text)

    if number == nil then
        return nil
    end

    local decimals = text:match("[.,](%d+)$")
    local valuePrecision = decimals and #decimals or 0

    precision = precision and precision >= 0 and precision or Config.TemperatureDecimals
    precision = precision and precision >= 0 and math.min(precision, valuePrecision) or valuePrecision

    unit = unit or Config.TemperatureUnit
    if (unit ~= "F") then
        unit = "C"
    end

    if unit == "C" then
        return string.format("%." .. precision .. "f °C", number)
    else
        return string.format("%." .. precision .. "f °F", ((number * 9 / 5) + 32))
    end
end

--- Restricts a number to the supplied inclusive bounds.
--- @param value any Value to process.
--- @param low number Numeric bound.
--- @param high number Numeric bound.
--- @return number result
function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end
