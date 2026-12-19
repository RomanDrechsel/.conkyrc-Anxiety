--- Contains schema generation and semantic validation rules for customizations.
--- @class Rules
--- @field theme CustomizationRules Theme-specific runtime validation rules.
--- @field schema table Schema generation rules (serializable data only).
--- @field config CustomizationRules Configuration semantic rules.
local Rules = {}

local edges = { "Top", "Right", "Bottom", "Left" }

--- Checks the supported hexadecimal color syntax.
--- @param value any Candidate color value.
--- @return boolean valid
local function isHexColor(value)
    if type(value) ~= "string" then
        return false
    end

    value = value:gsub("^#", "")
    return (#value == 6 or #value == 8) and value:match("^%x+$") ~= nil
end

--- Validates temperature profile colors and ranges.
--- @param temperature table Temperature profile to validate.
--- @param path string File path or schema property path.
--- @return boolean valid
--- @return string|nil error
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
            Max = max,
        }
    end

    return true
end

--- Checks semantic theme rules for backgrounds, borders and temperature profiles.
--- @param theme table Customization data table.
--- @return boolean valid
--- @return string|nil error
local function validateTheme(theme, config)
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

    -- Shared text styles are needed only by enabled non-clock widgets.
    if config and theme.Text == nil then
        for _, definition in ipairs(require("loader.widget_definitions")) do
            if definition.Name ~= "Clock" then
                local settings = config[definition.Name]
                if not settings or settings.Enabled ~= false then
                    return false, "Theme.Text is required by enabled widget " .. definition.Name
                end
            end
        end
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

            -- A missing color disables this edge; a supplied color must be valid.
            if border.Color ~= nil and not isHexColor(border.Color) then
                return false, path .. ".Color must be a valid hex color"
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

local dataSizePrecisionConfig = {
    B = "number?",
    KiB = "number?",
    MiB = "number?",
    GiB = "number?",
    TiB = "number?",
    PiB = "number?",
}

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
        -- Optional inferred fields retain their original nested schemas.
        optionalPaths = {
            Clock = true,
            Date = true,
            Header = true,
            Text = true,
            ["Header.Text"] = true,
            ["Header.Line"] = true,
            ["Header.Line.Color"] = true,
            ["Header.Line.Width"] = true,
            LineGraph = true,
            PieGraph = true,
            BarGraph = true,
            ["LineGraph.Graph"] = true,
            ["PieGraph.Graph"] = true,
            ["BarGraph.Graph"] = true,
            ["LineGraph.Graph.LineColor"] = true,
            ["LineGraph.Graph.LineWidth"] = true,
            ["PieGraph.Graph.StartColor"] = true,
            ["BarGraph.Graph.StartColor"] = true,
            ["LineGraph.Graph.Background"] = true,
            ["PieGraph.Graph.Label"] = true,
            ["PieGraph.Graph.ValueFont"] = true,
            ["PieGraph.Graph.EmptyColor"] = true,
            ["LineGraph.Gradient"] = true,
            ["LineGraph.ShowLastPoint"] = true,
            ["LineGraph.HistoryCount"] = true,
            ["LineGraph.DefaultHeight"] = true,
            ["PieGraph.DefaultSize"] = true,
            ["PieGraph.PaddingPercent"] = true,
            ["PieGraph.Graph.BarWidthPercent"] = true,
            ["PieGraph.Graph.StartAngle"] = true,
            GPU = true,
            ["GPU.LineGraph"] = true,
            ["GPU.LineGraph.Utilization"] = true,
            ["GPU.LineGraph.Memory"] = true,
            ["GPU.UtilizationFont"] = true,
            ["GPU.MemoryFont"] = true,
            NetworkLineGraph = true,
            ["NetworkLineGraph.Download"] = true,
            ["NetworkLineGraph.Upload"] = true,
            Temperature = true,
            ["Temperature.CPU"] = true,
            ["Temperature.GPU"] = true,
            ["Temperature.Disk"] = true,
            Colors = true,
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

-- The config schema is generated from default_config.lua, not from Python constants.
Rules.schema.config = {
    optionalPaths = {
        LogPrefix = true,
        TemperatureUnit = true,
        TemperatureDecimals = true,
        ["Disk.Partitions"] = true,
        ["Network.Interface"] = true,
        ["Network.DownloadMaxBytesPerSecond"] = true,
        ["Network.UploadMaxBytesPerSecond"] = true,
        ["GPU.Driver"] = true,
        ["GPU.UtilizationPrecision"] = true,
        ["GPU.MemoryUsagePrecision"] = true,
        ["Disk.ShowTemperature"] = true,
        ["Disk.ShowModel"] = true,
        ["Disk.ShowType"] = true,
        ["Disk.PartitionUsagePrecision"] = true,
        ["Disk.UsageUpdateInterval"] = true,
        ["Disk.TemperatureUpdateInterval"] = true,
        ["Disk.DeviceUpdateInterval"] = true,
        ["Processes.MemoryPrecisions"] = true,
        ["Network.SpeedPrecision"] = true,
        ["Network.TrafficPrecision"] = true,
        CPU = true,
        ["CPU.UseConkyNative"] = true,
    },
    overrides = {
        AMDGPUAddress = "string?",
        ["GPU.VideoCardName"] = "string?",
        ["GPU.MemoryUsagePrecision"] = dataSizePrecisionConfig,
        ["Processes.MemoryPrecisions"] = dataSizePrecisionConfig,
        ["Disk.PartitionUsagePrecision"] = dataSizePrecisionConfig,
        ["Network.SpeedPrecision"] = dataSizePrecisionConfig,
        ["Network.TrafficPrecision"] = dataSizePrecisionConfig,
        ["CPU.PartitionUsagePercentPrecisions"] = "boolean?",
    },
}
for _, definition in ipairs(require("loader.widget_definitions")) do
    Rules.schema.config.optionalPaths[definition.Name .. ".Enabled"] = true
end
for _, graph in ipairs({ "LineGraph", "PieGraph", "BarGraph" }) do
    local paths = Rules.schema.theme.optionalPaths
    for _, field in ipairs({ "Background", "Border", "Grid", "Graph.Scale" }) do
        paths[graph .. "." .. field] = true
    end
    for _, field in ipairs({ "Border.Color", "Border.LineWidth", "Grid.Color", "Grid.LineWidth", "Grid.PartsX" }) do
        paths[graph .. "." .. field] = true
    end
end
Rules.schema.theme.optionalPaths["LineGraph.Grid.PartsY"] = true
for _, graph in ipairs({ "PieGraph", "BarGraph" }) do
    for _, field in ipairs({ "Graph.Dot", "Graph.Dot.Enabled", "Graph.Dot.RadiusFactor", "Graph.EndColor" }) do
        Rules.schema.theme.optionalPaths[graph .. "." .. field] = true
    end
end
for _, graph in ipairs({ "LineGraph", "BarGraph" }) do
    Rules.schema.theme.optionalPaths[graph .. ".Radius"] = true
end
Rules.schema.theme.optionalPaths["BarGraph.DefaultHeight"] = true
for _, group in ipairs({ "GPU.LineGraph.Utilization", "GPU.LineGraph.Memory", "NetworkLineGraph.Download", "NetworkLineGraph.Upload" }) do
    for _, field in ipairs({ "Background", "LineColor", "LineWidth" }) do
        Rules.schema.theme.optionalPaths[group .. "." .. field] = true
    end
end
Rules.schema.theme.optionalPaths["GPU.LineGraph.Utilization.Scale"] = true
Rules.schema.theme.optionalPaths["GPU.LineGraph.Memory.Scale"] = true
Rules.schema.theme.optionalPaths["NetworkLineGraph.Download.Text"] = true
Rules.schema.theme.optionalPaths["NetworkLineGraph.Upload.Text"] = true
for _, name in ipairs({ "Blue", "Cyan", "GridLine", "Muted", "Text", "Violet" }) do
    Rules.schema.theme.optionalPaths["Colors." .. name] = true
end

Rules.config = {
    validate = function(config)
        local gpu = config.GPU
        if gpu and gpu.Enabled ~= false and gpu.Driver and gpu.Driver ~= "nvidia" and gpu.Driver ~= "amd" then
            return false, "Config.GPU.Driver: expected nvidia or amd"
        end
        local disk = config.Disk
        if disk then
            for _, key in ipairs({ "UsageUpdateInterval", "TemperatureUpdateInterval", "DeviceUpdateInterval" }) do
                local value = disk[key]
                if value ~= nil and (type(value) ~= "number" or value ~= value
                        or value == math.huge or value < 1 or value % 1 ~= 0) then
                    return false, "Config.Disk." .. key .. ": expected a positive integer in seconds"
                end
            end
            for _, key in ipairs({ "FallbackMaxHDD", "FallbackMaxSSD" }) do
                local value = disk[key]
                if value ~= nil and (type(value) ~= "number" or value ~= value
                        or value == math.huge or value <= 0) then
                    return false, "Config.Disk." .. key .. ": expected a positive finite Celsius temperature"
                end
            end
        end
        return true
    end,
}

Rules.theme = { validate = validateTheme }

return Rules
