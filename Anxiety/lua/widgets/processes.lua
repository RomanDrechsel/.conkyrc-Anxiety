--- @diagnostic disable: unused-local
--- ProcessInfos
--- @class ProcessInfo
--- @field PID number Process ID.
--- @field Name string Process name.
--- @field CPU number CPU usage in percent.
--- @field Memory number Resident memory in bytes.

--- ColumnInfo
--- @class Column
--- @field X1 number left edge X-coordinate
--- @field X2 number right edge X-coordinate
--- @field MaxChars number? Maximum number of characters to display.

--- all 4 columns infos
--- @class Columns
--- @field Gap number? Gap between columns.
--- @field Name Column left-edge X-Coodinate, width, and max chars of process-name column
--- @field PID Column left-egde X-Coodinate and width of process-pid column
--- @field CPU Column left-edge X-Coodinate and width of process-cpu column
--- @field Mem Column left-edge X-Coodinate and width of process-memory column

--- Displays the highest-ranked processes reported by Conky.
--- @class Processes
--- @field _processes ProcessInfo[] List of process-data if Config.Processes.UseConkyNative is false
--- @field _columns Columns|nil X-Coordinate and width of columns
--- @field _updateTimer Timer|nil Timer to update process-data if Config.Processes.UseConkyNative is false
--- @field _dataFont FontStyle|nil FontStyle to use for process-data
Processes = {}
Processes.__index = Processes

--- Initializes the top processes widget.
--- @return Processes instance
function Processes:new()
    local p = setmetatable({
        _processes = {},
        _columns = nil,
        _dataFont = Config.Text.Info,
    }, self)
    p._updateTimer = (not Config.Processes.UseConkyNative and Timer:new(Config.Processes.UpdateInterval)) or nil
    return p
end

--- Draws the top processes widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function Processes:Display(cr, y)
    local p_config = Config.Processes

    y = Draw:Header(cr, Locale.Processes, y)

    if not self._processes or #self._processes <= 0 then
        -- no data...
        return y
    end

    if not self._columns then
        self._columns = self:_calcColumnsProportionalFont()
    end

    Draw:Font(cr, Config.Text.Label)
    Draw:LeftText(cr, Locale.Name, y)
    Draw:RightText(cr, Locale.PID, y, Config.MarginX + self._columns.PID.X2)
    Draw:RightText(cr, Locale.CPU, y, Config.MarginX + self._columns.CPU.X2)
    _, y = Draw:RightText(cr, Locale.MEM, y, Config.MarginX + self._columns.Mem.X2)

    Draw:Font(cr, self._dataFont)
    if Config.Processes.UseConkyNative then
        for i = 1, 10, 1 do
            if y + GetFontHeight(cr) > conky_window.height then
                -- the next process does not fit on the screen
                break
            end

            local p_name = Trim(conky_parse("${top name " .. i .. " }"))
            p_name = (self._columns.Name.MaxChars and p_name:sub(1, self._columns.Name.MaxChars)) or TrimTextToWidth(cr, p_name, self._columns.Name.X2 - self._columns.Name.X1)

            Draw:LeftText(cr, p_name, y)
            local txt = Trim(conky_parse("${top pid " .. i .. " }")) or "";
            local y1 = select(2, Draw:RightText(cr, txt, y, Config.MarginX + self._columns.PID.X2))
            txt = Trim(conky_parse("${top cpu " .. i .. " }")) or "";
            if txt then
                txt = txt .. "%"
            end
            local y2 = select(2, Draw:RightText(cr, txt, y, Config.MarginX + self._columns.CPU.X2))
            txt = Trim(conky_parse("${top mem_res " .. i .. " }")) or "";
            local y3 = select(2, Draw:RightText(cr, txt, y, Config.MarginX + self._columns.Mem.X2))
            y = math.max(y1, y2, y3)
        end
    else
        for _, process in ipairs(self._processes) do
            -- process name
            local p_name = (self._columns.Name.MaxChars and process.Name:sub(1, self._columns.Name.MaxChars)) or TrimTextToWidth(cr, Trim(process.Name), self._columns.Name.X2 - self._columns.Name.X1)

            Draw:LeftText(cr, p_name, y)

            -- process PID
            local y1 = select(2, Draw:RightText(cr, tostring(process.PID), y, Config.MarginX + self._columns.PID.X2))

            -- proccess CPU usage
            local cpu_txt = string.format("%." .. p_config.Decimals .. "f%%", process.CPU)
            local y2 = select(2, Draw:RightText(cr, cpu_txt, y, Config.MarginX + self._columns.CPU.X2))

            -- process memory usage
            local mem_txt = FormatBytes(process.Memory, 1)
            local y3 = select(2, Draw:RightText(cr, mem_txt, y, Config.MarginX + self._columns.Mem.X2))
            y = math.max(y1, y2, y3)
        end
    end

    return y
end

--- Updates the cached process information.
--- Updates the cached process list.
--- @param cr cairo_t
function Processes:Update(cr)
    if not self._columns then
        self._columns = self:_calcColumns(cr, self._dataFont)
    end

    if not self._updateTimer or not self._updateTimer:Ready() then
        return
    end

    local sort_fields = {
        CPU = "pcpu",
        Memory = "rss",
        PID = "pid",
        Name = "comm",
    }

    local sort = sort_fields[Config.Processes.SortBy] or "pcpu"

    if Config.Processes.Descending then
        sort = "-" .. sort
    end

    self._processes = {}

    local output = ReadCli("LC_ALL=C ps -ww -eo pid=,pcpu=,rss=,exe=,comm= --sort=" .. sort .. " | head -n " .. Config.Processes.MaxProcesses)
    if not output or output == "" then
        return
    end

    for line in output:gmatch("[^\n]+") do
        local pid, cpu, memory, exe, name = Trim(line):match("^%s*(%d+)%s+([%d.]+)%s+(%d+)%s+(%S+)%s+(.+)$")
        if exe and exe ~= "-" and exe ~= "" then
            name = exe:match("([^/]+)$") or name
        end

        if pid and cpu and memory and name then
            self._processes[#self._processes+1] = {
                PID = tonumber(pid) or 0,
                CPU = tonumber(cpu) or 0,
                Memory = tonumber(memory) * 1024,
                Name = name,
            }
        end
    end
end

--- calulates, how many proccesses can be displayed before the bottom edge of the conky window is arrived
--- @private
--- @param cr cairo_t
--- @return integer
function Processes:_maxProcesses(cr)
    -- TODO: use conky_window.height, GetFontSize() and Y offset to calulate how much processes can be displayed
    -- TODO: max.min() with Config.Processes.MaxProcesses
    return Config.Processes.MaxProcesses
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
        -- gap between the columns
        local gap = 5  -- TODO: config option
        -- width of the longest PID
        local maxPID = ReadNumberFromFile("/proc/sys/kernel/pid_max") or 4194304
        local pidWidth = TextWidth(cr, tostring(maxPID))
        -- width of the longest CPU usage (100.0%)
        local cpuWidth = TextWidth(cr, string.format("%." .. Config.Processes.Decimals .. "f%%", 100))
        -- width of the longest memory usage (500.0GiB)
        local memWidth = TextWidth(cr, FormatBytes(500 * 1024 ^ 3))
        -- width of the process Name
        local nameWidth = conky_window.width - (2 * Config.MarginX) - (3 * gap) - pidWidth - cpuWidth - memWidth
        -- maximum length of a process Name
        local maxNameChars = GetMaxCharacters(cr, nameWidth)

        if prev_font then
            Draw:Font(cr, prev_font)
        end

        return {
            Gap = gap,
            Name = {
                X1 = 0,
                X2 = nameWidth,
                MaxChars = maxNameChars,
            },
            PID = {
                X1 = nameWidth + gap,
                X2 = nameWidth + gap + pidWidth,
            },
            CPU = {
                X1 = nameWidth + pidWidth + (2 * gap),
                X2 = nameWidth + pidWidth + (2 * gap) + cpuWidth,
            },
            Mem = {
                X1 = nameWidth + pidWidth + cpuWidth + (3 * gap),
                X2 = nameWidth + pidWidth + cpuWidth + (3 * gap) + memWidth,
            },
        }
    else
        return self:_calcColumnsProportionalFont()
    end
end

--- calculates the width of each column by using proportions of the window width
--- @return Columns columns
function Processes:_calcColumnsProportionalFont()
    local gap = 5
    local column_width = ((conky_window.width - (2 * Config.MarginX)) / 5) + gap
    local column_width_processes = conky_window.width - (2 * Config.MarginX) - (3 * column_width)
    return {
        Gap = 5,
        Name = {
            X1 = 0,
            X2 = column_width_processes,
            MaxChars = nil,
        },
        PID = {
            X1 = Config.MarginX + column_width_processes + column_width,
            X2 = Config.MarginX + column_width_processes + (2 * column_width),
        },
        CPU = {
            X1 = Config.MarginX + column_width_processes + (2 * column_width),
            X2 = Config.MarginX + column_width_processes + (3 * column_width),
        },
        Mem = {
            X1 = Config.MarginX + column_width_processes + (3 * column_width),
            X2 = Config.MarginX + column_width_processes + (4 * column_width),
        },
    }
end

Processes = Processes:new()

return Processes
