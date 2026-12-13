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

--- Checks whether an array contains the supplied value.
--- @generic T
--- @param tab T[] Array to search.
--- @param val T Value to find.
--- @return boolean found
function InArray(tab, val)
    for _, value in ipairs(tab) do
        if value == val then
            return true
        end
    end

    return false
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

--- Formats a byte count using localized binary units.
--- @param bytes number|string|nil Numeric byte count to format.
--- @return string text
function FormatBytes(bytes, decimals)
    if not decimals then
        decimals = 2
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

--- Quotes a value for use as a single shell argument.
--- @param value any Value converted to a shell-safe string.
--- @return string quoted
function ShellQuote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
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

--- Checks whether the given path is a directory.
--- @param path string File path or schema property path.
--- @return boolean exists
function DirExists(path)
    return os.execute("test -d " .. ShellQuote(path)) == true
end

--- Checks whether the given path is a regular file.
--- @param path string File path or schema property path.
--- @return boolean exists
function FileExists(path)
    return os.execute("test -f " .. ShellQuote(path)) == true
end

--- Converts a numeric value and rounds it using floor(value + 0.5).
--- @param number number|string|nil Numeric input.
--- @return number|nil rounded
function FloatToNumber(number)  -- TODO: replace with Round()
    number = tonumber(number)
    if number then
        return math.floor(number + 0.5)
    end
    return nil
end

--- Round a number to a specified number of decimal places.
--- @param number number|string|nil Number to round.
--- @param decimals number|string|nil Number of decimal places to round to. Defaults to 0.
--- @return number|nil rounded
function Round(number, decimals)
    number = tonumber(number)
    decimals = tonumber(decimals) or 0

    if not number then
        return nil
    end

    local mult = 10 ^ (decimals or 0)
    return math.floor(tonumber(number) * mult + 0.5) / mult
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

--- Splits a string using a Lua pattern delimiter.
--- @param str string Input text.
--- @param delimiter string|nil Lua pattern separating fields.
--- @return string[] parts
function Split(str, delimiter)
    if delimiter == nil then
        delimiter = "\n"
    end
    local result = {}
    local from = 1
    local delim_from, delim_to = string.find(str, delimiter, from)
    while delim_from do
        table.insert(result, string.sub(str, from, delim_from - 1))
        from = delim_to + 1
        delim_from, delim_to = string.find(str, delimiter, from)
    end
    table.insert(result, string.sub(str, from))
    return result
end

--- Shortens text to the available Cairo width and appends a suffix.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|nil Text to display.
--- @param maxWidth number Maximum text advance in pixels.
--- @param suffix string|nil Suffix appended to shortened text.
--- @return string text
function TrimTextToWidth(cr, text, maxWidth, suffix)
    if not cr or not text or type(text) ~= "string" or text == "" or not maxWidth or maxWidth <= 0 then
        return ""
    end

    suffix = suffix or "…"

    local extents = cairo_text_extents_t:create()
    --- Measures text advance using the current Cairo font.
    --- @param value string Text to measure.
    --- @return number width
    local function getWidth(value)
        cairo_text_extents(cr, value, extents)
        return extents.x_advance
    end

    local width = getWidth(text)

    -- check if original text fits
    if width <= maxWidth then
        return text
    end

    -- reduce text char by char until it fits
    while #text > 0 do
        local offset = utf8.offset(text, -1)

        if not offset then
            return suffix
        end

        text = text:sub(1, -2)
        if getWidth(text .. suffix) <= maxWidth then
            return text .. suffix
        end
    end

    if getWidth(suffix) <= maxWidth then
        return suffix
    end

    return ""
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
