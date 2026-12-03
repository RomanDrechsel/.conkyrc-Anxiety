Processes = {}

function Processes:new()
    return self
end

function Processes:Display(cr, y)
    y = Draw:Header(cr, Locale.Processes, y)

    local  = (conky_window.width - (2 * Config.MarginX)) / 5

    Draw:Font(cr, Config.Text.Label)
    Draw:Text(cr, Locale.Name, Config.MarginX, y)
    Draw:RightText(cr, Locale.PID, y, Config.MarginX + (3 * column_width))
    Draw:RightText(cr, Locale.CPU, y, Config.MarginX + (4 * column_width))
    _, y = Draw:RightText(cr, Locale.MEM, y, Config.MarginX + (5 * column_width))

    local p_name_width = column_width * 2

    Draw:Font(cr, Config.Text.Info)
    for i = 1, 10, 1 do
        if y + GetFontHeight(cr) > conky_window.height then
            break
        end

        local p_name = TrimTextToWidth(cr, conky_parse("${top name " .. i .. " }"), p_name_width)

        Draw:LeftText(cr, p_name, Config.MarginX, y)
        Draw:RightText(cr, Trim(conky_parse("${top pid " .. i .. " }")), y, Config.MarginX + (3 * width))
        Draw:RightText(cr, Trim(conky_parse("${top cpu " .. i .. " }")) .. "%", y, Config.MarginX + (4 * width))
        _, y = Draw:RightText(cr, Trim(conky_parse("${top mem_res " .. i .. " }")), y, Config.MarginX + (5 * width))
    end

    return y
end

Processes:new()
