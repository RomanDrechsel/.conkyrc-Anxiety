require("helpers.temperature")

--- Contains cached NVIDIA CLI values.
--- @class GPU_Nvidia_Data
--- @field Utilization string|nil GPU utilization percentage.
--- @field MemoryUsed string|nil Used MiB.
--- @field MemoryTotal string|nil Total MiB.
--- @field FanSpeed string|nil Fan speed percentage.
--- @field PowerDraw string|nil Power draw in watts.
--- @field PowerLimit string|nil Power limit in watts.
--- @field DriverVersion string|nil Driver version.
--- @field CardName string|nil Device name.
--- @field UUID string|nil GPU UUID.

--- Monitors NVIDIA GPUs through nvidia-smi.
--- @class GPU_Nvidia : IWidget
--- @field private _graphLine LineGraph|nil Utilization history.
--- @field private _showHotspot boolean|nil Whether the displayed reading is the hottest GPU sensor.
--- @field private _gpuTemperature Temperature|nil Cached GPU temperature.
--- @field private _memoryTemperature Temperature|nil Cached VRAM temperature.
--- @field private _data GPU_Nvidia_Data Cached hardware readings.
--- @field private _timerStatic Timer Static information refresh timer.
GPU_Nvidia = {}
GPU_Nvidia.__index = GPU_Nvidia

--- Initializes the NVIDIA GPU measurements widget.
--- @return GPU_Nvidia instance
function GPU_Nvidia:new()
    local gpu = setmetatable({
        _graphLine = nil,
        _showHotspot = nil,
        _gpuTemperature = nil,
        _memoryTemperature = nil,
        _data = {},
        _timerStatic = Timer:new(60),
    }, self)

    gpu:_configureLineGraph()
    return gpu
end

--- Refreshes current GPU measurements and scheduled hardware information.
function GPU_Nvidia:Update()
    local staticReady = self._timerStatic:Ready()
    local refreshStatic = staticReady or not self._data.UUID

    local success, current = self:_readMeasurements(refreshStatic)

    if not success then
        self._showHotspot = false
        self._gpuTemperature = nil
        self._memoryTemperature = nil
        return
    end

    self:_readTemperatureDetails(current)
end

--- Draws the NVIDIA GPU measurements widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function GPU_Nvidia:Display(cr, y)
    y = Draw:Header(cr, Locale.GPUWidget_Nvidia, y)
    local yStart = y
    local utilization = self:_formatUtilization()
    local memory = self:_formatVRAM()

    local cardName = Config.GPU.VideoCardNameOverride
    if not cardName or cardName == "" then
        if self._data.CardName then
            cardName = self._data.CardName
        else
            cardName = "Nvidia GPU"
        end
    end

    -- card name
    Draw:Font(cr, Theme.Text.Special)
    local _, nameY = Draw:LeftText(cr, cardName, y)

    -- driver version
    Draw:Font(cr, Theme.Text.Info)
    local _, driverY = Draw:RightText(cr, self._data.DriverVersion or Locale.NA, yStart)
    y = math.max(nameY, driverY or nameY) + 5

    -- line graph
    if self._graphLine and (utilization.Value ~= nil or memory.Percent ~= nil) then
        local data = { utilization = utilization.Value, memory = memory.Percent }
        for key in pairs(data) do
            if not self._graphLine.Lines[key] then
                data[key] = nil
            end
        end
        y = self._graphLine:Draw(cr, Theme.MarginX, y, data)
    end

    local centerOffset = conky_window.width * -0.1
    --- Draws a label, temperature and measurement, advancing the enclosing Y position.
    --- @param label string|nil Text to display.
    --- @param temperature Temperature|nil Temperature indicator.
    --- @param measurement string Text to display.
    --- @param measurementFont FontStyle|nil Font style; nil leaves the current font unchanged.
    local function drawMeasurementRow(label, temperature, measurement, measurementFont)
        Draw:Font(cr, Theme.Text.Label)
        local _, y2 = Draw:LeftText(cr, label, y)
        Draw:Font(cr, Theme.Text.Info)
        local y3
        if temperature then
            y3 = select(2, temperature:CenterDraw(cr, y, centerOffset))
        else
            y3 = select(2, Draw:CenterText(cr, Locale.NA, y, centerOffset))
        end
        Draw:Font(cr, measurementFont or Theme.Text.Info)
        local _, y4 = Draw:RightText(cr, measurement, y)
        y = math.max(y2, y3, y4)
    end

    drawMeasurementRow(Locale.GPUWidget_Usage, self._gpuTemperature, utilization.String, Theme.GPU and Theme.GPU.UtilizationFont)
    drawMeasurementRow(Locale.GPUWidget_Memory, self._memoryTemperature, memory.String, Theme.GPU and Theme.GPU.MemoryFont)
    y = Draw:Row(cr, y, Locale.GPUWidget_Fan, Theme.Text.Label, nil, nil, self:_formatFan(), Theme.Text.Info)
    y = Draw:Row(cr, y, Locale.GPUWidget_Power, Theme.Text.Label, nil, nil, self:_formatPower(), Theme.Text.Info)
    return y
end

--- Returns the widget definition and its requirements.
--- @return WidgetDefinition
function GPU_Nvidia:GetDefinition()
    return {
        ConfigName = "GPU",
        Dependencies = {
            "graphs.graphstyle",
            "graphs.linegraph",
        },
    }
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
        String = utilization and FormatPercentage(utilization, Config.GPU.UtilizationPrecision or 1) or Locale.NA,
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
        return string.format("%s / %s (%s)", FormatWatts(current, Config.GPU.PowerConsumptionPrecision or 2), FormatWatts(maximum, Config.GPU.PowerConsumptionPrecision or 2), FormatPercentage(percent, Config.GPU.PowerConsumptionPercentagePrecision or 1))
    end

    return FormatWatts(current, Config.GPU.PowerConsumptionPrecision or 2)
end

--- Creates the utilization and VRAM graph when enabled.
--- @private
function GPU_Nvidia:_configureLineGraph()
    self._graphLine = nil

    local graph = Theme.LineGraph and Theme.LineGraph.Graph
    if graph and graph.LineColor and (graph.LineWidth or 0) > 0 then
        local styles = Theme.GPU and Theme.GPU.LineGraph or {}
        local lines = {}
        for key, style in pairs({ utilization = styles.Utilization, memory = styles.Memory }) do
            if style.LineColor and (style.LineWidth or 0) > 0 then
                lines[key] = style
            end
        end
        if next(lines) then
            self._graphLine = LineGraph:new({
                MaxSamples = Config.GPU.LineGraphMaxSamples,
            }, nil, 60)
            self._graphLine.Lines = lines
            self._graphLine.CompleteSeriesStyles = true
        end
    end
end

--- Queries nvidia-smi and updates dynamic and optionally static cached measurements.
--- @private
--- @param refreshStatic boolean Whether to include static GPU properties in the query.
--- @return boolean success
--- @return number|nil current Current GPU temperature in Celsius.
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
        self:_configureLineGraph()
    end

    self._data.Utilization = fields[1]
    self._data.MemoryUsed = fields[2]
    self._data.FanSpeed = fields[3]
    self._data.PowerDraw = fields[4]
    self._data.PowerLimit = fields[5]

    if refreshStatic then
        self._data.DriverVersion = fields[7] or self._data.DriverVersion or Locale.NA
        self._data.CardName = fields[8] or self._data.CardName or Locale.NA
        self._data.MemoryTotal = fields[9] or self._data.MemoryTotal or Locale.NA
        self._data.UUID = fields[10] or self._data.UUID or Locale.NA
    end
    return true, tonumber(fields[6])
end

--- Reads detailed thermal measurements and creates the temperature objects.
--- @private
--- @param current number|nil Current GPU temperature from the CSV query.
function GPU_Nvidia:_readTemperatureDetails(current)
    self._showHotspot = false
    self._gpuTemperature = nil
    self._memoryTemperature = nil

    local output = ReadCli("LC_ALL=C nvidia-smi -i 0 -q -d TEMPERATURE 2>/dev/null")
    local readings = {}

    -- Index complete labels to avoid matching unrelated temperature fields.
    if type(output) == "string" then
        for line in output:gmatch("[^\r\n]+") do
            local name, value = line:match("^%s*(.-)%s*:%s*([%+%-]?%d+%.?%d*)%s*C%s*$")

            if name and value then
                readings[name] = tonumber(value)
            end
        end
    end

    local function readTemperature(...)
        for i = 1, select("#", ...) do
            local name = select(i, ...)

            if readings[name] ~= nil then
                return readings[name]
            end
        end

        return nil
    end

    local function validLimit(value)
        if value and value > 0 and value <= 250 then
            return value
        end

        return nil
    end

    current = readTemperature("GPU Current Temp") or current
    local hotspot = readTemperature("GPU Current Max Temp")
    local maximum = validLimit(readTemperature("GPU Max Operating Temp"))
    local critical = validLimit(readTemperature("GPU Slowdown Temp", "GPU Shutdown Temp"))
    local tLimit = readTemperature("GPU Current T.Limit Temp", "GPU T.Limit Temp")
    local maxTLimit = readTemperature("GPU Max Operating T.Limit Temp Specification", "GPU Max Operating T.Limit Temp")
    local reference = hotspot or current

    -- Convert relative thermal margins to estimated absolute thresholds.
    if reference and tLimit then
        local base = reference + tLimit

        local function estimate(threshold)
            if threshold ~= nil then
                return validLimit(math.floor(base - threshold + 0.5))
            end

            return nil
        end

        if hotspot and (not maximum or not critical) then
            current = hotspot
            self._showHotspot = true
        end

        maximum = maximum or estimate(maxTLimit)
        critical = critical or estimate(readTemperature("GPU Slowdown T.Limit Temp Specification", "GPU Slowdown T.Limit Temp", "GPU Shutdown T.Limit Temp Specification", "GPU Shutdown T.Limit Temp"))
    end

    local function indicator(value, max, crit, fallbackMax, fallbackCritical)
        if value == nil then
            return nil
        end

        max = max or (crit and math.max(1, crit - 5)) or fallbackMax
        crit = crit or math.max(max, fallbackCritical)
        max = math.min(max, crit)

        return Temperature:new(value, Theme.Text.Info, max, Theme.GPU and Theme.GPU.TemperatureColors, Config.GPU.MemoryTemperaturePrecision, nil, crit)
    end

    self._gpuTemperature = indicator(current, maximum, critical, 85, 95)
    self._memoryTemperature = indicator(readTemperature("Memory Current Temp"), validLimit(readTemperature("Memory Max Operating Temp")), validLimit(readTemperature("Memory Slowdown Temp", "Memory Shutdown Temp")), 90, 100)
end

return GPU_Nvidia
