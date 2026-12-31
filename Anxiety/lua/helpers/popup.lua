--- Defines the lifetime unit of a popup.
--- @alias PopupDurationUnit "seconds"|"ticks"

--- @alias PopupIcon "success"|"error"|"warning"|"info"

--- @type table<PopupIcon, { Symbol: string, Color: string }>
local popupIcons = {
    success = { Symbol = "✓", Color = "#22C55E" },
    error = { Symbol = "✗", Color = "#EF4444" },
    warning = { Symbol = "⚠", Color = "#F59E0B" },
    info = { Symbol = "ℹ", Color = "#55E6FF" },
}

--- Displays a temporary notification inside the Conky window.
--- @class Popup
--- @field private _x number
--- @field private _y number
--- @field private _text string|nil
--- @field private _icon PopupIcon|nil The optional popup icon.
--- @field private _duration number
--- @field private _durationUnit PopupDurationUnit
--- @field private _expiresAt number|nil
--- @field private _remainingTicks number
--- @field private _offset number
--- @field private _closeOnClick boolean
--- @field private _clickActionHandler string|nil
Popup = {}
Popup.__index = Popup

--- @type Popup[]
local activePopups = {}

--- Creates a popup instance.
--- @param close_on_click? boolean Whether to close the popup when clicked. default is true
--- @return Popup
function Popup:new(close_on_click)
    return setmetatable({
        _x = 0,
        _y = 0,
        _text = nil,
        _icon = nil,
        _duration = 2,
        _durationUnit = "seconds",
        _expiresAt = nil,
        _remainingTicks = 0,
        _padding = 8,
        _margin = 4,
        _offset = 10,
        _closeOnClick = close_on_click ~= false,
        _clickActionHandler = nil,
    }, Popup)
end

--- Opens a popup at the supplied position.
--- Automatically registers the popup for centralized rendering.
--- @param x number Horizontal anchor coordinate.
--- @param y number Vertical anchor coordinate.
--- @param text string|number Text to display.
--- @param icon? PopupIcon Optional icon displayed next to the text.
--- @param duration? number Popup lifetime. Defaults to 5.
--- @param durationUnit? PopupDurationUnit Lifetime unit. Defaults to seconds.
function Popup:Show(x, y, text, icon, duration, durationUnit)
    if IsEmpty(text) then
        return
    end
    self._x = x
    self._y = y
    self._text = tostring(text)
    self._icon = icon
    self._duration = math.max(0, duration or 5)
    self._durationUnit = durationUnit or "seconds"

    if self._durationUnit == "ticks" then
        self._remainingTicks = math.ceil(self._duration)
        self._expiresAt = nil
    else
        self._expiresAt = os.time() + self._duration
        self._remainingTicks = 0
    end

    self:_register()
end

--- Closes the popup and removes it from centralized rendering.
function Popup:Close()
    self._text = nil
    self._icon = nil
    self._expiresAt = nil
    self._remainingTicks = 0
    if self._clickActionHandler then
        if MouseManager:Unregister(self._clickActionHandler) then
            self._clickActionHandler = nil
        end
    end

    self:_unregister()
end

--- Checks whether the popup is currently visible.
--- @return boolean visible
function Popup:IsVisible()
    if self._text == nil then
        return false
    end

    if self._durationUnit == "ticks" then
        return self._remainingTicks > 0
    end

    return self._expiresAt ~= nil and os.time() < self._expiresAt
end

--- Updates the popup lifetime and closes expired popups.
--- Must be called once per Conky update tick.
function Popup:Update()
    if self._durationUnit == "ticks" then
        self._remainingTicks = math.max(0, self._remainingTicks - 1)
    end

    if not self:IsVisible() then
        self:Close()
    end
end

--- Draws the popup with automatic text wrapping and dynamic dimensions.
--- @param cr cairo_t Cairo drawing context.
--- @return BoundingBox box The bounding box of the popup.
function Popup:Draw(cr)
    if not self:IsVisible() or not conky_window then
        return BoundingBox:Empty()
    end

    local popupMargin = Theme.Popup and Theme.Popup.Margin or 4
    local popupPadding = Theme.Popup and Theme.Popup.Padding or 8
    local popupBorderRadius = Theme.Popup and Theme.Popup.BorderRadius or 0
    local popupBackground = Theme.Popup and Theme.Popup.Background or "#101D2E"
    local popupBorder = Theme.Popup and Theme.Popup.Border or { Color = "#55E6FF", LineWidth = 1 }
    local popupFont = Theme.Popup and Theme.Popup.Text or Theme.Text.Info

    cairo_save(cr)

    local previousFont = Draw:Font(cr, popupFont)

    local extents = cairo_text_extents_t:create()
    local fontExtents = cairo_font_extents_t:create()
    cairo_font_extents(cr, fontExtents)

    local lineHeight = fontExtents.ascent + fontExtents.descent
    local iconSpacing = 6
    local iconWidth = 0
    local iconHeight = 0
    local icon = self._icon and popupIcons[self._icon]

    -- Measure the icon.
    if icon then
        cairo_text_extents(cr, icon.Symbol, extents)
        iconWidth = extents.width + iconSpacing
        iconHeight = extents.height
    end

    -- Calculate the available width for the text.
    local availableWidth = conky_window.width - popupMargin * 2 - popupPadding * 2 - iconWidth

    if availableWidth <= 0 then
        if previousFont then
            Draw:Font(cr, previousFont)
        end

        cairo_restore(cr)
        return BoundingBox:Empty()
    end

    -- Wrap the text and measure all resulting lines.
    local lines = WrapTextToWidth(cr, self._text or "", availableWidth)
    local textWidth = 0

    for _, line in ipairs(lines) do
        cairo_text_extents(cr, line, extents)
        textWidth = math.max(textWidth, extents.width)
    end

    local textHeight = lineHeight * #lines + math.max(0, #lines - 1)

    -- Calculate the complete popup dimensions.
    local width = textWidth + iconWidth + popupPadding * 2
    local height = math.max(textHeight, iconHeight) + popupPadding * 2

    -- Calculate the popup position.
    local x = self._x - width / 2
    local y = self._y + self._offset

    if y + height > conky_window.height - popupMargin then
        y = self._y - height - self._offset
    end

    -- Keep the popup within the window boundaries where possible.
    x = Clamp(x, popupMargin, math.max(popupMargin, conky_window.width - width - popupMargin))
    y = Clamp(y, popupMargin, math.max(popupMargin, conky_window.height - height - popupMargin))

    -- Draw the background and border.
    Draw:FillRect(cr, x, y, width, height, popupBackground, popupBorderRadius)
    Draw:Rect(cr, x, y, width, height, popupBorder.LineWidth, popupBorder.Color, popupBorderRadius)

    local textX = x + popupPadding + iconWidth
    local textY = y + (height - textHeight) / 2

    -- draw the icon
    if icon and lines[1] then
        Draw:Font(cr, popupFont)

        local textExtents = cairo_text_extents_t:create()
        local iconExtents = cairo_text_extents_t:create()

        cairo_text_extents(cr, lines[1], textExtents)
        cairo_text_extents(cr, icon.Symbol, iconExtents)

        local iconY = textY + textExtents.y_bearing - iconExtents.y_bearing + (textExtents.height - iconExtents.height) / 2

        Draw:Color(cr, icon.Color)
        Draw:Text(cr, icon.Symbol, x + popupPadding, iconY)
    end

    -- Draw all text lines.
    Draw:Font(cr, popupFont)

    for i, line in ipairs(lines) do
        Draw:Text(cr, line, textX, textY + (i - 1) * lineHeight)
    end

    if previousFont then
        Draw:Font(cr, previousFont)
    end

    cairo_restore(cr)

    return BoundingBox:new(x, y, width, height)
end

--- Draws all active popups in their stacking order.
--- @param cr cairo_t Cairo drawing context.
function Popup:DrawAll(cr)
    for _, popup in ipairs(activePopups) do
        cairo_save(cr)
        cairo_new_path(cr)

        popup:Draw(cr)

        cairo_new_path(cr)
        cairo_restore(cr)
    end
end

--- Updates the lifetime of all active popups.
function Popup:UpdateAll()
    for i = #activePopups, 1, -1 do
        activePopups[i]:Update()
    end
end

--- Closes all currently active popups.
function Popup:CloseAll()
    for i = #activePopups, 1, -1 do
        activePopups[i]:Close()
    end
end

--- Removes a popup from the active popup list.
--- @private
function Popup:_unregister()
    for i = #activePopups, 1, -1 do
        if activePopups[i] == self then
            table.remove(activePopups, i)
            return
        end
    end
end

--- Registers the popup as the topmost active popup.
--- @private
function Popup:_register()
    self:_unregister()

    activePopups[#activePopups+1] = self
end
