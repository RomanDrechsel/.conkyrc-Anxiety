require("helpers.temperature")

--- Contains normalized GPU memory statistics.
--- @class GPU_MemoryInfo
--- @field Used number|nil Used bytes.
--- @field Maximum number|nil Total bytes.
--- @field Percent number|nil Utilization percentage.
--- @field String string Formatted memory usage.

--- Contains GPU utilization and its display text.
--- @class GPU_UtilizationInfo
--- @field Value number|nil Utilization percentage.
--- @field String string Formatted utilization.

--- Contains raw AMD sysfs readings.
--- @class GPU_AMD_Data
--- @field Utilization number|nil GPU utilization percentage.
--- @field VRAMUsed number|nil Used bytes.
--- @field VRAMTotal number|nil Total bytes.
--- @field Fan number|nil Fan speed in RPM.
--- @field PWM number|nil Fan PWM setting.
--- @field PWMMaximum number|nil Maximum PWM setting.
--- @field Power number|nil Power draw in microwatts.
--- @field PowerLimit number|nil Power limit in microwatts.

--- Monitors AMD GPUs through DRM and hwmon sysfs interfaces.
--- @class GPU_AMD : IWidget
--- @field private _path string|nil Selected DRM device path.
--- @field private _hwmonPath string|nil Selected hwmon path.
--- @field private _pciAddress string|nil PCI slot address.
--- @field private _driver string|nil Kernel driver name.
--- @field private _driverVersion string|nil Driver version or kernel release.
--- @field private _cardName string|nil Graphics card name.
--- @field private _graphLine LineGraph|nil Utilization history.
--- @field private _timerEveryMin Timer Device discovery timer.
--- @field private _showHotspot boolean|nil Whether the displayed reading is the hotspot.
--- @field private _gpuTemperature Temperature|nil Cached GPU temperature.
--- @field private _memoryTemperature Temperature|nil Cached VRAM temperature.
--- @field private _data GPU_AMD_Data Cached hardware readings.
GPU_AMD = {}
GPU_AMD.__index = GPU_AMD

--- Initializes the AMD GPU measurements widget.
--- @return GPU_AMD instance
function GPU_AMD:new()
    local gpu = setmetatable({
        _data = {},
        _hwmonPath = nil,
        _driverVersion = nil,
        _cardName = nil,
        _graphLine = nil,
        _timerEveryMin = Timer:new(60),
        _showHotspot = nil,
        _gpuTemperature = nil,
        _memoryTemperature = nil,
    }, self)
    gpu._path, gpu._pciAddress, gpu._driver = gpu:_findDevice()
    gpu:_configureGraph()

    if gpu._path then
        gpu:_runOncePerMin()
        gpu:_readMeasurements()
        gpu:_updateTemperatures()
    else
        Log("No AMD-GPU Device found!")
    end

    return gpu
end

--- Refreshes current GPU measurements and scheduled hardware information.
function GPU_AMD:Update()
    if self._timerEveryMin:Ready() then
        local path, address, driver = self:_findDevice()
        if path ~= self._path or address ~= self._pciAddress or driver ~= self._driver then
            self._path, self._pciAddress, self._driver = path, address, driver
            self._hwmonPath = nil
            self._cardName = nil
            self._driverVersion = nil
            self:_configureGraph()
        end
        self:_runOncePerMin()
    end
    self:_readMeasurements()
    self:_updateTemperatures()
end

--- Draws the AMD GPU measurements widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function GPU_AMD:Display(cr, y)
    if not self._path then
        return y
    end

    y = Draw:Header(cr, Locale.GPUWidget_AMD, y)
    local yStart = y

    -- Card name and kernel driver version share one row.
    Draw:Font(cr, Theme.Text.Special)
    local _, nameY = Draw:LeftText(cr, self._cardName or Locale.NA, y)

    Draw:Font(cr, Theme.Text.Info)
    local _, driverY = Draw:RightText(cr, self._driverVersion or Locale.NA, yStart)
    y = math.max(nameY, driverY or nameY) + 5

    -- GPU and VRAM utilization history.
    local utilization = self:_formatUtilization()
    local memory = self:_formatVRAM()
    if utilization.Value ~= nil or memory.Percent ~= nil then
        if not self._graphLine then
            self:_configureGraph()
        end

        if self._graphLine then
            local data = {
                ["utilization"] = utilization.Value,
                ["memory"] = memory.Percent,
            }

            for key in pairs(data) do
                if not self._graphLine.Lines[key] then
                    data[key] = nil
                end
            end
            y = self._graphLine:Draw(cr, Theme.MarginX, y, data)
        end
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

    -- GPU temperature and utilization.
    drawMeasurementRow(Locale.GPUWidget_Usage, self._gpuTemperature, utilization.String, Theme.GPU and Theme.GPU.UtilizationFont)
    drawMeasurementRow(Locale.GPUWidget_Memory, self._memoryTemperature, memory.String, Theme.GPU and Theme.GPU.MemoryFont)

    y = Draw:Row(cr, y, Locale.GPUWidget_Fan, Theme.Text.Label, nil, nil, self:_formatFan(), Theme.Text.Info)
    y = Draw:Row(cr, y, Locale.GPUWidget_Power, Theme.Text.Label, nil, nil, self:_formatPower(), Theme.Text.Info)

    return y
end

--- Returns the widget definition and its requirements.
--- @return WidgetDefinition
function GPU_AMD:GetDefinition()
    return {
        ConfigName = "GPU",
        Dependencies = {
            "graphs.graphstyle",
            "graphs.linegraph",
        },
    }
end

--- Creates the utilization and VRAM graph when enabled.
--- @private
function GPU_AMD:_configureGraph()
    self._graphLine = nil
    local graph = Theme.LineGraph and Theme.LineGraph.Graph

    if self._path and graph and graph.LineColor and (tonumber(graph.LineWidth) or 0) > 0 then
        local styles = Theme.GPU and Theme.GPU.LineGraph or {}
        local lines = {}
        for key, style in pairs({ utilization = styles.Utilization, memory = styles.Memory }) do
            if style.LineColor and (tonumber(style.LineWidth) or 0) > 0 then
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

--- Refreshes the hwmon path, card name and kernel driver version.
--- @private
function GPU_AMD:_runOncePerMin()
    if not self._path then
        return
    end

    self._hwmonPath = self:_findHwmon()

    -- Identify the selected PCI device, not the active OpenGL renderer.
    local name = Config.GPU.VideoCardNameOverride
    if type(name) ~= "string" or name == "" then
        name = nil
        if self._pciAddress and self._pciAddress:match("^%x+:%x+:%x+%.%x+$") then
            local result = ReadCli("LC_ALL=C lspci -D -s " .. self._pciAddress .. " 2>/dev/null")
            if result then
                name = result:match("^%S+%s+[^:]+:%s*(.-)%s*$")
            end
        end
    end
    self._cardName = name or "AMD GPU"

    -- The in-kernel graphics driver follows the kernel release, not Mesa's version.
    local version = self:_readFile("/sys/module/" .. self._driver .. "/version")
    self._driverVersion = version or self:_readFile("/proc/sys/kernel/osrelease")
end

--- Reads GPU utilization, VRAM, fan and power from sysfs.
--- @private
function GPU_AMD:_readMeasurements()
    local data = {}
    if not self._path then
        self._data = data
        return
    end
    data.Utilization = self:_readNumber(self._path .. "gpu_busy_percent")
    data.VRAMUsed = self:_readNumber(self._path .. "mem_info_vram_used")
    data.VRAMTotal = self:_readNumber(self._path .. "mem_info_vram_total")
    data.Fan = self:_readHwmon("fan1_input")
    data.PWM = self:_readHwmon("pwm1")
    data.PWMMaximum = self:_readHwmon("pwm1_max")
    data.Power = self:_readHwmon("power1_average") or self:_readHwmon("power1_input")
    data.PowerLimit = self:_readHwmon("power1_cap")
    self._data = data
end

--- Returns byte counts, utilization percentage and formatted VRAM usage.
--- @private
--- @return GPU_MemoryInfo memory
function GPU_AMD:_formatVRAM()
    local used = self._data.VRAMUsed
    local maximum = self._data.VRAMTotal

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

--- Reads one hwmon temperature channel and its operating limits.
--- @private
--- @param channel integer hwmon temperature channel.
--- @param fallbackMax number Fallback maximum temperature in Celsius.
--- @param fallbackCritical number Fallback critical temperature in Celsius.
--- @return Temperature|nil temperature
function GPU_AMD:_readTemperature(channel, fallbackMax, fallbackCritical)
    local prefix = "temp" .. channel
    local current = self:_readHwmon(prefix .. "_input")

    if current == nil or current <= -273150 then
        return nil
    end

    local function limit(name)
        local value = self:_readHwmon(prefix .. name)

        if value and value > 0 and value <= 250000 then
            return value / 1000
        end

        return nil
    end

    local critical = limit("_crit") or limit("_emergency")
    local maximum = limit("_max") or (critical and math.max(1, critical - 5)) or fallbackMax
    critical = critical or math.max(maximum, fallbackCritical)
    maximum = math.min(maximum, critical)

    return Temperature:new(current / 1000, Theme.Text.Info, maximum, Theme.GPU and Theme.GPU.TemperatureColors, Config.GPU.MemoryTemperaturePrecision, nil, critical)
end

--- Refreshes temperature objects and selects the more critical GPU sensor.
--- @private
function GPU_AMD:_updateTemperatures()
    self._showHotspot = false
    self._gpuTemperature = nil
    self._memoryTemperature = nil

    if not self._path or not self._hwmonPath then
        return
    end

    self._gpuTemperature = self:_readTemperature(1, 85, 95)

    if self._driver ~= "amdgpu" then
        return
    end

    local hotspot = self:_readTemperature(2, 100, 110)
    local severity = { invalid = -1, normal = 0, warning = 1, high = 2, critical = 3 }

    if hotspot then
        if not self._gpuTemperature or (severity[hotspot:GetState()] or -1) > (severity[self._gpuTemperature:GetState()] or -1) then
            self._gpuTemperature = hotspot
            self._showHotspot = true
        end
    end

    self._memoryTemperature = self:_readTemperature(3, 90, 100)
end

--- Returns the GPU utilization and its formatted percentage.
--- @private
--- @return GPU_UtilizationInfo utilization
function GPU_AMD:_formatUtilization()
    return {
        Value = self._data.Utilization,
        String = self._data.Utilization ~= nil and FormatPercentage(self._data.Utilization, Config.GPU.UtilizationPrecision or 1) or Locale.NA,
    }
end

--- Formats the available GPU fan measurement.
--- @private
--- @return string text
function GPU_AMD:_formatFan()
    local current = self._data.Fan

    if current ~= nil and current >= 0 then
        return string.format("%d RPM", math.floor(current + 0.5))
    end

    -- PWM is a control level, not a measured rotational speed.
    local pwm, maximum = self._data.PWM, self._data.PWMMaximum
    if pwm and maximum and maximum > 0 then
        return FormatPercentage(pwm / maximum * 100, Config.GPU.FanSpeedPrecision)
    end

    return Locale.NA
end

--- Formats GPU power draw, limit and percentage when available.
--- @private
--- @return string text
function GPU_AMD:_formatPower()
    local current = self._data.Power
    local maximum = self._data.PowerLimit

    if current == nil then
        return Locale.NA
    end

    if maximum and maximum > 0 then
        local percent = current / maximum * 100
        return string.format("%s / %s (%s)", FormatWatts(current / 1000000, Config.GPU.PowerConsumptionPrecision or 2), FormatWatts(maximum / 1000000, Config.GPU.PowerConsumptionPrecision or 2), FormatPercentage(percent, Config.GPU.PowerConsumptionPercentagePrecision or 1))
    end

    return FormatWatts(current / 1000000, Config.GPU.PowerConsumptionPrecision or 2)
end

--- Reads and trims a sysfs file.
--- @private
--- @param path string File path or schema property path.
--- @return string|nil value
function GPU_AMD:_readFile(path)
    local file = io.open(path, "r")
    if not file then
        return nil
    end

    local value = file:read("*a")
    file:close()
    if not value then
        return nil
    end
    value = value:match("^%s*(.-)%s*$")
    return value ~= "" and value or nil
end

--- Reads a finite numeric value from a sysfs file.
--- @private
--- @param path string File path or schema property path.
--- @return number|nil value
function GPU_AMD:_readNumber(path)
    local value = tonumber(self:_readFile(path))
    if value == nil or value ~= value or math.abs(value) == math.huge then
        return nil
    end
    return value
end

--- Reads a numeric measurement from the selected hwmon directory.
--- @private
--- @param name string Measurement file name.
--- @return number|nil value
function GPU_AMD:_readHwmon(name)
    if not self._hwmonPath then
        return nil
    end
    return self:_readNumber(self._hwmonPath .. name)
end

--- Finds a supported AMD PCI GPU, optionally filtered by address.
--- @private
--- @return string|nil path
--- @return string|nil address
--- @return string|nil driver
function GPU_AMD:_findDevice()
    -- Optional PCI address, e.g. 0000:03:00.0.
    local requested = Config.GPU.AMDGPUAddress
    if requested == "" then
        requested = nil
    end
    local cards = ReadCli("ls /sys/class/drm/ 2>/dev/null") or ""
    for card in cards:gmatch("%S+") do
        if card:match("^card%d+$") then
            local path = "/sys/class/drm/" .. card .. "/device/"
            local uevent = self:_readFile(path .. "uevent") or ""
            local driver = ("\n" .. uevent .. "\n"):match("\nDRIVER=([^\n]+)")
            local address = ("\n" .. uevent .. "\n"):match("\nPCI_SLOT_NAME=([^\n]+)")
            if self:_readFile(path .. "vendor") == "0x1002" and (driver == "amdgpu" or driver == "radeon") and (not requested or requested == address) then
                return path, address, driver
            end
        end
    end
    return nil, nil, nil
end

--- Finds the hwmon directory associated with the selected GPU.
--- @private
--- @return string|nil path
function GPU_AMD:_findHwmon()
    if not self._path then
        return nil
    end
    -- Device path is generated from a validated DRM card name.
    local directories = ReadCli("ls " .. self._path .. "hwmon/ 2>/dev/null") or ""
    for directory in directories:gmatch("%S+") do
        if directory:match("^hwmon%d+$") then
            local path = self._path .. "hwmon/" .. directory .. "/"
            if self:_readFile(path .. "name") == self._driver then
                return path
            end
        end
    end
    return nil
end

return GPU_AMD
