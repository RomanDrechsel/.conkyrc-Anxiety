--- Writes a prefixed diagnostic message.
--- @param str any Value to log.
function Log(str)
    print(((Config and Config.LogPrefix) or "") .. VarDump(false, str))
end

--- Converts a value to text and removes surrounding whitespace.
--- @param s any Value to convert to text.
--- @return string text
function Trim(s)
    return tostring(s):match("^%s*(.-)%s*$")
end

--- Checks whether a value is nil or an empty string.
--- @param value any Value to check.
--- @return boolean empty
function IsEmpty(value)
    if not value then
        return true
    end

    if type(value) == "string" and value == "" then
        return true
    end

    if type(value) == "table" then
        if value.IsEmpty and type(value.IsEmpty) == "function" then
            return value.IsEmpty()
        elseif value.Valid and type(value.Valid) == "function" then
            return not value.Valid()
        elseif #value == 0 then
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

--- Formats a number using configurable separators.
--- @param value number Number to format.
--- @param decimals? integer Number of decimal places.
--- @return string
function FormatNumber(value, decimals)
    decimals = decimals or 0
    local decimalSeparator = Config.DecimalSeparator or Locale.DecimalSeparator or ","
    local thousandsSeparator = Config.ThousandsSeparator or Locale.ThousandsSeparator or ""

    local formatted = string.format("%." .. decimals .. "f", value)
    local integer, fraction = formatted:match("^([%-]?%d+)[.,]?(%d*)$")

    if not integer then
        return formatted
    end

    if thousandsSeparator ~= "" then
        integer = integer:reverse():gsub("(%d%d%d)", "%1" .. thousandsSeparator):reverse()

        if integer:sub(1, #thousandsSeparator) == thousandsSeparator then
            integer = integer:sub(#thousandsSeparator + 1)
        end

        if integer:sub(1, 1 + #thousandsSeparator) == "-" .. thousandsSeparator then
            integer = "-" .. integer:sub(2 + #thousandsSeparator)
        end
    end

    if fraction ~= "" then
        return integer .. decimalSeparator .. fraction
    end

    return integer
end

--- Formats a byte count using localized binary units.
--- @param bytes integer|string|nil Numeric byte count to format.
--- @param decimals integer|DataSizePrecisionConfig|nil Number of decimal places to use, default is Config.DataSizePrecision
--- @return string text
function FormatBytes(bytes, decimals)
    bytes = tonumber(bytes)
    if not bytes then
        return Locale.NA
    end

    local precisionConfig = nil
    if type(decimals) == "table" then
        precisionConfig = decimals
        decimals = nil
    end

    if not decimals then
        decimals = getDataSizePrecision(bytes, precisionConfig or Config.DataSizePrecision)
    end
    --- @cast decimals integer

    local dataSizeUnits = {
        { Divisor = 1024 ^ 5, Label = Locale.DataSize_PiB },
        { Divisor = 1024 ^ 4, Label = Locale.DataSize_TiB },
        { Divisor = 1024 ^ 3, Label = Locale.DataSize_GiB },
        { Divisor = 1024 ^ 2, Label = Locale.DataSize_MiB },
        { Divisor = 1024 ^ 1, Label = Locale.DataSize_KiB },
        { Divisor = 1, Label = Locale.DataSize_B },
    }

    for _, unit in ipairs(dataSizeUnits) do
        if bytes >= unit.Divisor or unit.Divisor == 1 then
            return FormatNumber(bytes / unit.Divisor, unit.Divisor == 1 and 0 or decimals) .. " " .. unit.Label
        end
    end
    return Locale.NA
end

--- format percentage values with a given number of decimals
--- @param percentage number|nil percentage to be formatted
--- @param decimals integer|nil number of decimals to be used
--- @return string formatted percentage
function FormatPercentage(percentage, decimals)
    if not percentage then
        return Locale.NA
    end

    if not decimals then
        decimals = 0
    end
    return FormatNumber(percentage, decimals) .. "%"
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
    return FormatNumber(value, decimals) .. " W"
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

    -- remove linebreak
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

--- Converts multiple values into a diagnostic string recursively.
--- @param print_output boolean|nil Prints the string unless explicitly set to false.
--- @param ... any Values to process.
--- @return string|nil text
function VarDump(print_output, ...)
    --- @type table<table, boolean>
    local visited = {}

    --- @param value any
    --- @return string
    local function dump(value)
        if type(value) == "function" then
            return "<function>"
        end

        if type(value) ~= "table" then
            return type(value) .. ":" .. tostring(value)
        end

        if visited[value] then
            return "<circular reference>"
        end

        visited[value] = true

        local parts = {}

        for k, v in pairs(value) do
            local key = tostring(k)

            if type(k) == "string" then
                key = string.format("%q", k)
            end

            parts[#parts+1] = "[" .. key .. "] = " .. dump(v)
        end

        visited[value] = nil

        return "{ " .. table.concat(parts, ", ") .. " }"
    end

    local parts = {}

    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if type(value) ~= "table" then
            parts[#parts+1] = tostring(value)
        else
            parts[#parts+1] = dump(select(i, ...))
        end
    end

    local text = table.concat(parts, "\n")
    if print_output ~= false then
        print(text)
    else
        return text
    end
end

--- Displays documented class fields, runtime properties and methods.
--- @param module string Lua module name.
--- @param object table Class or class instance.
--- @param print_output? boolean Prints the result unless explicitly set to false.
--- @return string|nil text
function ClassDump(module, object, print_output)
    local className = module
    local baseClasses = nil
    local fields = {}
    local properties = {}
    local methods = {}
    local path = package.searchpath(module, package.path)

    -- Read class documentation.
    if path then
        local file = io.open(path, "r")

        if file then
            local currentClass = nil

            for line in file:lines() do
                local declaration = line:match("^%s*%-%-%-%s*@class%s+(.+)")

                if declaration then
                    currentClass = {
                        Name = declaration:match("^(%S+)"),
                        BaseClasses = declaration:match(":%s*(.+)$"),
                        Fields = {},
                    }

                    className = currentClass.Name
                    baseClasses = currentClass.BaseClasses
                    fields = currentClass.Fields
                end

                local field = line:match("^%s*%-%-%-%s*@field%s+(.+)")

                if field and currentClass then
                    local visibility = "public"

                    for _, modifier in ipairs({ "private", "protected", "public", "package" }) do
                        if field:match("^" .. modifier .. "%s+") then
                            visibility = modifier
                            field = field:gsub("^" .. modifier .. "%s+", "")
                            break
                        end
                    end

                    local name, field_declaration = field:match("^(%S+)%s+(.+)$")

                    if name and field_declaration then
                        name = name:gsub("%?$", "")

                        currentClass.Fields[name] = {
                            Visibility = visibility,
                            Declaration = field_declaration,
                        }
                    end
                end
            end

            file:close()
        end
    end

    -- Collect documented properties.
    for name, field in pairs(fields) do
        local value = rawget(object, name)

        properties[name] = {
            Visibility = field.Visibility,
            Declaration = field.Declaration,
            Value = value ~= nil and VarDump(false, value) or "<not initialized>",
        }
    end

    -- Collect runtime properties and methods.
    for name, value in pairs(object) do
        if name ~= "__index" then
            if type(value) == "function" then
                methods[tostring(name)] = true
            elseif not properties[name] then
                properties[name] = {
                    Visibility = "unknown",
                    Declaration = type(value),
                    Value = VarDump(false, value),
                }
            end
        end
    end

    -- Collect methods inherited through the metatable.
    local metatable = getmetatable(object)

    if type(metatable) == "table" and type(metatable.__index) == "table" then
        for name, value in pairs(metatable.__index) do
            if type(value) == "function" then
                methods[tostring(name)] = true
            end
        end
    end

    -- Sort property and method names.
    local propertyNames = {}
    local methodNames = {}

    for name in pairs(properties) do
        propertyNames[#propertyNames+1] = name
    end

    for name in pairs(methods) do
        methodNames[#methodNames+1] = name
    end

    table.sort(propertyNames)
    table.sort(methodNames)

    -- Build diagnostic output.
    local parts = {
        "Class: " .. className,
        "Module: " .. module,
    }
    if path then
        parts[#parts+1] = "Source: " .. path
    end
    if baseClasses then
        parts[#parts+1] = "Extends: " .. baseClasses
    end
    parts[#parts+1] = ""
    parts[#parts+1] = "Properties:"

    for _, name in ipairs(propertyNames) do
        local property = properties[name]

        parts[#parts+1] = string.format("    %s %s: %s = %s", property.Visibility, name, property.Declaration, property.Value)
    end

    parts[#parts+1] = ""
    parts[#parts+1] = "Methods:"

    for _, name in ipairs(methodNames) do
        parts[#parts+1] = "    " .. name .. "()"
    end

    local text = table.concat(parts, "\n")

    if print_output ~= false then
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

--- Restricts a number to the supplied inclusive bounds.
--- @param value any Value to process.
--- @param low number Numeric bound.
--- @param high number Numeric bound.
--- @return number result
function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

--- Copies text to the system clipboard under X11 or Wayland.
--- @param value string|number|number Text or value to copy.
--- @param event ConkyMouseEvent|nil if set, a popup is displayed on the mouse position.
--- @return boolean success Whether the text was successfully copied.
function CopyToClipboard(value, event)
    if IsEmpty(value) then
        return false
    end

    local sessionType = os.getenv("XDG_SESSION_TYPE")

    if sessionType ~= "wayland" and sessionType ~= "x11" then
        Log("Can't copy to clickboard: unknown session type " .. sessionType)
        return false
    elseif sessionType == "wayland" and DependenciesResult.Available["wl-copy"] ~= true then
        Log("Can't copy to clickboard: wl-copy is not available")
        return false
    elseif sessionType == "x11" and DependenciesResult.Available["xclip"] ~= true then
        Log("Can't copy to clickboard: xclip is not available")
        return false
    end

    local command = sessionType == "wayland" and "wl-copy" or "xclip -selection clipboard -in"

    local pipe = io.popen(command, "w")
    if not pipe then
        return false
    end
    pipe:write(tostring(value))
    if pipe:close() == true then
        if event then
            Popup:new():Show(event.x, event.y, "Copied to clipboard", "success")
        end
        return true
    else
        if event then
            Popup:new():Show(event.x, event.y, "Failed to copy to clipboard", "error")
        end
        return false
    end
end
