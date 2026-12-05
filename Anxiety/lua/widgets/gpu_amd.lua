---@class GPU_AMD
---@field LineGraph LineGraph|nil
---@field _timerEveryMin Timer|nil
GPU_AMD = { Path = nil, HwmonPath = nil, DriverVersion = nil, CardName = nil, _timerEveryMin = nil }
GPU_AMD.__index = GPU_AMD

---@return GPU_AMD
function GPU_AMD:new()
    local gpu = setmetatable({ _data = {} }, self)
    gpu.Path, gpu.PCIAddress, gpu.Driver = gpu:_findDevice()
    gpu._timerEveryMin = Timer:new(60)
    gpu:_configureGraph()

    if gpu.Path then
        gpu:_runOncePerMin()
        gpu:_readMeasurements()
    else
        Log("No AMD-GPU Device found!")
    end

    return gpu
end

function GPU_AMD:_configureGraph()
    self.LineGraph = nil
    local graph = Config.LineGraph and Config.LineGraph.Graph

    if self.Path and graph and graph.LineColor and (tonumber(graph.LineWidth) or 0) > 0 then
        self.LineGraph = LineGraph:new(Config.LineGraph, nil, 60)
        self.LineGraph.Lines = {
            ["utilization"] = TableMerge(Config.LineGraph.Graph, Config.GPU.LineGraph.Utilization),
            ["memory"] = TableMerge(Config.LineGraph.Graph, Config.GPU.LineGraph.Memory),
        }
    end
end

function GPU_AMD:_runOncePerMin()
    if not self.Path then
        return
    end

    self.HwmonPath = self:_findHwmon()

    -- Identify the selected PCI device, not the active OpenGL renderer.
    local name = Config.GPU.VideoCardName
    if type(name) ~= "string" or name == "" then
        name = nil
        if self.PCIAddress and self.PCIAddress:match("^%x+:%x+:%x+%.%x+$") then
            local result = ReadCli("LC_ALL=C lspci -D -s " .. self.PCIAddress .. " 2>/dev/null")
            if result then
                name = result:match("^%S+%s+[^:]+:%s*(.-)%s*$")
            end
        end
    end
    self.CardName = name or "AMD GPU"

    -- The in-kernel graphics driver follows the kernel release, not Mesa's version.
    local version = self:_readFile("/sys/module/" .. self.Driver .. "/version")
    self.DriverVersion = version or self:_readFile("/proc/sys/kernel/osrelease")
end

function GPU_AMD:_readMeasurements()
    local data = {}
    if not self.Path then
        self._data = data
        return
    end
    data.Utilization = self:_readNumber(self.Path .. "gpu_busy_percent")
    data.VRAMUsed = self:_readNumber(self.Path .. "mem_info_vram_used")
    data.VRAMTotal = self:_readNumber(self.Path .. "mem_info_vram_total")
    data.Edge = self:_readHwmon("temp1_input")
    if self.Driver == "amdgpu" then
        data.Junction = self:_readHwmon("temp2_input")
        data.MemoryTemperature = self:_readHwmon("temp3_input")
    end
    data.Fan = self:_readHwmon("fan1_input")
    data.PWM = self:_readHwmon("pwm1")
    data.PWMMaximum = self:_readHwmon("pwm1_max")
    data.Power = self:_readHwmon("power1_average") or self:_readHwmon("power1_input")
    data.PowerLimit = self:_readHwmon("power1_cap")
    self._data = data
end

function GPU_AMD:Update()
    if self._timerEveryMin:Ready() then
        local path, address, driver = self:_findDevice()
        if path ~= self.Path or address ~= self.PCIAddress or driver ~= self.Driver then
            self.Path, self.PCIAddress, self.Driver = path, address, driver
            self.HwmonPath = nil
            self.CardName = nil
            self.DriverVersion = nil
            self:_configureGraph()
        end
        self:_runOncePerMin()
    end
    self:_readMeasurements()
end

function GPU_AMD:Display(cr, y)
    if not self.Path then
        return y
    end

    y = Draw:Header(cr, Locale.GraphicsCard, y)
    local yStart = y

    -- Card name and kernel driver version share one row.
    Draw:Font(cr, Config.Text.Special)
    local _, nameY = Draw:LeftText(cr, self.CardName or Locale.NA, y)

    Draw:Font(cr, Config.Text.Info)
    local _, driverY = Draw:RightText(cr, self.DriverVersion or Locale.NA, yStart)
    y = math.max(nameY, driverY or nameY) + 5

    -- GPU and VRAM utilization history.
    local temp = self:_formatTemperature()
    local utilization = self:_formatUtilization()
    local memory = self:_formatVRAM()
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

    local centerOffset = conky_window.width * -0.1

    local function drawMeasurementRow(label, temperature, measurement, measurementFont)
        Draw:Font(cr, Config.Text.Label)
        local _, y2 = Draw:LeftText(cr, label, y)

        Draw:Font(cr, Config.Text.Info)
        local _, y3 = Draw:CenterText(
            cr, temperature, y, centerOffset
        )

        Draw:Font(cr, measurementFont)
        local _, y4 = Draw:RightText(cr, measurement, y)

        y = math.max(y2, y3, y4)
    end

    -- GPU temperature and utilization.
    drawMeasurementRow(Locale.GPU, temp.GPU_Temperature_Str, utilization.String, Config.GPU.UtilizationFont)
    drawMeasurementRow(Locale.Memory, temp.VRAM_Temperature_Str, memory.String, Config.GPU.MemoryFont)

    y = Draw:Row(cr, y, Locale.Fan, Config.Text.Label, nil, nil, self:_formatFan(), Config.Text.Info)
    y = Draw:Row(cr, y, Locale.Power, Config.Text.Label, nil, nil, self:_formatPower(), Config.Text.Info)

    return y
end

function GPU_AMD:_formatVRAM()
    local used = self._data.VRAMUsed
    local maximum = self._data.VRAMTotal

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

function GPU_AMD:_formatTemperature()
    local function celsius(value)
        if value ~= nil then
            return value / 1000
        end
    end

    local result = {
        GPU_Temperature = celsius(self._data.Edge),
        GPU_Hotspot = celsius(self._data.Junction),

        GPU_Max = celsius(self:_readHwmon("temp1_max")),
        GPU_Critical = celsius(self:_readHwmon("temp1_crit")),
        GPU_HotspotCritical = celsius(self:_readHwmon("temp2_crit")),

        VRAM_Temperature = celsius(self._data.MemoryTemperature),
        VRAM_MaxTemperature = celsius(self:_readHwmon("temp3_max")),
        VRAM_Critical = celsius(self:_readHwmon("temp3_crit"))
    }

    result.GPU_Temperature_Str = FormatTemperature(result.GPU_Temperature) or Locale.NA
    result.VRAM_Temperature_Str = FormatTemperature(result.VRAM_Temperature) or Locale.NA

    return result
end

function GPU_AMD:_formatUtilization()
    return {
        Value = self._data.Utilization,
        String = self._data.Utilization ~= nil and string.format("%.0f%%", self._data.Utilization) or Locale.NA
    }
end

function GPU_AMD:_formatFan()
    local current = self._data.Fan

    if current ~= nil and current >= 0 then
        return string.format("%.0f %s", current, Locale.RPM)
    end

    -- PWM is a control level, not a measured rotational speed.
    local pwm, maximum = self._data.PWM, self._data.PWMMaximum
    if pwm and maximum and maximum > 0 then
        return string.format("%.0f%% PWM", pwm / maximum * 100)
    end

    return Locale.NA
end

function GPU_AMD:_formatPower()
    local current = self._data.Power
    local maximum = self._data.PowerLimit

    if current == nil then
        return Locale.NA
    end

    if maximum and maximum > 0 then
        local percent = current / maximum * 100

        return string.format("%.1f %s / %.1f %s (%.1f%%)", current / 1000000, Locale.Watt, maximum / 1000000, Locale.Watt, percent)
    end

    return string.format("%.1f %s", current / 1000000, Locale.Watt)
end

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

function GPU_AMD:_readNumber(path)
    local value = tonumber(self:_readFile(path))
    if value == nil or value ~= value or math.abs(value) == math.huge then
        return nil
    end
    return value
end

function GPU_AMD:_readHwmon(name)
    if not self.HwmonPath then
        return nil
    end
    return self:_readNumber(self.HwmonPath .. name)
end

function GPU_AMD:_findDevice()
    -- Optional PCI address, e.g. 0000:03:00.0.
    local requested = Config.AMDGPUAddress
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
    return nil, nil
end

function GPU_AMD:_findHwmon()
    if not self.Path then
        return nil
    end
    -- Device path is generated from a validated DRM card name.
    local directories = ReadCli("ls " .. self.Path .. "hwmon/ 2>/dev/null") or ""
    for directory in directories:gmatch("%S+") do
        if directory:match("^hwmon%d+$") then
            local path = self.Path .. "hwmon/" .. directory .. "/"
            if self:_readFile(path .. "name") == self.Driver then
                return path
            end
        end
    end
    return nil
end

GPU_AMD = GPU_AMD:new()
