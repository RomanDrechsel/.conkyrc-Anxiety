--- Displays the localized clock and date.
--- @class Clock : IWidget
Clock = {}
Clock.__index = Clock

function Clock:new()
    return setmetatable({}, self)
end

--- Draws the clock and date widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate of the upper edge in pixels.
--- @return number y Vertical coordinate of the lower edge in pixels.
function Clock:Display(cr, y)
    if not Theme.Clock and not Theme.Date then
        return y
    end

    os.setlocale(Locale.Locale, "all")
    if Theme.Clock then
        Draw:Font(cr, Theme.Clock)
        y = Draw:CenterText(cr, tostring(os.date((Config.Clock and Config.Clock.TimeFormatOverride) or Locale.ClockWidget_TimeFormat or "%I:%M:%S%p")), y):GetBottom()
    end

    if Theme.Date then
        Draw:Font(cr, Theme.Date)
        y = y + Theme.Padding
        y = Draw:CenterText(cr, tostring(os.date((Config.Clock and Config.Clock.DateFormatOverride) or Locale.ClockWidget_DateFormat or "%A, %B %d. %Y")), y):GetBottom()
    end

    y = y + (Theme.Padding * 2)

    return y
end

--- Returns the widget definition and its requirements.
--- @return WidgetDefinition
function Clock:GetDefinition()
    return {
        ConfigName = "Clock",
    }
end

return Clock
