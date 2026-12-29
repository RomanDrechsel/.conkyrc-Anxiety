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

--- Validates a state-based temperature color profile.
--- @param temperature table
--- @param path string
--- @return boolean valid
--- @return string|nil error
local function validateTemperatureProfile(temperature, path)
    if type(temperature) ~= "table" then
        return false, path .. " must be a table"
    end

    for _, key in ipairs({
        "NilColor",
        "DefaultColor",
        "InvalidColor",
        "NormalColor",
        "WarningColor",
        "HighColor",
        "CriticalColor",
    }) do
        if not isHexColor(temperature[key]) then
            return false, path .. "." .. key .. " must be a valid hex color"
        end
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
        for _, definition in ipairs(require("loader.widget_definitions").Widgets) do
            if definition.ConfigName ~= "Clock" then
                local settings = config[definition.ConfigName]
                if not settings or settings.Enabled ~= false then
                    return false, "Theme.Text is required by enabled widget " .. definition.ConfigName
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
    B = "integer?",
    KiB = "integer?",
    MiB = "integer?",
    GiB = "integer?",
    TiB = "integer?",
    PiB = "integer?",
}
local dataSizePrecisionUnion = { ["$union"] = { dataSizePrecisionConfig, "integer" } }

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
        -- Optional inferred fields retain their original nested schemas.
        optionalPaths = {
            Clock = true,
            ["Clock.TimeFont"] = true,
            ["Clock.DateFont"] = true,
            ["Clock.Padding"] = true,
            ["Clock.MarginTop"] = true,
            ["Clock.MarginBottom"] = true,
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
            Disk = true,
            ["Disk.TemperatureColors"] = true,
            CPU = true,
            ["CPU.TemperatureColors"] = true,
            ["CPU.Cores"] = true,
            ["CPU.Cores.Background"] = true,
            ["CPU.Cores.Gap"] = true,
            NetworkLineGraph = true,
            ["NetworkLineGraph.Download"] = true,
            ["NetworkLineGraph.Upload"] = true,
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

-- Config rules mirror the LuaLS declarations in default_config.lua.
-- Explicit overrides also describe optional values whose defaults are nil.
Rules.schema.config = {
    optionalPaths = {
        ["RAM.MemoryUsagePrecisions"] = true,
        ["Disk.Partitions"] = true,
        ["Disk.PartitionUsagePrecision"] = true,
        ["Processes.MemoryPrecisions"] = true,
        ["Network.SpeedPrecision"] = true,
        ["Network.TrafficPrecision"] = true,
        ["GPU.MemoryUsagePrecision"] = true,
    },
    overrides = {
        ["LogPrefix"] = "string?",
        ["Language"] = "string",
        ["Theme"] = "string",
        ["Clock.Enabled"] = "boolean?",
        ["System.Enabled"] = "boolean?",
        ["CPU.Enabled"] = "boolean?",
        ["CPU.CoreUsageDecimals"] = "integer?",
        ["CPU.TotalUsageDecimals"] = "integer?",
        ["CPU.TemperatureDecimals"] = "integer?",
        ["CPU.UseConkyNative"] = "boolean?",
        ["RAM.Enabled"] = "boolean?",
        ["RAM.MemoryUsagePrecisions"] = dataSizePrecisionUnion,
        ["RAM.MemoryPercentagePrecision"] = "integer?",
        ["Disk.Enabled"] = "boolean?",
        ["Disk.Partitions"] = { ["$array"] = "string" },
        ["Disk.ShowTemperature"] = "boolean?",
        ["Disk.ShowModel"] = "boolean?",
        ["Disk.ShowType"] = "boolean?",
        ["Disk.PartitionUsagePrecision"] = dataSizePrecisionUnion,
        ["Disk.PartitionUsagePercentPrecisions"] = "integer?",
        ["Disk.TemperaturePrecision"] = "integer?",
        ["Disk.UsageUpdateInterval"] = "integer?",
        ["Disk.TemperatureUpdateInterval"] = "integer?",
        ["Disk.DeviceUpdateInterval"] = "integer?",
        ["Disk.FallbackMaxHDD"] = "number?",
        ["Disk.FallbackCriticalHDD"] = "number?",
        ["Disk.FallbackMaxSSD"] = "number?",
        ["Disk.FallbackCriticalSSD"] = "number?",
        ["Disk.FallbackMaxNVMe"] = "number?",
        ["Disk.FallbackCriticalNVMe"] = "number?",
        ["Disk.TemperatureWarningMargin"] = "number?",
        ["Processes.Enabled"] = "boolean?",
        ["Processes.UseConkyNative"] = "boolean?",
        ["Processes.NormalizeCPUUsage"] = "boolean?",
        ["Processes.UpdateInterval"] = "integer?",
        ["Processes.MaxProcesses"] = "integer?",
        ["Processes.SortBy"] = "string?",
        ["Processes.Descending"] = "boolean?",
        ["Processes.TrimPaths"] = "boolean?",
        ["Processes.CPUPrecisions"] = "integer?",
        ["Processes.MemoryPrecisions"] = dataSizePrecisionUnion,
        ["Network.Enabled"] = "boolean?",
        ["Network.Interface"] = "string?",
        ["Network.DownloadMaxBytesPerSecond"] = "integer?",
        ["Network.UploadMaxBytesPerSecond"] = "integer?",
        ["Network.SpeedPrecision"] = dataSizePrecisionUnion,
        ["Network.TrafficPrecision"] = dataSizePrecisionUnion,
        ["GPU.Enabled"] = "boolean?",
        ["GPU.UtilizationPrecision"] = "integer?",
        ["GPU.MemoryUsagePrecision"] = dataSizePrecisionUnion,
        ["GPU.MemoryTemperaturePrecision"] = "integer?",
        ["GPU.PowerConsumptionPrecision"] = "integer?",
        ["GPU.PowerConsumptionPercentagePrecision"] = "integer?",
        ["GPU.FanSpeedPrecision"] = "integer?",
        ["GPU.Driver"] = "string?",
        ["GPU.VideoCardNameOverride"] = "string?",
        ["GPU.AMDGPUAddress"] = "string?",
        ["TemperatureUnit"] = "string?",
        ["DataSizePrecision"] = dataSizePrecisionConfig,
    },
}

-- Preserve existing theme bands and allow explicit thermal state colors.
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

--- Validates semantic constraints that cannot be expressed as simple schema types.
Rules.config = {
    validate = function(config)
        if config.TemperatureUnit ~= nil and config.TemperatureUnit ~= "C" and config.TemperatureUnit ~= "F" and config.TemperatureUnit ~= "K" then
            return false, "Config.TemperatureUnit: expected C, F or K"
        end

        local gpu = config.GPU
        if gpu and gpu.Enabled ~= false and gpu.Driver ~= nil and gpu.Driver ~= "nvidia" and gpu.Driver ~= "amd" then
            return false, "Config.GPU.Driver: expected nvidia or amd"
        end

        -- Validate precision fields consistently, including scalar and per-unit forms.
        local function validatePrecision(value, path)
            if value == nil then
                return true
            end
            if type(value) == "table" then
                for _, unit in ipairs({ "B", "KiB", "MiB", "GiB", "TiB", "PiB" }) do
                    local ok, err = validatePrecision(value[unit], path .. "." .. unit)
                    if not ok then
                        return false, err
                    end
                end
                return true
            end
            if type(value) ~= "number" or value ~= value or value < 0 or value > 20 or value % 1 ~= 0 then
                return false, path .. ": expected an integer from 0 to 20"
            end
            return true
        end

        local ok, err = validatePrecision(config.DataSizePrecision, "Config.DataSizePrecision")
        if not ok then
            return false, err
        end
        local precisionFields = {
            CPU = { "CoreUsageDecimals", "TotalUsageDecimals", "TemperatureDecimals" },
            RAM = { "MemoryUsagePrecisions", "MemoryPercentagePrecision" },
            Disk = { "PartitionUsagePrecision", "PartitionUsagePercentPrecisions", "TemperaturePrecision" },
            Processes = { "CPUPrecisions", "MemoryPrecisions" },
            Network = { "SpeedPrecision", "TrafficPrecision" },
            GPU = { "UtilizationPrecision", "MemoryUsagePrecision", "MemoryTemperaturePrecision", "PowerConsumptionPrecision", "PowerConsumptionPercentagePrecision", "FanSpeedPrecision" },
        }
        for group, names in pairs(precisionFields) do
            for _, name in ipairs(names) do
                ok, err = validatePrecision(config[group] and config[group][name], "Config." .. group .. "." .. name)
                if not ok then
                    return false, err
                end
            end
        end

        local positiveFields = {
            Disk = { "UsageUpdateInterval", "TemperatureUpdateInterval", "DeviceUpdateInterval" },
            Processes = { "UpdateInterval", "MaxProcesses" },
            Network = { "DownloadMaxBytesPerSecond", "UploadMaxBytesPerSecond" },
        }
        for group, names in pairs(positiveFields) do
            for _, name in ipairs(names) do
                local value = config[group] and config[group][name]
                if value ~= nil and (type(value) ~= "number" or value ~= value or value == math.huge or value < 1 or value % 1 ~= 0) then
                    return false, "Config." .. group .. "." .. name .. ": expected a positive integer"
                end
            end
        end

        local disk = config.Disk
        if disk then
            if disk.TemperatureWarningMargin ~= nil and (type(disk.TemperatureWarningMargin) ~= "number" or disk.TemperatureWarningMargin ~= disk.TemperatureWarningMargin or disk.TemperatureWarningMargin <= 0 or disk.TemperatureWarningMargin > 150) then
                return false, "Config.Disk.TemperatureWarningMargin: expected a positive Celsius difference up to 150"
            end
            for _, kind in ipairs({ "HDD", "SSD", "NVMe" }) do
                local maxKey = "FallbackMax" .. kind
                local criticalKey = "FallbackCritical" .. kind
                for _, key in ipairs({ maxKey, criticalKey }) do
                    local value = disk[key]
                    if value ~= nil and (type(value) ~= "number" or value ~= value or value <= 0 or value > 150) then
                        return false, "Config.Disk." .. key .. ": expected a positive Celsius temperature up to 150"
                    end
                end
                local defaults = { HDD = { 55, 60 }, SSD = { 70, 80 }, NVMe = { 75, 85 } }
                if (disk[maxKey] or defaults[kind][1]) > (disk[criticalKey] or defaults[kind][2]) then
                    return false, "Config.Disk." .. maxKey .. ": must not exceed " .. criticalKey
                end
            end
        end
        return true
    end,
}

Rules.theme = { validate = validateTheme }

return Rules
