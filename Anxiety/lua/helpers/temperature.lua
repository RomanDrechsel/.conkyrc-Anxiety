--- Formats and colors a temperature using configurable thresholds.
--- @class Temperature : Drawable
--- @field Value number|nil Temperature in degrees Celsius.
--- @field Max number Upper operating threshold in Celsius.
--- @field Warning number Early warning threshold in Celsius.
--- @field Critical number Critical threshold in Celsius.
--- @field Font FontStyle|nil Font style.
--- @field Colors TemperatureColorsProfile|nil Temperature color profile.
--- @field Decimals integer|nil Number of decimal places to display.
--- @field private _formatedTemperature string|nil Formatted temperature string
Temperature = {}
Temperature.__index = Temperature

--- Checks for a finite, physically plausible temperature in Celsius.
--- @param value number|nil
--- @return boolean
local function validTemperature(value)
    return type(value) == "number" and value == value and value > -273.15 and value < 1000
end

--- Checks an upper hardware threshold (rejects unavailable sensor sentinels).
--- @param value number|nil
--- @return boolean
local function validLimit(value)
    return value ~= nil and validTemperature(value) and value > 0 and value <= 250
end

--- Creates a temperature indicator. Existing six-argument calls remain valid.
--- @param value number|string|nil Temperature in degrees Celsius.
--- @param font FontStyle|nil Font style; nil leaves the current font unchanged.
--- @param max number|string|nil Upper operating threshold in Celsius.
--- @param colors TemperatureColorsProfile|nil Temperature color profile.
--- @param decimals integer|nil Number of decimal places to display.
--- @param warning number|string|nil Early warning threshold in Celsius.
--- @param critical number|string|nil Critical threshold in Celsius.
--- @return Temperature instance
function Temperature:new(value, font, max, colors, decimals, warning, critical)
    max = tonumber(max)
    critical = tonumber(critical)
    warning = tonumber(warning)

    if not max or not validLimit(max) then
        max = validLimit(critical) and critical or 100
    end
    --- @cast max number
    if not critical or not validLimit(critical) then
        -- Legacy callers may already pass a hardware critical limit as Max.
        critical = max
    end
    --- @cast critical number
    max = math.min(max, critical)
    if not warning or not validLimit(warning) or warning >= max then
        warning = math.max(max * 0.5, max - 10)
    end

    return setmetatable({
        Value = tonumber(value),
        Max = max,
        Warning = warning,
        Critical = critical,
        Font = font or Draw:CurrentFont() or Theme.Text.Info,
        Colors = colors,
        Decimals = decimals,
        _formatedTemperature = nil,
    }, self)
end

--- Returns the current thermal state, independent of display units and Min.
--- @return TemperatureState
function Temperature:GetState()
    if not self.Value then
        return "nil"
    elseif not validTemperature(self.Value) then
        return "invalid"
    elseif self.Value >= self.Critical then
        return "critical"
    elseif self.Value >= self.Max then
        return "high"
    elseif self.Value >= self.Warning then
        return "warning"
    end
    return "normal"
end

--- Formats Celsius input in the selected unit and limits decimal precision.
--- @param value number|string|nil Temperature in degrees Celsius.
--- @param unit SupportedTemperatureUnit|nil Output unit; nil uses configuration.
--- @param precision integer|nil number of decimal places, if not specified or < 0, default value is 0
--- @return string text
function Temperature:FormatValue(value, unit, precision)
    if self._formatedTemperature then
        return self._formatedTemperature
    end

    value = tonumber(value)
    if not value or validTemperature(value) == false then
        return Locale.NA
    end

    precision = precision and precision >= 0 and precision or 0

    unit = unit or Config.TemperatureUnit
    if unit ~= "F" and unit ~= "K" then
        unit = "C"
    end

    local unitinfo = {
        C = { Unit = "°C", Calc = function(val) return val end },
        F = { Unit = "°F", Calc = function(val) return (val * 1.8) + 32 end },
        K = { Unit = "K", Calc = function(val) return val + 273.15 end },
    }

    for key, info in pairs(unitinfo) do
        if key == unit then
            local number = info.Calc(value)
            return FormatNumber(number, precision) .. info.Unit
        end
    end

    return FormatNumber(value, precision) .. " °C"
end

local stateColors = { normal = "NormalColor", warning = "WarningColor", high = "HighColor", critical = "CriticalColor" }
--- Selects the explicit color for the current thermal state.
--- @private
--- @return string|nil color
function Temperature:_getColor()
    local profile = self.Colors
    if not profile then
        return Theme.Text.Info.FontColor
    end

    local state = self:GetState()
    if state == "nil" then
        return profile.NilColor
    elseif state == "invalid" then
        return profile.InvalidColor
    end

    local color = profile[stateColors[state]]
    if color and IsHexColor(color) then
        return color
    end
    return profile.DefaultColor
end

--- Returns the FontStyle for displaying the temperature
--- @private
--- @param font FontStyle? optional font to overwrite the temperature.Font
--- @return FontStyle
function Temperature:_getFont(font)
    local baseFont = font or self.Font or Draw:CurrentFont() or Theme.Text.Info
    local color = self:_getColor()
    if not color then
        return baseFont
    end
    return TableMerge(baseFont, { FontColor = color })
end

--- returns the formatted temperature as a string.
--- @return string
function Temperature:GetText()
    local value = tonumber(self.Value)
    if value ~= nil and validTemperature(value) then
        return self:FormatValue(value, nil, self.Decimals)
    end

    return Locale.NA
end

--- returns the height and the width of the text in pixels.
--- @private
--- @param cr cairo_t Cairo drawing context.
--- @return cairo_text_extents_t extents
function Temperature:_extents(cr, font)
    local prev_font = Draw:Font(cr, self:_getFont(font or Draw:CurrentFont()))

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, self:GetText(), extents)

    if prev_font then
        Draw:Font(cr, prev_font)
    end

    return extents
end

--- Draws the formatted temperature at the specified point.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @return BoundingBox bounding box of the drawn text.
function Temperature:Draw(cr, x, y)
    local prev_font = Draw:Font(cr, self:_getFont())
    local bb = Draw:Text(cr, self:GetText(), x, y)

    if prev_font then
        Draw:Font(cr, prev_font)
    end
    return bb
end

--- draw the temperature at the left margin
--- @param cr cairo_t Cairo drawing context.
--- @param y number upper edge coordinate in pixels.
--- @return BoundingBox bounding box of the drawn text.
function Temperature:LeftDraw(cr, y)
    return self:Draw(cr, Theme.MarginX, y)
end

--- draw the temperature at the center of current row
--- @param cr cairo_t Cairo drawing context.
--- @param y number upper edge coordinate in pixels.
--- @param offset_x number|nil horizontal offset in pixels.
--- @return BoundingBox bounding box of the drawn text.
function Temperature:CenterDraw(cr, y, offset_x)
    if not offset_x then
        offset_x = 0
    end
    local extents = self:_extents(cr)
    local x = (conky_window.width / 2) - (extents.width / 2) + offset_x
    return self:Draw(cr, x, y)
end

--- draw the temperature at the right edge of current row
--- @param cr cairo_t Cairo drawing context.
--- @param y number upper edge coordinate in pixels.
--- @param right_x number|nil right edge coordinate in pixels.
--- @return BoundingBox bounding box of the drawn text.
function Temperature:RightDraw(cr, y, right_x)
    local extents = self:_extents(cr)

    if not right_x then
        right_x = conky_window.width - Theme.MarginX
    end

    local x = right_x - extents.width
    return self:Draw(cr, x, y)
end

--- draw the temperature centered on the given point
--- @param cr cairo_t Cairo drawing context.
--- @param cx number x coordinate of the center point in pixels.
--- @param cy number y coordinate of the center point in pixels.
--- @return BoundingBox bounding box of the drawn text.
function Temperature:PointDraw(cr, cx, cy)
    local extents = self:_extents(cr)

    local x = cx - extents.width / 2
    local y = cy - GetTextHeight(cr, self:_getFont()) / 2
    return self:Draw(cr, x, y)
end

--- Checks whether a temperature has no assigned value.
--- If no temperature is supplied, the current instance is checked.
--- @param temp? Temperature The temperature to check. Defaults to self.
--- @return boolean empty True if the temperature has no value, false otherwise.
function Temperature:IsEmpty(temp)
    temp = temp or self
    return temp.Value == nil
end
