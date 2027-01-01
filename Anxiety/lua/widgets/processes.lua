--- ProcessInfos
--- @class ProcessInfo
--- @field PID number Process ID.
--- @field Executable string Full path to executable.
--- @field Name string Process name.
--- @field CPU number CPU usage of this one core in percent
--- @field CPUNormalized number CPU usage in percent, normalized for all cores.
--- @field Memory number Resident memory in bytes.

--- ColumnInfo
--- @class Column
--- @field X1 number left edge X-coordinate
--- @field X2 number right edge X-coordinate
--- @field MaxChars integer? Maximum number of characters to display.

--- all 4 columns infos
--- @class Columns
--- @field Name Column left-edge X-Coodinate, width, and max chars of process-name column
--- @field PID Column left-egde X-Coodinate and width of process-pid column
--- @field CPU Column left-edge X-Coodinate and width of process-cpu column
--- @field Mem Column left-edge X-Coodinate and width of process-memory column

--- @alias ProcessProperty "Name"|"Executable"|"PID" -- process properties, that can be copied to clipboard

--- Displays the highest-ranked processes reported by Conky.
--- @class Processes : IWidget
--- @field private _processes ProcessInfo[] List of process-data if Config.Processes.UseConkyNative is false
--- @field private _lastSnapshot ProcessInfo[]|nil Last processed sample.
--- @field private _cpuStats CPUStats CPU statistics service.
--- @field private _columns Columns|nil X-Coordinate and width of columns
--- @field private _dataFont FontStyle|nil FontStyle to use for process-data
--- @field private _numProcesses integer|nil Number of processes to show
--- @field private _initializationTime integer Initialization timestamp
--- @field private _initializationTimeout integer Maximum initialization time in seconds, after that, an error message will be displayed instead of loading message
--- @field private _rowClickHandlers table<ProcessProperty, string>[] handlers of registered clickAreas for each process-row
Processes = {}
Processes.__index = Processes

--- Initializes the top processes widget.
--- @param services table
--- @return Processes instance
function Processes:new(services)
    return setmetatable({
        _processes = {},
        _lastSnapshot = nil,
        _cpuStats = services.CPUStats,
        _columns = nil,
        _dataFont = Theme.Text.Info,
        _numProcesses = nil,
        _initializationTime = os.time(),
        _initializationTimeout = math.max(5, (Config.Processes.UpdateInterval or 2) * 3),
        _rowClickHandlers = {},
    }, self)
end

--- Draws the top processes widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function Processes:Display(cr, y)
    local padding = Theme.Padding or 0
    y = Draw:Header(cr, Locale.ProcessesWidget, y):GetBottom()

    local status = self:_getStatus()
    if status ~= "ready" then
        local rotate_msg = status == "loading" and Locale.ProcessesWidget_Loading or Locale.ProcessesWidget_NoData

        y = y + math.max(20, padding * 5)
        Draw:InvalidFont(cr, Theme.Text.Special)
        return Draw:RotateText(cr, rotate_msg, nil, y, -25, conky_window.width / 2):GetBottom()
    end


    if not self._columns then
        self._columns = self:_calcColumnsProportionalFont()
    end

    Draw:Font(cr, Theme.Text.Label)
    -- TODO: sort by head on click
    local bbName = Draw:LeftText(cr, Locale.ProcessesWidget_Name, y)
    local bbPID = Draw:RightText(cr, Locale.ProcessesWidget_PID, y, Theme.MarginX + self._columns.PID.X2)
    local bbCPU = Draw:RightText(cr, Locale.ProcessesWidget_CPU, y, Theme.MarginX + self._columns.CPU.X2)
    local bbMem = Draw:RightText(cr, Locale.ProcessesWidget_MEM, y, Theme.MarginX + self._columns.Mem.X2)

    y = BoundingBox:GetBottom(bbName, bbPID, bbCPU, bbMem)

    Draw:Font(cr, self._dataFont)
    for i = 1, self:_maxProcesses(cr, y), 1 do
        if y > conky_window.height then
            -- the next process does not fit on the screen
            break
        end

        local txt_name = ""
        local txt_pid = ""
        local txt_cpu = ""
        local txt_mem = ""

        if Config.Processes.UseConkyNative then
            txt_name = Trim(conky_parse("${top name " .. i .. " }")) or ""
            txt_name = (self._columns.Name.MaxChars and txt_name:sub(1, self._columns.Name.MaxChars)) or TrimTextToWidth(cr, txt_name, self._columns.Name.X2 - self._columns.Name.X1)

            txt_pid = Trim(conky_parse("${top pid " .. i .. " }")) or ""
            if txt_pid == "" or not tonumber(txt_pid) or tonumber(txt_pid) == 0 then
                break
            end
            txt_cpu = Trim(conky_parse("${top cpu " .. i .. " }")) or ""
            if txt_cpu and txt_cpu ~= "" then
                txt_cpu = txt_cpu .. "%"
            end
            txt_mem = Trim(conky_parse("${top mem_res " .. i .. " }")) or ""
        else
            local process = self._processes[i]
            if not process then
                break
            end
            txt_name = process.Name
            if Config.Processes.TrimPaths == false then
                if self._columns.Name.MaxChars then
                    txt_name = txt_name:sub(self._columns.Name.MaxChars * -1)
                end
                txt_name = TrimTextToWidth(cr, Trim(process.Name), self._columns.Name.X2 - self._columns.Name.X1, "…", self._dataFont, true)
            else
                txt_name = txt_name:match("([^/]+)$")
                if self._columns.Name.MaxChars then
                    txt_name = txt_name:sub(1, self._columns.Name.MaxChars)
                end
                txt_name = TrimTextToWidth(cr, Trim(process.Name), self._columns.Name.X2 - self._columns.Name.X1, "…")
            end
            txt_pid = tostring(process.PID)
            txt_cpu = FormatPercentage(Config.Processes and Config.Processes.NormalizeCPUUsage ~= false and process.CPU or process.CPUNormalized, Config.Processes.CPUPrecisions)
            txt_mem = FormatBytes(process.Memory, Config.Processes.MemoryPrecisions or 1)
        end

        local register = false
        if not self._rowClickHandlers[i] then
            self._rowClickHandlers[i] = {}
            register = true
        end

        bbName = Draw:LeftText(cr, txt_name, y)
        if register then
            local bbCellName = BoundingBox:new(self._columns.Name.X1, y, self._columns.Name.X2 - self._columns.Name.X1, bbName.Height)
            local handler = MouseManager:Register(bbCellName, function(event)
                return CopyToClipboard(self:_getProcessProperty(i, "Executable"), event)
            end)
            if handler then
                self._rowClickHandlers[i].Name = handler
            end
        end
        bbPID = Draw:RightText(cr, txt_pid, y, Theme.MarginX + self._columns.PID.X2)
        if register then
            local bbCellPID = BoundingBox:new(self._columns.PID.X1, y, self._columns.PID.X2 - self._columns.PID.X1, bbPID.Height)
            local handler = MouseManager:Register(bbCellPID, function(event)
                return CopyToClipboard(self:_getProcessProperty(i, "PID"), event)
            end)
            if handler then
                self._rowClickHandlers[i].PID = handler
            end
        end
        bbCPU = Draw:RightText(cr, txt_cpu, y, Theme.MarginX + self._columns.CPU.X2)
        bbMem = Draw:RightText(cr, txt_mem, y, Theme.MarginX + self._columns.Mem.X2)
        y = BoundingBox:GetBottom(bbName, bbPID, bbCPU, bbMem)
    end

    if #self._processes > 0 then
        self._initializationTime_Utilization = os.time()
    end

    return y + padding
end

--- Updates the cached process list.
--- @param cr cairo_t
function Processes:Update(cr)
    if not self._columns then
        self._columns = self:_calcColumns(cr, self._dataFont)
    end

    if Config.Processes.UseConkyNative then
        return
    end

    if self._lastSnapshot == self._cpuStats.Processes then
        return
    end
    self._lastSnapshot = self._cpuStats.Processes

    local sortFields = { CPU = "CPU", pcpu = "CPU", Memory = "Memory", rss = "Memory", PID = "PID", pid = "PID", Name = "Name", comm = "Name" }
    local sort = sortFields[Config.Processes.SortBy or "CPU"] or "CPU"
    local descending = Config.Processes.Descending ~= false
    local processes = {}
    for _, process in ipairs(self._cpuStats.Processes) do
        processes[#processes+1] = process
    end
    table.sort(processes, function(a, b)
        if a[sort] == b[sort] then
            return a.PID < b.PID
        end
        if descending then
            return a[sort] > b[sort]
        end
        return a[sort] < b[sort]
    end)
    self._processes = {}
    for i = 1, math.min(#processes, Config.Processes.MaxProcesses or 10) do
        self._processes[i] = processes[i]
    end
end

--- Returns the widget definition and its requirements.
--- @return WidgetDefinition
function Processes:GetDefinition()
    return {
        ConfigName = "Processes",
        Services = {
            "CPUStats",
        },
        Dependencies = {
            "helpers.popup",
        },
    }
end

--- calulates, how many proccesses can be displayed before the bottom edge of the conky window is arrived
--- @private
--- @param cr cairo_t cairo context
--- @param y number? y coordinate of the top edge of the conky window, if nil, the self._numProccesses is returned until y is set
--- @return integer
function Processes:_maxProcesses(cr, y)
    if y then
        local font_height = GetTextHeight(cr, self._dataFont)
        local remainingSpace = conky_window.height - y
        local remaining_lines = math.ceil(remainingSpace / font_height)
        self._numProcesses = math.max(0, math.min(Config.Processes.MaxProcesses or 10, remaining_lines))
    end

    return self._numProcesses or Config.Processes.MaxProcesses or 10
end

--- calculates the width of each column
--- @private
--- @param cr cairo_t
--- @param font FontStyle|nil
--- @return Columns columns
function Processes:_calcColumns(cr, font)
    local prev_font = nil
    if font then
        prev_font = Draw:Font(cr, font)
    end

    if Draw:IsMonospaceFont(cr) then
        -- width of the longest PID
        local maxPID = ReadNumberFromFile("/proc/sys/kernel/pid_max") or 4194304
        local pidWidth = GetTextWidth(cr, tostring(maxPID))
        -- width of the longest CPU usage (100.0%)
        local maxCPU = 100
        if Config.Processes.UseConkyNative or Config.Processes.NormalizeCPUUsage == false then
            maxCPU = 100 * self._cpuStats.CPUCount
        end
        local cpuWidth = GetTextWidth(cr, FormatPercentage(maxCPU, Config.Processes.CPUPrecisions))
        -- width of the longest memory usage (5000.0GiB)
        local memWidth = GetTextWidth(cr, FormatBytes(1000 * 1024 ^ 3, 1))
        -- width of the process Name
        local nameWidth = conky_window.width - (2 * Theme.MarginX) - (3 * Theme.Processes.ColumnsGap) - pidWidth - cpuWidth - memWidth
        -- maximum length of a process Name
        local maxNameChars = GetMaxCharacters(cr, nameWidth)

        if prev_font then
            Draw:Font(cr, prev_font)
        end

        return {
            Name = {
                X1 = 0,
                X2 = nameWidth,
                MaxChars = maxNameChars,
            },
            PID = {
                X1 = nameWidth + Theme.Processes.ColumnsGap,
                X2 = nameWidth + Theme.Processes.ColumnsGap + pidWidth,
            },
            CPU = {
                X1 = nameWidth + pidWidth + (2 * Theme.Processes.ColumnsGap),
                X2 = nameWidth + pidWidth + (2 * Theme.Processes.ColumnsGap) + cpuWidth,
            },
            Mem = {
                X1 = nameWidth + pidWidth + cpuWidth + (3 * Theme.Processes.ColumnsGap),
                X2 = nameWidth + pidWidth + cpuWidth + (3 * Theme.Processes.ColumnsGap) + memWidth,
            },
        }
    else
        return self:_calcColumnsProportionalFont()
    end
end

--- calculates the width of each column by using proportions of the window width
--- @private
--- @return Columns columns
function Processes:_calcColumnsProportionalFont()
    local column_width = ((conky_window.width - (2 * Theme.MarginX)) / 5) + Theme.Processes.ColumnsGap
    local column_width_processes = conky_window.width - (2 * Theme.MarginX) - (3 * column_width)
    return {
        Name = {
            X1 = 0,
            X2 = column_width_processes,
            MaxChars = nil,
        },
        PID = {
            X1 = Theme.MarginX + column_width_processes + column_width,
            X2 = Theme.MarginX + column_width_processes + (2 * column_width),
        },
        CPU = {
            X1 = Theme.MarginX + column_width_processes + (2 * column_width),
            X2 = Theme.MarginX + column_width_processes + (3 * column_width),
        },
        Mem = {
            X1 = Theme.MarginX + column_width_processes + (3 * column_width),
            X2 = Theme.MarginX + column_width_processes + (4 * column_width),
        },
    }
end

--- returns an property of the process in the given line.
--- @private
--- @param line integer Line number of the process.
--- @param field ProcessProperty property to get. @see ProcessProperty
--- @return string|nil property value of the property. @see ProcessProperty
function Processes:_getProcessProperty(line, field)
    if line < 1 or line > #self._processes then
        return nil
    end

    local process = self._processes[line]
    if not process then
        return nil
    end

    local value = process[field]
    if field == "Executable" and (IsEmpty(value) or value == "-") then
        value = process["Name"]
    end

    if field == "Executable" and Config.Processes.TrimPaths ~= false then
        value = string.gsub(value, ".*/", "")
    end
    return value
end

--- Returns the current CPU measurement status.
--- @private
--- @return CPUStatus status
function Processes:_getStatus()
    if #self._processes > 0 then
        return "ready"
    end

    if os.time() - self._initializationTime < self._initializationTimeout then
        return "loading"
    end

    return "error"
end

return Processes
