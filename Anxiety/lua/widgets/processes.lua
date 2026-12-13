--- ProcessInfos
--- @class ProcessInfo
--- @field PID number Process ID.
--- @field Name string Process name.
--- @field CPU number CPU usage in percent.
--- @field Memory number Resident memory in bytes.

--- Displays the highest-ranked processes reported by Conky.
--- @class Processes
--- @field _processes ProcessInfo[]
--- @field _updateTimer Timer
Processes = {}
Processes.__index = Processes

--- Initializes the top processes widget.
--- @return Processes instance
function Processes:new()
    local p = setmetatable({
        _processes = {},
    }, self)
    p._updateTimer = Timer:new(Config.Processes.UpdateInterval)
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

    local column_width = ((conky_window.width - (2 * Config.MarginX)) / 5) + 10
    local column_width_processes = conky_window.width - (2 * Config.MarginX) - (3 * column_width)

    Draw:Font(cr, Config.Text.Label)
    Draw:LeftText(cr, Locale.Name, y)
    Draw:RightText(cr, Locale.PID, y, Config.MarginX + column_width_processes + column_width)
    Draw:RightText(cr, Locale.CPU, y, Config.MarginX + column_width_processes + (2 * column_width))
    _, y = Draw:RightText(cr, Locale.MEM, y, Config.MarginX + column_width_processes + (3 * column_width))

    local p_name_width = column_width * 2

    Draw:Font(cr, Config.Text.Info)
    if false then
        for i = 1, 10, 1 do
            if y + GetFontHeight(cr) > conky_window.height then
                break
            end

            local p_name = TrimTextToWidth(cr, Trim(conky_parse("${top name " .. i .. " }")), p_name_width)

            Draw:LeftText(cr, p_name, y)
            local txt = Trim(conky_parse("${top pid " .. i .. " }")) or "";
            local _, y1 = Draw:RightText(cr, txt, y, Config.MarginX + column_width_processes + column_width)
            txt = Trim(conky_parse("${top cpu " .. i .. " }")) or "";
            if txt then
                txt = txt .. "%"
            end
            local _, y2 = Draw:RightText(cr, txt, y, Config.MarginX + column_width_processes + (2 * column_width))
            txt = Trim(conky_parse("${top mem_res " .. i .. " }")) or "";
            local _, y3 = Draw:RightText(cr, txt, y, Config.MarginX + column_width_processes + (3 * column_width))  -- TODO: create a function to calc the position of the text, don't calc it over and over again --> Make calc depends on TextWidth of maximum text length possible
            y = math.max(y1, y2, y3)
        end
    end

    if true then
        for _, process in ipairs(self._processes) do
            -- process name
            local p_name = TrimTextToWidth(cr, Trim(process.Name), p_name_width)
            Draw:LeftText(cr, p_name, y)

            -- process PID
            local y1 = select(2, Draw:RightText(cr, tostring(process.PID), y, Config.MarginX + column_width_processes + column_width))

            -- proccess CPU usage
            local cpu_txt = string.format("%." .. p_config.Decimals .. "f%%", process.CPU)
            local y2 = select(2, Draw:RightText(cr, cpu_txt, y, Config.MarginX + column_width_processes + (2 * column_width)))

            -- process memory usage
            local mem_txt = FormatBytes(process.Memory, 1)
            local y3 = select(2, Draw:RightText(cr, mem_txt, y, Config.MarginX + column_width_processes + (3 * column_width)))
            y = math.max(y1, y2, y3)
        end
    end


    return y
end

--- Updates the cached process information.
--- Updates the cached process list.
function Processes:Update()
    if not self._updateTimer:Ready() then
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

    local output = ReadCli("LC_ALL=C ps -eo pid=,pcpu=,rss=,comm= --sort=" .. sort .. " | head -n " .. Config.Processes.MaxProcesses)
    if not output or output == "" then
        return
    end

    for line in output:gmatch("[^\n]+") do
        local pid, cpu, memory, name = Trim(line):match("^%s*(%d+)%s+([%d.]+)%s+(%d+)%s+(.+)$")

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

Processes = Processes:new()

return Processes
