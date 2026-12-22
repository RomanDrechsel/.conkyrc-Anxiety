require("helpers.temperature")

--- Contains cached NVIDIA CLI values and thermal readings.
--- @class GPU_Nvidia_Data
--- @field Utilization string|nil GPU utilization percentage.
--- @field MemoryUsed string|nil Used MiB.
--- @field MemoryTotal string|nil Total MiB.
--- @field FanSpeed string|nil Fan speed percentage.
--- @field PowerDraw string|nil Power draw in watts.
--- @field PowerLimit string|nil Power limit in watts.
--- @field TemperatureCurrent number|nil Current GPU temperature in Celsius.
--- @field TemperatureMax number|nil Maximum operating temperature in Celsius.
--- @field TemperatureCritical number|nil Thermal slowdown threshold in Celsius.
--- @field VRAM_TemperatureCritical number|nil Memory critical temperature in Celsius.
--- @field VRAM_TemperatureCurrent number|nil Current VRAM temperature in Celsius.
--- @field VRAM_TemperatureMax number|nil Maximum VRAM temperature in Celsius.
--- @field DriverVersion string|nil Driver version.
--- @field CardName string|nil Device name.
--- @field UUID string|nil GPU UUID.

--- Monitors NVIDIA GPUs through nvidia-smi.
--- @class GPU_Nvidia
--- @field LineGraph LineGraph|nil Utilization history.
--- @field private _showHotspot boolean|nil Whether the displayed reading is the hottest GPU sensor.
--- @field private _gpuTemperature Temperature|nil Cached GPU temperature.
--- @field private _memoryTemperature Temperature|nil Cached VRAM temperature.
--- @field private _data GPU_Nvidia_Data Cached hardware readings.
--- @field private _timerStatic Timer Static information refresh timer.
GPU_Nvidia = { LineGraph = nil, _data = {} }
GPU_Nvidia.__index = GPU_Nvidia

--- Initializes the NVIDIA GPU measurements widget.
--- @return GPU_Nvidia instance
function GPU_Nvidia:new()
    local gpu = setmetatable({
        LineGraph = nil,
        _data = {},
        _timerStatic = Timer:new(60),
    }, GPU_Nvidia)

    gpu:_configureGraph()
    gpu:Update()
    return gpu
end

--- Refreshes current GPU measurements and scheduled hardware information.
--- @param cr cairo_t|nil
function GPU_Nvidia:Update(cr)
    local staticReady = self._timerStatic:Ready()
    local refreshStatic = staticReady or not self._data.UUID

    if not self:_readMeasurements(refreshStatic) then
        self._gpuTemperature = nil
        self._memoryTemperature = nil
        return
    end

    self:_readTemperatureDetails()
    self:_updateTemperatures()
end

--- Draws the NVIDIA GPU measurements widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function GPU_Nvidia:Display(cr, y)
    y = Draw:Header(cr, Locale.GraphicsCard, y)
    local yStart = y
    local utilization = self:_formatUtilization()
    local memory = self:_formatVRAM()

    local cardName = Config.GPU.VideoCardName
    if not cardName or cardName == "" then
        if self._data.CardName then
            cardName = self._data.CardName
        else
            cardName = "Nvidia GPU"
        end
    end

    -- card name
    Draw:Font(cr, Config.Text.Special)
    local _, nameY = Draw:LeftText(cr, cardName, y)

    -- driver version
    Draw:Font(cr, Config.Text.Info)
    local _, driverY = Draw:RightText(cr, self._data.DriverVersion or Locale.NA, yStart)
    y = math.max(nameY, driverY or nameY) + 5

    -- line graph
    if self.LineGraph and (utilization.Value ~= nil or memory.Percent ~= nil) then
        local data = { utilization = utilization.Value, memory = memory.Percent }
        for key in pairs(data) do
            if not self.LineGraph.Lines[key] then data[key] = nil end
        end
        y = self.LineGraph:Draw(cr, Config.MarginX, y, data)
    end

    local centerOffset = conky_window.width * -0.1
    --- Draws a label, temperature and measurement, advancing the enclosing Y position.
    --- @param label string|nil Text to display.
    --- @param temperature Temperature|nil Temperature indicator.
    --- @param measurement string Text to display.
    --- @param measurementFont FontStyle|nil Font style; nil leaves the current font unchanged.
    local function drawMeasurementRow(label, temperature, measurement, measurementFont)
        Draw:Font(cr, Config.Text.Label)
        local _, y2 = Draw:LeftText(cr, label, y)
        Draw:Font(cr, Config.Text.Info)
        local y3
        if temperature then
            y3 = select(2, temperature:CenterDraw(cr, y, centerOffset))
        else
            y3 = select(2, Draw:CenterText(cr, Locale.NA, y, centerOffset))
        end
        Draw:Font(cr, measurementFont or Config.Text.Info)
        local _, y4 = Draw:RightText(cr, measurement, y)
        y = math.max(y2, y3, y4)
    end

    drawMeasurementRow(self._showHotspot and (Locale.GPU .. " (Hotspot)") or Locale.GPU, self._gpuTemperature, utilization.String, Config.GPU.UtilizationFont)
    drawMeasurementRow(Locale.Memory, self._memoryTemperature, memory.String, Config.GPU.MemoryFont)
    y = Draw:Row(cr, y, Locale.Fan, Config.Text.Label, nil, nil, self:_formatFan(), Config.Text.Info)
    y = Draw:Row(cr, y, Locale.Power, Config.Text.Label, nil, nil, self:_formatPower(), Config.Text.Info)
    return y
end

--- Formats the available GPU fan measurement.
--- @private
--- @return string text
function GPU_Nvidia:_formatFan()
    local speed = tonumber(self._data.FanSpeed)
    return speed and FormatPercentage(speed, Config.GPU.FanSpeedPrecision or 0) or Locale.NA
end

--- Returns the GPU utilization and its formatted percentage.
--- @private
--- @return GPU_UtilizationInfo utilization
function GPU_Nvidia:_formatUtilization()
    local utilization = tonumber(self._data.Utilization)
    return {
        Value = utilization,
        String = utilization and FormatPercentage(utilization, Config.GPU.UtilizationPrecision or 1),
    }
end

--- Returns byte counts, utilization percentage and formatted VRAM usage.
--- @private
--- @return GPU_MemoryInfo memory
function GPU_Nvidia:_formatVRAM()
    local used = tonumber(self._data.MemoryUsed)
    local maximum = tonumber(self._data.MemoryTotal)

    -- Convert MiB to bytes.
    used = used and used * 1048576 or nil
    maximum = maximum and maximum * 1048576 or nil

    local result = {
        Used = used,
        Maximum = maximum,
        String = Locale.NA,
    }

    if used ~= nil or maximum ~= nil then
        local usedText = used and FormatBytes(used, Config.GPU.MemoryUsagePrecision) or Locale.NA
        local maximumText = maximum and FormatBytes(maximum, Config.GPU.MemoryUsagePrecision) or Locale.NA
        result.String = usedText .. " / " .. maximumText
    end

    if used and maximum and maximum > 0 then
        result.Percent = used / maximum * 100
    end

    return result
end

--- Formats GPU power draw, limit and percentage when available.
--- @private
--- @return string text
function GPU_Nvidia:_formatPower()
    local current = tonumber(self._data.PowerDraw)
    local maximum = tonumber(self._data.PowerLimit)

    if current == nil then
        return Locale.NA
    end

    if maximum and maximum > 0 then
        local percent = current / maximum * 100
        return string.format("%s / %s (%s)", FormatWatts(current, Config.GPU.PowerConsumptionPrecision or 1), FormatWatts(maximum, Config.GPU.PowerConsumptionPrecision or 1), FormatPercentage(percent, Config.GPU.PowerConsumptionPercentagePrecision or 1))
    end

    return FormatWatts(current, Config.GPU.PowerConsumptionPrecision or 1)
end

--- Builds indicators from the cached absolute temperature limits.
--- @private
function GPU_Nvidia:_updateTemperatures()
    local profile = Config.GPU and Config.GPU.TemperatureColors
    local maximum = self._data.TemperatureMax or (self._data.TemperatureCritical and self._data.TemperatureCritical - 5) or 85
    local critical = self._data.TemperatureCritical or math.max(maximum, 95)
    self._gpuTemperature = Temperature:new(self._data.TemperatureCurrent, Config.Text.Info, maximum, nil, profile, Config.GPU.MemoryTemperaturePrecision, nil, critical)
    maximum = self._data.VRAM_TemperatureMax or (self._data.VRAM_TemperatureCritical and self._data.VRAM_TemperatureCritical - 5) or 90
    critical = self._data.VRAM_TemperatureCritical or math.max(maximum, 100)
    self._memoryTemperature = Temperature:new(self._data.VRAM_TemperatureCurrent, Config.Text.Info, maximum, nil, profile, Config.GPU.MemoryTemperaturePrecision, nil, critical)
end

--- Creates the utilization and VRAM graph when enabled.
--- @private
function GPU_Nvidia:_configureGraph()
    self.LineGraph = nil

    local graph = Config.LineGraph and Config.LineGraph.Graph
    if graph and graph.LineColor and (tonumber(graph.LineWidth) or 0) > 0 then
        local styles = Config.GPU.LineGraph or {}
        local lines = {}
        for key, style in pairs({ utilization = styles.Utilization, memory = styles.Memory }) do
            if style.LineColor and (style.LineWidth or 0) > 0 then lines[key] = style end
        end
        if next(lines) then
            self.LineGraph = LineGraph:new(Config.LineGraph, nil, 60)
            self.LineGraph.Lines = lines
            self.LineGraph.CompleteSeriesStyles = true
        end
    end
end

--- Queries nvidia-smi and updates dynamic and optionally static cached measurements.
--- @private
--- @param refreshStatic boolean Whether to include static GPU properties in the query.
--- @return boolean success
function GPU_Nvidia:_readMeasurements(refreshStatic)
    local dynamic_values = "utilization.gpu,memory.used,fan.speed,power.draw,power.limit,temperature.gpu"
    local static_values = "driver_version,name,memory.total,uuid"

    local query = refreshStatic and (dynamic_values .. "," .. static_values) or dynamic_values
    local output = ReadCli("LC_ALL=C nvidia-smi -i 0 --query-gpu=" .. query .. " --format=csv,noheader,nounits 2>/dev/null")
    local fields = {}

    if type(output) == "string" and output ~= "" then
        for field in (output .. ","):gmatch("(.-),") do
            fields[#fields+1] = field:match("^%s*(.-)%s*$")
        end
    end

    if #fields ~= (refreshStatic and 10 or 6) then
        self._data = {}
        return false
    end

    if refreshStatic and self._data.UUID and self._data.UUID ~= fields[10] then
        self:_configureGraph()
    end

    self._data = TableMerge(self._data, {
        Utilization = fields[1],
        MemoryUsed = fields[2],
        FanSpeed = fields[3],
        PowerDraw = fields[4],
        PowerLimit = fields[5],
        TemperatureCurrent = tonumber(fields[6]),
    })

    self._data.TemperatureCurrent = tonumber(fields[6])

    if refreshStatic then
        self._data.DriverVersion = fields[7] or self._data.DriverVersion or Locale.NA
        self._data.CardName = fields[8] or self._data.CardName or Locale.NA
        self._data.MemoryTotal = fields[9] or self._data.MemoryTotal or Locale.NA
        self._data.UUID = fields[10] or self._data.UUID or Locale.NA
    end
    return true
end

--- Reads detailed thermal measurements and available temperature limits from nvidia-smi.
--- @private
function GPU_Nvidia:_readTemperatureDetails()
    self._showHotspot = false
    self._data.TemperatureMax = nil
    self._data.TemperatureCritical = nil
    self._data.VRAM_TemperatureCurrent = nil
    self._data.VRAM_TemperatureMax = nil
    self._data.VRAM_TemperatureCritical = nil
    local output = ReadCli("LC_ALL=C nvidia-smi -i 0 -q -d TEMPERATURE 2>/dev/null")

    if type(output) ~= "string" or IsEmpty(output) then
        return
    end

    -- Read the first available temperature field.
    --- Returns the first numeric value matching one of the requested temperature labels.
    --- @param ... string Alternative nvidia-smi temperature labels.
    --- @return number|nil temperature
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
    self._data.TemperatureCurrent = readTemperature("GPU Current Temp") or self._data.TemperatureCurrent
    local hotspot = readTemperature("GPU Current Max Temp")

    -- Absolute GPU temperature thresholds.
    local max = readTemperature("GPU Max Operating Temp")
    local critical = readTemperature("GPU Slowdown Temp", "GPU Shutdown Temp")

    -- Current thermal margin.
    local TLimit = readTemperature("GPU Current T.Limit Temp", "GPU T.Limit Temp")
    local MaxTLimit = readTemperature("GPU Max Operating T.Limit Temp Specification", "GPU Max Operating T.Limit Temp")

    -- Estimate absolute thresholds if only relative
    -- temperature limits are available.
    local reference = hotspot or self._data.TemperatureCurrent

    if reference and TLimit then
        if hotspot and (not max or not critical) then
            self._data.TemperatureCurrent = hotspot
            self._showHotspot = true
        end
        local base = reference + TLimit

        --- Estimates an absolute temperature limit from a relative thermal margin.
        --- @param threshold number|nil Relative thermal threshold.
        --- @return number|nil temperature
        local function estimate(threshold)
            if threshold == nil then
                return nil
            end

            return math.floor(base - threshold + 0.5)
        end

        max = max or estimate(MaxTLimit)
        critical = critical or estimate(readTemperature("GPU Slowdown T.Limit Temp Specification", "GPU Slowdown T.Limit Temp", "GPU Shutdown T.Limit Temp Specification", "GPU Shutdown T.Limit Temp"))
    end

    local function validLimit(value)
        if value and value > 0 and value <= 250 then
            return value
        end
        return nil
    end

    self._data.TemperatureMax = validLimit(max)
    self._data.TemperatureCritical = validLimit(critical)
    -- Current VRAM temperature.
    self._data.VRAM_TemperatureCurrent = readTemperature("Memory Current Temp")

    -- Absolute VRAM temperature threshold.
    self._data.VRAM_TemperatureMax = validLimit(readTemperature("Memory Max Operating Temp"))
    self._data.VRAM_TemperatureCritical = validLimit(readTemperature("Memory Slowdown Temp", "Memory Shutdown Temp"))
end

GPU_Nvidia = GPU_Nvidia:new()

return GPU_Nvidia
