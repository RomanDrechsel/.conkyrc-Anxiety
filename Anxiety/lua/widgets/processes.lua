--- Displays the highest-ranked processes reported by Conky.
---@class Processes
Processes = {}

--- Initializes the top processes widget.
---@return Processes instance
function Processes:new()
    return self
end

--- Draws the top processes widget and returns the next vertical position.
---@param cr cairo_t Cairo drawing context.
---@param y number Vertical coordinate in pixels.
---@return number y
function Processes:Display(cr, y)
    y = Draw:Header(cr, Locale.Processes, y)

    local column_width = ((conky_window.width - (2 * Config.MarginX)) / 5)
    local column_width_processes = conky_window.width - (2 * Config.MarginX) - (3 * column_width)

    Draw:Font(cr, Config.Text.Label)
    Draw:LeftText(cr, Locale.Name, y)
    Draw:RightText(cr, Locale.PID, y, Config.MarginX + column_width_processes + column_width)
    Draw:RightText(cr, Locale.CPU, y, Config.MarginX + column_width_processes + (2 * column_width))
    _, y = Draw:RightText(cr, Locale.MEM, y, Config.MarginX + column_width_processes + (3 * column_width))

    local p_name_width = column_width * 2

    Draw:Font(cr, Config.Text.Info)
    for i = 1, 10, 1 do
        if y + GetFontHeight(cr) > conky_window.height then
            break
        end

        local p_name = TrimTextToWidth(cr, Trim(conky_parse("${top name " .. i .. " }")), p_name_width)

        Draw:LeftText(cr, p_name, y)
        Draw:RightText(cr, Trim(conky_parse("${top pid " .. i .. " }")), y, Config.MarginX + column_width_processes + column_width)
        Draw:RightText(cr, Trim(conky_parse("${top cpu " .. i .. " }")) .. "%", y, Config.MarginX + column_width_processes + (2 * column_width))
        _, y = Draw:RightText(cr, Trim(conky_parse("${top mem_res " .. i .. " }")), y, Config.MarginX + column_width_processes + (3 * column_width))
    end

    return y
end

Processes:new()

return Processes
