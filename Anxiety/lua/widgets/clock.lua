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
    local theme = Theme.Clock

    if not theme or (not theme.TimeFont and not theme.DateFont) then
        return y
    end

    y = y + (theme.MarginTop or Theme.Padding or 0)

    os.setlocale(Locale.Locale, "all")
    if theme.TimeFont then
        Draw:Font(cr, theme.TimeFont)
        y = Draw:CenterText(cr, tostring(os.date((Config.Clock and Config.Clock.TimeFormatOverride) or Locale.ClockWidget_TimeFormat or "%I:%M:%S%p")), y):GetBottom()

        if theme.DateFont then
            y = y + (theme.Padding or Theme.Padding or 0)
        end
    end

    if theme.DateFont then
        Draw:Font(cr, theme.DateFont)
        y = Draw:CenterText(cr, tostring(os.date((Config.Clock and Config.Clock.DateFormatOverride) or Locale.ClockWidget_DateFormat or "%A, %B %d. %Y")), y):GetBottom()
    end

    y = y + (theme.MarginBottom or Theme.Padding or 0)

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
