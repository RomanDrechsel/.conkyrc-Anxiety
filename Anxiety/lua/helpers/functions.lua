function Log(str)
    print(((Config and Config.LogPrefix) or "") .. VarDump(str))
end

function Trim(s)
    return tostring(s):match("^%s*(.-)%s*$")
end

function IsEmpty(string)
    return string == nil or string == ''
end

function InArray(tab, val)
    for _, value in ipairs(tab) do
        if value == val then
            return true
        end
    end

    return false
end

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

function SplitHexColor(color)
    if not IsHexColor(color) then
        return nil, nil, nil, nil
    end

    color = color:gsub("^#", "")
    local r = tonumber(color:sub(1, 2), 16) / 255
    local g = tonumber(color:sub(3, 4), 16) / 255
    local b = tonumber(color:sub(5, 6), 16) / 255
    local a = (tonumber(color:sub(7, 8), 16) or 255) / 255

    return r, g, b, a
end

function FormatBytes(bytes)
    if bytes then
        bytes = tonumber(Trim(bytes))
        if bytes > 1073741824 then
            return string.format("%.2f", bytes / 1073741824) .. " " .. Locale.GiB
        elseif bytes > 1048576 then
            return string.format("%.2f", bytes / 1048576) .. " " .. Locale.MiB
        elseif bytes > 1024 then
            return string.format("%.2f", bytes / 1024) .. " " .. Locale.KiB
        else
            return string.format("%.0f", bytes) .. " " .. Locale.Byte
        end
    end
    return Locale.NA
end

function HomePath()
    local home = os.getenv("HOME") or os.getenv("USERPROFILE")
    if home then
        return home .. "/"
    end
    return ""
end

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

function ShellQuote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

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

function DirExists(path)
    return os.execute("test -d " .. ShellQuote(path)) == true
end

function FileExists(path)
    return os.execute("test -f " .. ShellQuote(path)) == true
end

function FloatToNumber(number)
    number = tonumber(number)
    if number then
        return math.floor(number + 0.5)
    end
    return nil
end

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
function WriteToCacheFile(file, content)
    os.execute("mkdir -p '" .. cache_dir .. "'")

    local cache_file = io.open(cache_dir .. file, "w")
    if cache_file then
        cache_file:write(content)
        cache_file:close()
    end
end

function ReadFromCacheFile(file)
    local cache_file = io.open(cache_dir .. file, "r")
    if cache_file then
        local content = cache_file:read("*a")
        cache_file:close()
        return content
    end

    return nil
end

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

function TrimTextToWidth(cr, text, maxWidth, suffix)
    if not cr or not text or type(text) ~= 'string' or text == '' or not maxWidth or maxWidth <= 0 then
        return ""
    end

    suffix = suffix or "…"

    local extents = cairo_text_extents_t:create()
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

function VarDump(o)
    if type(o) == 'table' then
        local s = '{ '
        for k, v in pairs(o) do
            local key = k
            if type(key) ~= 'number' then
                key = '"' .. tostring(key) .. '"'
            end
            s = s .. '[' .. key .. '] = ' .. VarDump(v) .. ','
        end

        return s .. '} '
    else
        return tostring(o)
    end
end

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
