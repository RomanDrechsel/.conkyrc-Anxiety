--- Contains available CPU temperature readings in Celsius.
--- @class CPU_Temperature
--- @field Current number|nil Current temperature.
--- @field Min number|nil Lower limit.
--- @field Max number|nil Upper limit.
--- @field Critical number|nil Critical limit.

--- @alias CPUStatus "ready"|"loading"|"error"

--- Displays processor utilization and temperature.
--- @class CPU
--- @field CPUName string Processor name.
--- @field CPUCount integer Number of logical CPUs.
--- @field private _temperature Temperature|nil Cached temperature indicator.
--- @field GraphMain PieGraph|nil Aggregate CPU ring.
--- @field GraphLine LineGraph|nil CPU utilization history.
--- @field GraphsSmall PieGraph[]|nil Per-core rings.
--- @field private _cpuStats CPUStats Cached CPU statistics service.
--- @field private _configSmallGraph table|nil Per-core graph configuration.
--- @field private _temperatureSensors? { Input: string, Prefix: string|nil, Priority: integer }[] Cached CPU sensor paths.
--- @field private _temperatureDiscoveryTime? integer Last sensor discovery time.
--- @field private _initializationTime_Utilization integer Initialization timestamp
--- @field private _initializationTimeout_Utilization integer Maximum initialization time in seconds, after that, an error message will be displayed instead of loading message
CPU = {}
CPU.__index = CPU

--- Initializes the CPU name, utilization and temperature widget.
--- @param sercices table CPU statistics service.
--- @return CPU instance
function CPU:new(sercices)
    local cpu = setmetatable({
        _cpuStats = sercices.CPUStats,
        _initializationTime_Utilization = os.time(),
        _initializationTimeout_Utilization = 5,
    }, self)
    cpu.CPUName = ReadCli("grep model /proc/cpuinfo | cut -d : -f2 | tail -1 | sed 's/\\s//'") or ""
    cpu.CPUCount = tonumber(ReadCli("LC_ALL=C lscpu | grep '^CPU(s):' | awk '{print $2}'") or nil) or 1

    if Theme.PieGraph and Theme.PieGraph.Graph and Theme.PieGraph.Graph.StartColor then
        local configMainGraph = TableCopy(Theme.PieGraph)
        cpu.GraphMain = PieGraph:new(configMainGraph, 90, 170)
        cpu._configSmallGraph = TableCopy(Theme.PieGraph)
        cpu._configSmallGraph.Graph.BarWidthPercent = 75
        if cpu._configSmallGraph.Graph.Label then
            cpu._configSmallGraph.Graph.Label.FontSize = 12
        end
        cpu._configSmallGraph.PaddingPercent = 20
    else
        cpu.GraphMain = nil
        cpu._configSmallGraph = nil
    end

    if Theme.LineGraph and Theme.LineGraph.Graph and Theme.LineGraph.Graph.LineColor and Theme.LineGraph.Graph.LineWidth and Theme.LineGraph.Graph.LineWidth > 0 then
        cpu.GraphLine = LineGraph:new(Theme.LineGraph, nil, 70)
    end
    return cpu
end

--- Updates CPU utilization before drawing the widget.
function CPU:Update()
    if Config.CPU.UseConkyNative ~= true then
        self.CPUCount = self._cpuStats.CPUCount  -- WIP: remove self.CPUCount
    end

    if self.GraphMain and Theme.PieGraph.Graph.Label then
        local temp = self:_getTemperature()
        local maximum = temp.Max or (temp.Critical and temp.Critical - 5) or 90
        local critical = temp.Critical or math.max(maximum, 95)
        self._temperature = Temperature:new(temp.Current, Theme.PieGraph.Graph.Label, maximum, nil, Theme.CPU and Theme.CPU.TemperatureColors, Config.CPU and Config.CPU.TemperatureDecimals, nil, critical)
    else
        self._temperature = nil
    end
end

--- Draws the CPU name, utilization and temperature widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function CPU:Display(cr, y)
    y = Draw:Header(cr, Locale.CPUWidget, y)

    Draw:Font(cr, Theme.Text.Special)
    y = select(2, Draw:LeftText(cr, self.CPUName, y))
    y = y + (Theme.Padding * 2)

    -- total CPU utilization
    local util = self.GraphMain and self.GraphLine and self:_utilizationValue(0) or 0

    if self.GraphMain then
        -- Calculate the core grid dimensions
        local smallGraphWidth = 25
        local smallGraphHeight = 40
        local spacingX = 7
        local spacingY = 7
        local rx = Theme.MarginX + self.GraphMain.Width + 10
        local availableWidth = conky_window.width - rx - Theme.MarginX
        local graphsPerRow = math.max(1, math.floor((availableWidth + spacingX) / (smallGraphWidth + spacingX)))
        local showCores = self._configSmallGraph and self.CPUCount > 1
        local cpuRows = showCores and math.ceil(self.CPUCount / graphsPerRow) or 0
        local coresHeight = math.max(0, cpuRows * (smallGraphHeight + spacingY) - spacingY)
        local height = math.max(self.GraphMain.Height, coresHeight) + spacingY

        Draw:FillRect(cr, Theme.MarginX, y, conky_window.width - (2 * Theme.MarginX), height, "#00000060")

        --- @type (string|Temperature)[]
        local labels = { FormatPercentage(util, Config.CPU.TotalUsageDecimals or 1) }
        if self._temperature then
            labels[#labels+1] = self._temperature
        end
        self.GraphMain:Draw(cr, Theme.MarginX, y, util, labels)
        self.GraphsSmall = self.GraphsSmall or {}
        if showCores then
            for i = 1, self.CPUCount do
                local index = Config.CPU.UseConkyNative == true and i or self._cpuStats.CoreIndices[i]
                local usage = index and self:_utilizationValue(index)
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

            local status = self:_getUtilizationStatus()
            if status ~= "ready" then
                local rotate_msg = status == "loading" and Locale.CPUWidget_Loading or Locale.CPUWidget_NoData
                Draw:InvalidFont(cr, Theme.Text.Special)
                local cx = ((conky_window.width - Theme.MarginX - rx) / 2) + rx
                local cy = y + (height / 2)
                Draw:RotateText(cr, rotate_msg, nil, nil, -25, cx, cy)
            end
        end

        y = y + height + spacingY
    end
    if self.GraphLine then
        y = self.GraphLine:Draw(cr, Theme.MarginX, y, util)
    end

    if util > 0 then
        self._initializationTime_Utilization = os.time()
    end

    return y
end

--- Returns the utilization of a CPU index using the configured backend.
--- @private
--- @param cpu integer CPU index; zero denotes aggregate utilization.
--- @return number|nil utilization
function CPU:_utilizationValue(cpu)
    if Config.CPU.UseConkyNative ~= true then
        return self._cpuStats.Usage[cpu]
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
--- @private
--- @return CPU_Temperature temperature
function CPU:_getTemperature()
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

--- Creates the linegraph for cpu usage
--- @private
function CPU:_configureLineGraph()
    self.GraphLine = nil
    local graph = Theme.LineGraph and Theme.LineGraph.Graph
    if graph and graph.LineColor and (tonumber(graph.LineWidth) or 0) > 0 then
        local styles = Theme.GPU and Theme.GPU.LineGraph or {}
        local lines = {}
        for key, style in pairs({ utilization = styles.Utilization, memory = styles.Memory }) do
            if style.LineColor and (style.LineWidth or 0) > 0 then lines[key] = style end
        end
        if next(lines) then
            self.LineGraph = LineGraph:new(Theme.LineGraph, nil, 60)
            self.LineGraph.Lines = lines
            self.LineGraph.CompleteSeriesStyles = true
        end
    end
end

--- Returns the current CPU measurement status.
--- @private
--- @return CPUStatus status
function CPU:_getUtilizationStatus()
    if self:_utilizationValue(0) ~= nil then
        return "ready"
    end

    if os.time() - self._initializationTime_Utilization < self._initializationTimeout_Utilization then
        return "loading"
    end

    return "error"
end

return CPU
