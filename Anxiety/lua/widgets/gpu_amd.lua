---@class GPU_AMD
---@field GraphLine LineGraph|nil
---@field _timerEveryMin Timer|nil
GPU_AMD = { Path = nil, HwmonPath = nil, DriverVersion = nil, CardName = nil, _timerEveryMin = nil }
GPU_AMD.__index = GPU_AMD

---@return GPU_AMD
function GPU_AMD:new()
    local gpu = setmetatable({ Data = {} }, self)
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
    self.GraphLine = nil
    local graph = Config.LineGraph and Config.LineGraph.Graph

    if self.Path and graph and graph.LineColor and (tonumber(graph.LineWidth) or 0) > 0 then
        self.GraphLine = LineGraph:new(Config.LineGraph, nil, 60)
    end
end

function GPU_AMD:_runOncePerMin()
    if not self.Path then
        return
    end

    self.HwmonPath = self:_findHwmon()

    -- Identify the selected PCI device, not the active OpenGL renderer.
    local name = Config.GPU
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
        self.Data = data; return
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
    data.FanMaximum = self:_readHwmon("fan1_max")
    data.PWM = self:_readHwmon("pwm1")
    data.PWMMaximum = self:_readHwmon("pwm1_max")
    data.Power = self:_readHwmon("power1_average") or self:_readHwmon("power1_input")
    data.PowerLimit = self:_readHwmon("power1_cap")
    local frequency = self:_readHwmon("freq1_input")
    if frequency then
        data.Clock = frequency / 1000000
    end

    -- DPM states provide the highest currently exposed clock, not a guaranteed boost limit.
    local states = self:_readFile(self.Path .. "pp_dpm_sclk") or ""
    for line in states:gmatch("[^\r\n]+") do
        local mhz = tonumber(line:match(":%s*(%d+%.?%d*)%s*[Mm][Hh][Zz]"))
        if mhz then
            data.ClockMaximum = math.max(data.ClockMaximum or 0, mhz)
            if not frequency and line:find("*", 1, true) then
                data.Clock = mhz
            end
        end
    end
    self.Data = data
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

function GPU_AMD:VRAM()
    local used, maximum = self.Data.VRAMUsed, self.Data.VRAMTotal
    if used == nil and maximum == nil then
        return Locale.NA
    end
    return (used ~= nil and FormatBytes(used) or Locale.NA) .. " / " .. (maximum ~= nil and FormatBytes(maximum) or Locale.NA)
end

local function celsius(value)
    if value ~= nil then
        return value / 1000
    end
end

function GPU_AMD:GetTemperature()
    return {
        GPU_Temperature = celsius(self.Data.Edge),
        GPU_Hotspot = celsius(self.Data.Junction),
        GPU_Max = celsius(self:_readHwmon("temp1_max")),
        GPU_Critical = celsius(self:_readHwmon("temp1_crit")),
        GPU_HotspotCritical = celsius(self:_readHwmon("temp2_crit")),
        VRAM_Temperature = celsius(self.Data.MemoryTemperature),
        VRAM_MaxTemperature = celsius(self:_readHwmon("temp3_max")),
        VRAM_Critical = celsius(self:_readHwmon("temp3_crit"))
    }
end

local function temperatureText(value)
    return value ~= nil and string.format("%.0f°C", value) or Locale.NA
end

function GPU_AMD:Temp()
    return temperatureText(celsius(self.Data.Edge))
end

function GPU_AMD:MemTemp()
    return temperatureText(celsius(self.Data.MemoryTemperature))
end

function GPU_AMD:ClockSpeed()
    local current, maximum = self.Data.Clock, self.Data.ClockMaximum
    if current == nil and maximum == nil then
        return Locale.NA
    end
    if maximum == nil then
        return string.format("%.0f MHz", current)
    end
    return (current ~= nil and string.format("%.0f MHz", current) or Locale.NA) .. " / " .. string.format("%.0f MHz", maximum)
end

function GPU_AMD:Fan()
    local current = self.Data.Fan

    if current ~= nil and current >= 0 then
        return string.format("%.0f %s", current, Locale.RPM)
    end

    -- PWM is a control level, not a measured rotational speed.
    local pwm, maximum = self.Data.PWM, self.Data.PWMMaximum
    if pwm and maximum and maximum > 0 then
        return string.format("%.0f%% PWM", pwm / maximum * 100)
    end

    return Locale.NA
end

function GPU_AMD:Power()
    local current = self.Data.Power
    local maximum = self.Data.PowerLimit

    if current == nil then
        return Locale.NA
    end

    if maximum and maximum > 0 then
        local percent = current / maximum * 100

        return string.format("%.1f %s / %.1f %s (%.1f%%)", current / 1000000, Locale.Watt, maximum / 1000000, Locale.Watt, percent)
    end

    return string.format("%.1f %s", current / 1000000, Locale.Watt)
end

function GPU_AMD:Display(cr, y)
    if not self.Path then
        return y
    end

    y = Draw:Header(cr, Locale.GrapicsCard, y)
    local yStart = y

    -- Card name and kernel driver version share one row.
    Draw:Font(cr, Config.Text.Special)
    local _, nameY = Draw:LeftText(cr, self.CardName or Locale.NA, y)

    Draw:Font(cr, Config.Text.Info)
    local _, driverY = Draw:RightText(cr, self.DriverVersion or Locale.NA, yStart)
    y = math.max(nameY, driverY or nameY) + 5

    -- GPU utilization history (same height as NVIDIA).
    local utilization = self.Data.Utilization
    if self.GraphLine and utilization ~= nil then
        y = self.GraphLine:Draw(cr, Config.MarginX, y, utilization) or y
    end

    local centerOffset = conky_window.width * -0.1

    local function drawMeasurementRow(label, temperature, measurement)
        Draw:Font(cr, Config.Text.Label)
        local _, y2 = Draw:LeftText(cr, label, y)

        Draw:Font(cr, Config.Text.Info)
        local _, y3 = Draw:CenterText(cr, temperature, y, centerOffset)
        local _, y4 = Draw:RightText(cr, measurement, y)

        y = math.max(y2, y3, y4)
    end

    -- GPU: temperature in the center, utilization on the right.
    local utilizationText = utilization ~= nil
        and string.format("%.0f%%", utilization) or Locale.NA
    drawMeasurementRow(Locale.GPU, self:Temp(), utilizationText)

    -- VRAM: temperature in the center, used / total on the right.
    drawMeasurementRow(Locale.Memory, self:MemTemp(), self:VRAM())

    y = Draw:Row(cr, y, Locale.Fan, Config.Text.Label,
        nil, nil, self:Fan(), Config.Text.Info)
    y = Draw:Row(cr, y, Locale.Power, Config.Text.Label,
        nil, nil, self:Power(), Config.Text.Info)

    return y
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
