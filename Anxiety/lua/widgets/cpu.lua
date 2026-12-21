--- Contains available CPU temperature readings in Celsius.
--- @class CPU_Temperature
--- @field Current number|nil Current temperature.
--- @field Min number|nil Lower limit.
--- @field Max number|nil Upper limit.
--- @field Critical number|nil Critical limit.

--- CPU time counters read from /proc/stat.
--- @class CPU_TimeSample
--- @field Total number Total CPU time in ticks.
--- @field Idle number Idle and I/O wait time in ticks.

--- Displays processor utilization and temperature.
--- @class CPU
--- @field CPUName string Processor name.
--- @field CPUCount integer Number of logical CPUs.
--- @field private _temperature Temperature|nil Cached temperature indicator.
--- @field GraphMain PieGraph|nil Aggregate CPU ring.
--- @field GraphLine LineGraph|nil CPU utilization history.
--- @field GraphsSmall PieGraph[]|nil Per-core rings.
--- @field private _configSmallGraph table|nil Per-core graph configuration.
--- @field private _previousSamples table<integer, CPU_TimeSample> Previous CPU time counters.
--- @field private _usage table<integer, number> Cached CPU utilization percentages.
--- @field private _temperatureSensors? { Input: string, Prefix: string|nil, Priority: integer }[] Cached CPU sensor paths.
--- @field private _temperatureDiscoveryTime? integer Last sensor discovery time.
CPU = { CPUName = "", GraphMain = nil, CPUCount = 1, _configSmallGraph = nil }
CPU.__index = CPU

--- Initializes the CPU name, utilization and temperature widget.
--- @return CPU instance
function CPU:new()
    local cpu = setmetatable({}, self)
    cpu._previousSamples = {}
    cpu._usage = {}
    cpu.CPUName = ReadCli("grep model /proc/cpuinfo | cut -d : -f2 | tail -1 | sed 's/\\s//'") or cpu.CPUName
    cpu.CPUCount = tonumber(ReadCli("LC_ALL=C lscpu | grep '^CPU(s):' | awk '{print $2}'") or nil) or cpu.CPUCount

    if Config.PieGraph and Config.PieGraph.Graph and Config.PieGraph.Graph.StartColor then
        local configMainGraph = TableCopy(Config.PieGraph)
        cpu.GraphMain = PieGraph:new(configMainGraph, 90, 170)
        cpu._configSmallGraph = TableCopy(Config.PieGraph)
        cpu._configSmallGraph.Graph.BarWidthPercent = 75
        if cpu._configSmallGraph.Graph.Label then
            cpu._configSmallGraph.Graph.Label.FontSize = 12
        end
        cpu._configSmallGraph.PaddingPercent = 20
    end

    if Config.LineGraph and Config.LineGraph.Graph and Config.LineGraph.Graph.LineColor and Config.LineGraph.Graph.LineWidth and Config.LineGraph.Graph.LineWidth > 0 then
        cpu.GraphLine = LineGraph:new(Config.LineGraph, nil, 70)
    end
    return cpu
end

--- Updates CPU utilization before drawing the widget.
function CPU:Update()
    if Config.CPU.UseConkyNative ~= true then
        self:_updateUtilization()
    end

    if self.GraphMain and Config.PieGraph.Graph.Label then
        local temp = self:GetTemperature()
        local maximum = temp.Max or (temp.Critical and temp.Critical - 5) or 90
        local critical = temp.Critical or math.max(maximum, 95)
        self._temperature = Temperature:new(temp.Current, Config.PieGraph.Graph.Label, maximum, nil, Config.CPU and Config.CPU.TemperatureColors, Config.CPU and Config.CPU.TemperatureDecimals, nil, critical)
    else
        self._temperature = nil
    end
end

--- Draws the CPU name, utilization and temperature widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function CPU:Display(cr, y)
    y = Draw:Header(cr, Locale.CPU, y)

    Draw:Font(cr, Config.Text.Special)
    y = select(2, Draw:LeftText(cr, self.CPUName, y))
    y = y + (Config.Padding * 2)

    if self.GraphMain then
        -- Calculate the core grid dimensions
        local smallGraphWidth = 25
        local smallGraphHeight = 40
        local spacingX = 7
        local spacingY = 7
        local rx = Config.MarginX + self.GraphMain.Width + 10
        local availableWidth = conky_window.width - rx - Config.MarginX
        local graphsPerRow = math.max(1, math.floor((availableWidth + spacingX) / (smallGraphWidth + spacingX)))
        local showCores = self._configSmallGraph and self.CPUCount > 1
        local cpuRows = showCores and math.ceil(self.CPUCount / graphsPerRow) or 0
        local coresHeight = math.max(0, cpuRows * (smallGraphHeight + spacingY) - spacingY)
        local height = math.max(self.GraphMain.Height, coresHeight) + spacingY

        Draw:FillRect(cr, Config.MarginX, y, conky_window.width - (2 * Config.MarginX), height, "#00000060")

        -- Draw total CPU utilization
        local util = self:Utilization(0) or 0

        --- @type (string|Temperature)[]
        local labels = { FormatPercentage(util, Config.CPU.TotalUsageDecimals or 1) }
        if self._temperature then
            labels[#labels+1] = self._temperature
        end
        self.GraphMain:Draw(cr, Config.MarginX, y, util, labels)
        self.GraphsSmall = self.GraphsSmall or {}
        if showCores then
            for i = 1, self.CPUCount do
                local usage = self:Utilization(i)
                if usage then
                    if not self.GraphsSmall[i] then
                        self.GraphsSmall[i] = PieGraph:new(self._configSmallGraph, smallGraphWidth, smallGraphHeight)
                    end

                    local column = (i - 1) % graphsPerRow
                    local row = math.floor((i - 1) / graphsPerRow)
                    local dx = rx + column * (smallGraphWidth + spacingX)
                    local dy = y + row * (smallGraphHeight + spacingY)
                    self.GraphsSmall[i]:Draw(cr, dx, dy, usage, FormatPercentage(usage, Config.CPU.CoreUsageDecimals or 0))
                end
            end
        end

        y = y + height + spacingY
    end
    if self.GraphLine then
        y = self.GraphLine:Draw(cr, Config.MarginX, y, self:Utilization(0) or 0)
    end

    return y
end

--- Updates all CPU utilization values from a single /proc/stat snapshot.
--- The first snapshot establishes the baseline for the next measurement.
--- @private
function CPU:_updateUtilization()
    local file = io.open("/proc/stat", "r")
    if not file then
        return
    end

    --- @type table<integer, CPU_TimeSample>
    local samples = {}

    for line in file:lines() do
        local id, user, nice, system, idle, iowait, irq, softirq, steal = line:match("^cpu(%d*)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)")
        if not id then
            break
        end

        -- Conky uses index 0 for the aggregate and index 1 for Linux cpu0.
        local index = id == "" and 0 or (tonumber(id) or 0) + 1
        local idleTime = tonumber(idle) + tonumber(iowait)

        -- Guest and guest_nice are already included in user and nice.
        local totalTime = tonumber(user) + tonumber(nice) + tonumber(system) + idleTime + tonumber(irq) + tonumber(softirq) + tonumber(steal)
        samples[index] = { Total = totalTime, Idle = idleTime }
    end

    file:close()

    if not samples[0] then
        return
    end

    for index, sample in pairs(samples) do
        local previous = self._previousSamples[index]
        if previous then
            local totalDelta = sample.Total - previous.Total
            local idleDelta = sample.Idle - previous.Idle

            if totalDelta > 0 then
                self._usage[index] = math.max(0, math.min(100, 100 * (totalDelta - idleDelta) / totalDelta))
            elseif totalDelta < 0 then
                -- A reset counter requires a new baseline.
                self._usage[index] = nil
            end
        else
            self._usage[index] = nil
        end
    end

    -- Discard cached readings for CPUs that are no longer online.
    for index in pairs(self._usage) do
        if not samples[index] then
            self._usage[index] = nil
        end
    end

    self._previousSamples = samples
end

--- Returns the utilization of a CPU index using the configured backend.
--- @param cpu integer CPU index; zero denotes aggregate utilization.
--- @return number|nil utilization
function CPU:Utilization(cpu)
    if Config.CPU.UseConkyNative ~= true then
        return self._usage[cpu]
    end

    return tonumber(conky_parse("${cpu cpu" .. cpu .. "}"))
end

--- Reads a sysfs attribute without starting a subprocess.
--- @param path string
--- @return string|nil
local function readTemperatureAttribute(path)
    local file = io.open(path, "r")
    if not file then
        return nil
    end

    local value = file:read("*l")
    file:close()
    return value and value:match("^%s*(.-)%s*$") or nil
end

--- Reads a temperature in millidegrees Celsius and normalizes it to Celsius.
--- @param path string
--- @return number|nil
local function readTemperatureValue(path)
    local value = tonumber(readTemperatureAttribute(path))
    if not value or value ~= value or math.abs(value) == math.huge or value <= -273150 or value >= 250000 then
        return nil
    end

    return value / 1000
end

--- Ranks CPU-specific hwmon channels; unrelated hardware is ignored.
--- @param driver string
--- @param label string
--- @param index integer
--- @return integer|nil
local function temperaturePriority(driver, label, index)
    if driver == "k10temp" or driver == "zenpower" then
        if label == "tdie" or (label == "" and index == 2 and driver == "k10temp") then
            return 10
        elseif label == "tctl" or (label == "" and index == 1) then
            return 20
        elseif label:match("^tccd%d+$") then
            return 40
        end
    elseif driver == "coretemp" then
        if label:match("^package id %d+$") or index == 1 then
            return 10
        elseif label:match("^core %d+$") or label == "" then
            return 40
        end
    elseif driver == "peci_cputemp" or driver == "peci-cputemp" then
        if label == "die" or index == 1 then
            return 10
        elseif label:match("^core %d+$") then
            return 40
        end
    elseif driver == "k8temp" or driver == "via_cputemp" then
        return 40
    elseif driver == "cpu_thermal" or driver == "cpu-thermal" or driver == "cpu0_thermal" or driver == "cpu0-thermal" or driver == "bcm2835_thermal" or driver == "soc_thermal" or driver == "soc-thermal" then
        return 50
    end

    return nil
end

--- Discovers CPU-specific temperature sources. Only discovery starts a shell.
function CPU:_discoverTemperatureSensors()
    self._temperatureSensors = {}
    self._temperatureDiscoveryTime = os.time()

    local paths = ReadCli("for p in /sys/class/hwmon/hwmon*/temp*_input /sys/class/thermal/thermal_zone*/temp; do [ -f \"$p\" ] && printf '%s\\n' \"$p\"; done")
    if not paths then
        return
    end

    for path in paths:gmatch("[^\r\n]+") do
        local directory, index_s = path:match("^(.+)/temp(%d+)_input$")
        local index = tonumber(index_s)
        if directory and index then
            local prefix = directory .. "/temp" .. index
            local driver = (readTemperatureAttribute(directory .. "/name") or ""):lower()
            local label = (readTemperatureAttribute(prefix .. "_label") or ""):lower()
            local priority = temperaturePriority(driver, label, index)
            if priority then
                self._temperatureSensors[#self._temperatureSensors+1] = {
                    Input = path,
                    Prefix = prefix,
                    Priority = priority,
                }
            end
        else
            directory = path:match("^(.+)/temp$")
            if directory then
                local zone = (readTemperatureAttribute(directory .. "/type") or ""):lower():gsub("_", "-")
                if zone == "x86-pkg-temp" or zone == "cpu-thermal" or zone == "cpu-therm" or zone == "cpu" or zone:match("^cpu%d+%-thermal$") or zone:match("^cpu%d+%-therm$") or zone == "soc-thermal" or zone == "soc-therm" then
                    self._temperatureSensors[#self._temperatureSensors+1] = {
                        Input = path,
                        Priority = 60,
                    }
                end
            end
        end
    end
end

--- Returns the hottest valid reading among the best available CPU sensor type.
--- @return CPU_Temperature temperature
function CPU:GetTemperature()
    local now = os.time()
    if not self._temperatureSensors or not self._temperatureDiscoveryTime or now < self._temperatureDiscoveryTime or now - self._temperatureDiscoveryTime >= 60 then
        self:_discoverTemperatureSensors()
    end

    local best = nil
    local current = nil

    for _, sensor in ipairs(self._temperatureSensors) do
        if not best or sensor.Priority <= best.Priority then
            local value = readTemperatureValue(sensor.Input)
            if value ~= nil and (not best or sensor.Priority < best.Priority or (current ~= nil and value > current)) then
                best = sensor
                current = value
            end
        end
    end

    if not best then
        return { Current = nil, Min = nil, Max = nil, Critical = nil }
    end

    local maximum = best.Prefix and readTemperatureValue(best.Prefix .. "_max") or nil
    local critical = best.Prefix and readTemperatureValue(best.Prefix .. "_crit") or nil
    if maximum and maximum <= 0 then
        maximum = nil
    end
    if critical and critical <= 0 then
        critical = nil
    end

    return {
        Current = current,
        Min = best.Prefix and readTemperatureValue(best.Prefix .. "_min") or nil,
        Max = maximum,
        Critical = critical,
    }
end

CPU = CPU:new()

return CPU
