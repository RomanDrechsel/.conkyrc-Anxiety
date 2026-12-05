---@class GPU_Nvidia
---@field LineGraph LineGraph|nil
---@
GPU_Nvidia = { LineGraph = nil }
GPU_Nvidia.__index = GPU_Nvidia

function GPU_Nvidia:new()
    local gpu = setmetatable({
        LineGraph = nil,
    }, self)

    gpu:_configureGraph()

    return gpu
end

function GPU_Nvidia:Display(cr, y)
    y = Draw:Header(cr, Locale.GraphicsCard, y)

    local yStart = y
    local values = ReadCli("LC_ALL=C nvidia-smi -i 0 --query-gpu=driver_version,name,utilization.gpu,memory.used,memory.total,fan.speed,power.draw,power.limit --format=csv,noheader,nounits")
    local fields = {}

    if values then
        for field in string.gmatch(values, "([^,]*)[,]?") do
            table.insert(fields, field:match("^%s*(.-)%s*$"))
        end
    end

    local temp = self:GetTemperature()
    local utilization = self:Utilization(fields)
    local memory = self:VRAM(fields)

    local cardName = Config.GPU.VideoCardName
    if type(cardName) ~= "string" or cardName == "" then
        cardName = fields[2]
    end
    if not cardName or cardName == "" then
        cardName = "Nvidia GPU"
    end

    -- card name
    Draw:Font(cr, Config.Text.Special)
    local _, nameY = Draw:LeftText(cr, cardName, y)

    -- driver version
    Draw:Font(cr, Config.Text.Info)
    local _, driverY = Draw:RightText(cr, fields[1] or Locale.NA, yStart)
    y = math.max(nameY, driverY or nameY) + 5

    -- line graph
    if utilization.Value ~= nil or memory.Percent ~= nil then
        if not self.LineGraph then
            self:_configureGraph()
        end

        if self.LineGraph then
            local data = {
                ["utilization"] = utilization.Value,
                ["memory"] = memory.Percent,
            }
            y = self.LineGraph:Draw(cr, Config.MarginX, y, data)
        end
    end

    local center_x_offset = conky_window.width * -0.1 -- 10% of windows width to the left

    -- GPU-Label
    Draw:Font(cr, Config.Text.Label)
    local _, y2 = Draw:LeftText(cr, Locale.GPU, y);

    -- GPU Temperature
    Draw:Font(cr, Config.Text.Info)
    local _, y3 = Draw:CenterText(cr, temp.GPU_Temperature_Str, y, center_x_offset)

    -- GPU Utilization
    Draw:Font(cr, Config.GPU.UtilizationFont)
    local _, y4 = Draw:RightText(cr, utilization.String, y, nil)

    y = math.max(y2, y3, y4)

    -- Memory Label
    Draw:Font(cr, Config.Text.Label)
    _, y2 = Draw:LeftText(cr, Locale.Memory, y);

    -- Memory Temperature
    Draw:Font(cr, Config.Text.Info)
    _, y3 = Draw:CenterText(cr, temp.VRAM_Temperature_Str, y, center_x_offset)

    -- Memory Utilization
    Draw:Font(cr, Config.GPU.MemoryFont)
    _, y4 = Draw:RightText(cr, memory.String, y, nil)

    y = math.max(y2, y3, y4)

    -- Fan
    y = Draw:Row(cr, y, Locale.Fan, Config.Text.Label, nil, nil, self:Fan(fields), Config.Text.Info --[[  ]])

    -- Power
    y = Draw:Row(cr, y, Locale.Power, Config.Text.Label, nil, nil, self:Power(fields), Config.Text.Info);

    return y
end

function GPU_Nvidia:Fan(fields)
    local speed = tonumber(fields[6])

    return speed and string.format("%.0f%%", speed)
        or Locale.NA
end

function GPU_Nvidia:Utilization(fields)
    local utilization = (fields[3] and tonumber(fields[3])) or nil
    return {
        Value = utilization,
        String = utilization and string.format("%.0f%%", utilization) or Locale.NA
    }
end

function GPU_Nvidia:VRAM(fields)
    local used = tonumber(fields[4])
    local maximum = tonumber(fields[5])

    -- Convert MiB to bytes.
    used = used and used * 1048576 or nil
    maximum = maximum and maximum * 1048576 or nil

    local result = {
        Used = used,
        Maximum = maximum,
        String = Locale.NA
    }

    if used ~= nil or maximum ~= nil then
        local usedText = used and FormatBytes(used) or Locale.NA
        local maximumText = maximum and FormatBytes(maximum) or Locale.NA
        result.String = usedText .. " / " .. maximumText
    end

    if used and maximum and maximum > 0 then
        result.Percent = used / maximum * 100
    end

    return result
end

function GPU_Nvidia:Power(fields)
    local current = tonumber(fields[7])
    local maximum = tonumber(fields[8])

    if current == nil then
        return Locale.NA
    end

    if maximum and maximum > 0 then
        local percent = current / maximum * 100
        return string.format("%.1f %s / %.1f %s (%.1f%%)", current, Locale.Watt, maximum, Locale.Watt, percent)
    end

    return string.format("%.1f %s", current, Locale.Watt)
end

function GPU_Nvidia:GetTemperature()
    local output = ReadCli("LC_ALL=C nvidia-smi -i 0 -q -d TEMPERATURE")

    local result = {
        GPU_Temperature_Str = Locale.NA,
        VRAM_Temperature_Str = Locale.NA,
    }
    if type(output) ~= "string" or IsEmpty(output) then
        return result
    end

    -- Read the first available temperature field.
    local function readTemperature(...)
        for i = 1, select("#", ...) do
            local name = select(i, ...)
            local pattern = name:gsub("(%W)", "%%%1")
            local value = tonumber(output:match(pattern .. "%s*:%s*([%+%-]?%d+%.?%d*)"))

            if value ~= nil then
                return value
            end
        end

        return nil
    end

    -- Current GPU temperatures.
    result.GPU_Temperature = readTemperature("GPU Current Temp")
    result.GPU_Temperature_Str = FormatTemperature(result.GPU_Temperature) or Locale.NA
    result.GPU_Hotspot = readTemperature("GPU Current Max Temp")

    -- Absolute GPU temperature thresholds.
    result.GPU_Max = readTemperature("GPU Max Operating Temp")
    result.GPU_Slowdown = readTemperature("GPU Slowdown Temp")
    result.GPU_Critical = readTemperature("GPU Shutdown Temp")
    result.GPU_Target = readTemperature("GPU Target Temperature Specification", "GPU Target Temperature")

    -- Current thermal margin.
    result.GPU_TLimit = readTemperature("GPU Current T.Limit Temp", "GPU T.Limit Temp")

    -- Relative GPU temperature thresholds.
    result.GPU_MaxTLimit = readTemperature("GPU Max Operating T.Limit Temp Specification", "GPU Max Operating T.Limit Temp")
    result.GPU_SlowdownTLimit = readTemperature("GPU Slowdown T.Limit Temp Specification", "GPU Slowdown T.Limit Temp")
    result.GPU_CriticalTLimit = readTemperature("GPU Shutdown T.Limit Temp Specification", "GPU Shutdown T.Limit Temp")

    -- Estimate absolute thresholds if only relative
    -- temperature limits are available.
    local reference = result.GPU_Hotspot or result.GPU_Temperature

    if reference and result.GPU_TLimit then
        local base = reference + result.GPU_TLimit

        local function estimate(threshold)
            if threshold == nil then
                return nil
            end

            return math.floor(base - threshold + 0.5)
        end

        result.GPU_Max = result.GPU_Max or estimate(result.GPU_MaxTLimit)
        result.GPU_Slowdown = result.GPU_Slowdown or estimate(result.GPU_SlowdownTLimit)
        result.GPU_Critical = result.GPU_Critical or estimate(result.GPU_CriticalTLimit)
    end

    -- Current VRAM temperature.
    result.VRAM_Temperature = readTemperature("Memory Current Temp")
    result.VRAM_Temperature_Str = FormatTemperature(result.VRAM_Temperature) or Locale.NA

    -- Absolute VRAM temperature threshold.
    result.VRAM_MaxTemperature = readTemperature("Memory Max Operating Temp")

    -- Relative VRAM temperature threshold.
    result.VRAM_MemoryMaxTLimit = readTemperature("Memory Max Operating T.Limit Temp Specification", "Memory Max Operating T.Limit Temp")

    return result
end

---@private
function GPU_Nvidia:_configureGraph()
    self.LineGraph = nil

    local graph = Config.LineGraph and Config.LineGraph.Graph
    if graph and graph.LineColor and (tonumber(graph.LineWidth) or 0) > 0 then
        self.LineGraph = LineGraph:new(Config.LineGraph, nil, 60)
        self.LineGraph.Lines = {
            ["utilization"] = TableMerge(graph, Config.GPU.LineGraph.Utilization),
            ["memory"] = TableMerge(graph, Config.GPU.LineGraph.Memory),
        }
    end
end

GPU_Nvidia = GPU_Nvidia:new()
