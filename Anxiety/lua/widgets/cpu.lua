--- Contains available CPU temperature readings in Celsius.
--- @class CPU_Temperature
--- @field Current number|nil Current temperature.
--- @field Min number|nil Lower limit.
--- @field Max number|nil Upper limit.
--- @field Critical number|nil Critical limit.

require("helpers.temperature")

--- CPU time counters read from /proc/stat.
--- @class CPU_TimeSample
--- @field Total number Total CPU time in ticks.
--- @field Idle number Idle and I/O wait time in ticks.

--- Displays processor utilization and temperature.
--- @class CPU
--- @field CPUName string Processor name.
--- @field CPUCount integer Number of logical CPUs.
--- @field MinTemp number Lower temperature bound.
--- @field MaxTemp number Upper temperature bound.
--- @field GraphMain PieGraph|nil Aggregate CPU ring.
--- @field GraphLine LineGraph|nil CPU utilization history.
--- @field GraphsSmall PieGraph[]|nil Per-core rings.
--- @field private _configSmallGraph table|nil Per-core graph configuration.
--- @field private _previousSamples table<integer, CPU_TimeSample> Previous CPU time counters.
--- @field private _usage table<integer, number> Cached CPU utilization percentages.
CPU = { CPUName = "", GraphMain = nil, CPUCount = 1, MinTemp = 30, MaxTemp = 95, _configSmallGraph = nil }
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

        local temp = cpu:GetTemperature()
        cpu.MinTemp = temp.Min or cpu.MinTemp
        cpu.MaxTemp = temp.Max or temp.Critical or cpu.MaxTemp
    end

    if Config.LineGraph and Config.LineGraph.Graph and Config.LineGraph.Graph.LineColor
        and Config.LineGraph.Graph.LineWidth and Config.LineGraph.Graph.LineWidth > 0 then
        cpu.GraphLine = LineGraph:new(Config.LineGraph, nil, 70)
    end

    if Config.CPU.UseConkyNative == false then
        cpu:UpdateUtilization()
    end

    return cpu
end

--- Draws the CPU name, utilization and temperature widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function CPU:Display(cr, y)
    if Config.CPU.UseConkyNative == false then
        self:UpdateUtilization()
    end

    y = Draw:Header(cr, Locale.CPU, y)
    Draw:Font(cr, Config.Text.Special)
    _, y = Draw:LeftText(cr, self.CPUName, y)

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
        local temp = self:GetTemperature()
        self.MinTemp = temp.Min or self.MinTemp
        self.MaxTemp = temp.Max or temp.Critical or self.MaxTemp

        --- @type (string|Temperature)[]
        local labels = { FormatPercentage(util, Config.CPU.TotalUsageDecimals or 1) }
        if Config.PieGraph.Graph.Label and Config.Temperature and Config.Temperature.CPU then
            labels[#labels+1] = Temperature:new(temp.Current, Config.PieGraph.Graph.Label, self.MaxTemp, self.MinTemp, Config.Temperature.CPU)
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
function CPU:UpdateUtilization()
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

--- Finds the first available AMD or Intel CPU temperature sensor.
--- @return CPU_Temperature temperature
function CPU:GetTemperature()
    local profiles = {
        { Chip = "k10temp-", Label = "Tdie", Sensor = "temp2" },
        { Chip = "k10temp-", Label = "Tctl", Sensor = "temp1" },
        { Chip = "coretemp-", Label = "Package id 0", Sensor = "temp1" },
    }

    for _, profile in ipairs(profiles) do
        local sensor = Sensors and Sensors:Find(profile.Chip, profile.Label)

        if type(sensor) == "table" then
            local prefix = profile.Sensor
            local current = tonumber(sensor[prefix .. "_input"])

            if current ~= nil then
                return {
                    Current = current,
                    Min = tonumber(sensor[prefix .. "_min"]),
                    Max = tonumber(sensor[prefix .. "_max"]),
                    Critical = tonumber(sensor[prefix .. "_crit"]),
                }
            end
        end
    end

    return { Current = nil, Min = nil, Max = nil, Critical = nil }
end

CPU = CPU:new()

return CPU
