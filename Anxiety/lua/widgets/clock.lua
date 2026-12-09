--- Displays the localized clock and date.
---@class Clock
Clock = {}

--- Draws the clock and date widget and returns the next vertical position.
---@param cr cairo_t Cairo drawing context.
---@param y number Vertical coordinate in pixels.
---@return number y
function Clock:Display(cr, y)
    os.setlocale(Locale.Locale, "all")
    if Config.Clock then
        Draw:Font(cr, Config.Clock)
        _, y = Draw:CenterText(cr, tostring(os.date(Locale.Clock)), y)
    end

    if Config.Date then
        Draw:Font(cr, Config.Date)
        y = y + 8
        _, y = Draw:CenterText(cr, tostring(os.date(Locale.Date)), y)
    end

    return y
end
