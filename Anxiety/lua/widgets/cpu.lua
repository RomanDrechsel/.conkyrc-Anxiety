--- Contains available CPU temperature readings in Celsius.
---@class CPU_Temperature
---@field Current number|nil Current temperature.
---@field Min number|nil Lower limit.
---@field Max number|nil Upper limit.
---@field Critical number|nil Critical limit.

require("helpers.temperature")

--- Displays processor utilization and temperature.
---@class CPU
---@field CPUName string Processor name.
---@field CPUCount integer Number of logical CPUs.
---@field MinTemp number Lower temperature bound.
---@field MaxTemp number Upper temperature bound.
---@field GraphMain PieGraph|nil Aggregate CPU ring.
---@field GraphLine LineGraph|nil CPU utilization history.
---@field GraphsSmall PieGraph[]|nil Per-core rings.
---@field private _configSmallGraph table|nil Per-core graph configuration.
CPU = { CPUName = "", GraphMain = nil, CPUCount = 1, MinTemp = 30, MaxTemp = 95, _configSmallGraph = nil }
CPU.__index = CPU

--- Initializes the CPU name, utilization and temperature widget.
---@return CPU instance
function CPU:new()
    local cpu = setmetatable({}, self)
    cpu.CPUName = ReadCli("grep model /proc/cpuinfo | cut -d : -f2 | tail -1 | sed 's/\\s//'") or cpu.CPUName
    cpu.CPUCount = tonumber(ReadCli("lscpu | grep '^CPU(s):' | awk '{print $2}'") or nil) or cpu.CPUCount

    if Config.PieGraph and Config.PieGraph.Graph and Config.PieGraph.Graph.Color then
        local configMainGraph = TableCopy(Config.PieGraph)
        configMainGraph.Graph.Radius = 30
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

    return cpu
end

--- Draws the CPU name, utilization and temperature widget and returns the next vertical position.
---@param cr cairo_t Cairo drawing context.
---@param y number Vertical coordinate in pixels.
---@return number y
function CPU:Display(cr, y)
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

        ---@type (string|Temperature)[]
        local labels = { util .. "%" }
        if Config.PieGraph.Graph.Label and Config.Temperature and Config.Temperature.CPU then
            labels[#labels + 1] = Temperature:new(temp.Current, Config.PieGraph.Graph.Label, self.MaxTemp, self.MinTemp, Config.Temperature.CPU)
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

                    self.GraphsSmall[i]:Draw(cr, dx, dy, usage, usage .. "%")
                end
            end
        end

        y = y + height + spacingY

    end
    if self.GraphLine then
        y = self.GraphLine:Draw(cr, Config.MarginX, y, self:Utilization(0))
    end

    return y
end

--- Reads the utilization of a CPU index through Conky.
---@param cpu integer CPU index; zero denotes aggregate utilization.
---@return number|nil utilization
function CPU:Utilization(cpu)
    return tonumber(conky_parse("${cpu cpu" .. cpu .. "}"))
end

--- Finds the first available AMD or Intel CPU temperature sensor.
---@return CPU_Temperature temperature
function CPU:GetTemperature()
    local profiles = {
        { Chip = "k10temp-",  Label = "Tdie",         Sensor = "temp2" },
        { Chip = "k10temp-",  Label = "Tctl",         Sensor = "temp1" },
        { Chip = "coretemp-", Label = "Package id 0", Sensor = "temp1" }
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
                    Critical = tonumber(sensor[prefix .. "_crit"])
                }
            end
        end
    end

    return { Current = nil, Min = nil, Max = nil, Critical = nil }
end

CPU = CPU:new()

return CPU
