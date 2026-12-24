--- Displays the localized clock and date.
--- @class Clock
Clock = {}
Clock.__index = Clock

function Clock:new()
    local c = setmetatable({}, self)
    return c
end

--- Draws the clock and date widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function Clock:Display(cr, y)
    os.setlocale(Locale.Locale, "all")
    if Theme.Clock then
        Draw:Font(cr, Theme.Clock)
        _, y = Draw:CenterText(cr, tostring(os.date(Locale.ClockFormat)), y)
    end

    if Theme.Date then
        Draw:Font(cr, Theme.Date)
        y = y + 8
        _, y = Draw:CenterText(cr, tostring(os.date(Locale.DateFormat)), y)
    end

    return y
end

Clock:new()

return Clock
