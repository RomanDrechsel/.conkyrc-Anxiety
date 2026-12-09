--- Contains schema generation and semantic validation rules for customizations.
---@class Rules
---@field theme CustomizationRules Theme-specific runtime validation rules.
---@field schema table Schema generation rules (serializable data only).
local Rules = {}

local edges = { "Top", "Right", "Bottom", "Left" }

--- Checks the supported hexadecimal color syntax.
---@param value any Candidate color value.
---@return boolean valid
local function isHexColor(value)
    if type(value) ~= "string" then
        return false
    end

    value = value:gsub("^#", "")
    return (#value == 6 or #value == 8) and value:match("^%x+$") ~= nil
end

--- Validates temperature profile colors and ranges.
---@param temperature table Temperature profile to validate.
---@param path string File path or schema property path.
---@return boolean valid
---@return string|nil error
local function validateTemperatureProfile(temperature, path)
    if type(temperature) ~= "table" then
        return false, path .. " must be a table"
    end

    for _, key in ipairs({ "DefaultColor", "InvalidColor" }) do
        if not isHexColor(temperature[key]) then
            return false, path .. "." .. key .. " must be a valid hex color"
        end
    end

    local colors = temperature.Colors

    if type(colors) ~= "table" then
        return false, path .. ".Colors must be an array"
    end

    -- Validate array indices.
    local count, highest = 0, 0

    for key in pairs(colors) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
            return false, path .. ".Colors must be an array"
        end

        count = count + 1
        highest = math.max(highest, key)
    end

    if count == 0 or count ~= highest then
        return false, path .. ".Colors must be a non-empty array without holes"
    end

    local ranges = {}

    for index, entry in ipairs(colors) do
        local entryPath = path .. ".Colors[" .. index .. "]"

        if type(entry) ~= "table" then
            return false, entryPath .. " must be a table"
        end

        local min = entry.Min
        local max = entry.Max

        -- Only the first range may have no lower bound.
        if min == nil then
            if index ~= 1 then
                return false, entryPath .. ".Min is required"
            end

            min = -math.huge
        elseif type(min) ~= "number" or not (min >= 0 and min <= 1) then
            return false, entryPath .. ".Min must be between 0 and 1"
        end

        -- Only the last range may have no upper bound.
        if max == nil then
            if index ~= count then
                return false, entryPath .. ".Max is required"
            end
            max = math.huge
        elseif type(max) ~= "number" or not (max >= 0 and max <= 1) then
            return false, entryPath .. ".Max must be between 0 and 1"
        end

        -- Validate range.
        if min >= max then
            return false, entryPath .. ": Min must be less than Max"
        end

        -- Validate color.
        if not isHexColor(entry.Color) then
            return false, entryPath .. ".Color must be a valid hex color"
        end

        -- Gaps are allowed; overlapping ranges are not.
        for previous, range in ipairs(ranges) do
            if min < range.Max and max > range.Min then
                return false, entryPath .. " overlaps with Colors[" .. previous .. "]"
            end
        end

        ranges[index] = {
            Min = min,
            Max = max
        }
    end

    return true
end

--- Checks semantic theme rules for backgrounds, borders and temperature profiles.
---@param theme table Customization data table.
---@return boolean valid
---@return string|nil error
local function validateTheme(theme)
    if type(theme) ~= "table" then
        return false, "Theme must be a table"
    end

    if theme.WindowBackgroundImage ~= nil
        and type(theme.WindowBackgroundImage) ~= "string" then
        return false, "Theme.WindowBackgroundImage must be a string"
    end

    if theme.WindowBackgroundColor ~= nil
        and not isHexColor(theme.WindowBackgroundColor) then
        return false, "Theme.WindowBackgroundColor must be a valid hex color"
    end

    local temperatures = theme.Temperature
    if temperatures ~= nil then
        if type(temperatures) ~= "table" then
            return false, "Theme.Temperature must be a table"
        end

        for name, profile in pairs(temperatures) do
            if type(name) ~= "string" then
                return false, "Theme.Temperature profile names must be strings"
            end

            local ok, err = validateTemperatureProfile(
                profile, "Theme.Temperature." .. name
            )

            if not ok then
                return false, err
            end
        end
    end

    local borders = theme.WindowBorder
    if borders == nil then
        return true
    end

    if type(borders) ~= "table" then
        return false, "Theme.WindowBorder must be a table"
    end

    for _, edge in ipairs(edges) do
        local border = borders[edge]
        local path = "Theme.WindowBorder." .. edge

        if border ~= nil then
            if type(border) ~= "table" then
                return false, path .. " must be a table"
            end

            local width = border.Width
            if width ~= nil and (type(width) ~= "number"
                    or width ~= width or width == math.huge
                    or width == -math.huge or width < 0) then
                return false, path .. ".Width must be a finite non-negative number"
            end

            -- A color is mandatory only for an enabled border.
            if width ~= nil and width > 0 and not isHexColor(border.Color) then
                return false, path .. ".Color must be a valid hex color when Width > 0"
            end
        end
    end

    return true
end

-- Schema generation rules. Keep this section serializable as JSON.
local borderSchema = {}
for _, edge in ipairs(edges) do
    borderSchema[edge .. "?"] = {
        Width = "number?",
        Color = "color?",
    }
end

Rules.schema = {
    theme = {
        -- String fields interpreted as hexadecimal colors.
        colorFields = {
            Background = true,
            Color = true,
            EmptyColor = true,
            EndColor = true,
            FontColor = true,
            LineColor = true,
            DefaultColor = true,
            InvalidColor = true,
        },
        colorParentPaths = {
            Colors = true,
        },
        -- A '*' matches exactly one path component.
        arrayItemSchemas = {
            ["Temperature.*.Colors"] = {
                Min = "number?",
                Max = "number?",
                Color = "color",
            },
        },
        -- A '?' on a type or field name permits nil.
        overrides = {
            WindowBackgroundImage = "string?",
            WindowBackgroundColor = "color?",
            ["BarGraph.Graph.Dot.Color"] = "color?",
            ["PieGraph.Graph.Dot.Color"] = "color?",
            ["WindowBorder?"] = borderSchema,
        },
    },
}

--- Derives legacy optional paths from schema declarations.
--- Kept for loaders that still use Rules.theme.optional.
---@param fields table Schema fields or dotted path overrides.
---@param parent string Parent property path.
---@param optional table<string, boolean> Resulting optional paths.
local function collectOptional(fields, parent, optional)
    for key, field in pairs(fields) do
        if key == "$array" then
            if type(field) == "table" then
                collectOptional(field, parent .. "[]", optional)
            elseif type(field) == "string" and field:sub(-1) == "?" then
                optional[parent .. "[]"] = true
            end
        else
            local optionalKey = key:sub(-1) == "?"
            local name = optionalKey and key:sub(1, -2) or key
            local path = parent .. "." .. name
            if optionalKey or (type(field) == "string" and field:sub(-1) == "?") then
                optional[path] = true
            end
            if type(field) == "table" then
                collectOptional(field, path, optional)
            end
        end
    end
end

local optional = {}
collectOptional(Rules.schema.theme.overrides, "Theme", optional)
for path, fields in pairs(Rules.schema.theme.arrayItemSchemas) do
    collectOptional(fields, "Theme." .. path .. "[]", optional)
end

Rules.theme = {
    optional = optional,
    validate = validateTheme
}

return Rules
