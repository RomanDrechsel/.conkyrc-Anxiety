--- Defines a normalized temperature color interval.
---@class TemperatureColorRange
---@field Min number|nil Inclusive lower bound.
---@field Max number|nil Exclusive upper bound.
---@field Color string Hexadecimal color.

--- Defines fallback colors and ordered temperature ranges.
---@class TemperatureColorProfile
---@field DefaultColor string Default color.
---@field InvalidColor string Invalid reading color.
---@field Colors TemperatureColorRange[] Ordered color intervals.

--- Formats and colors a temperature using configurable thresholds.
---@class Temperature
---@field Value number|nil Temperature in degrees Celsius.
---@field Max number Upper bound in Celsius.
---@field Min number Lower bound in Celsius.
---@field Font FontStyle Font style.
---@field Colors TemperatureColorProfile Temperature color profile.
Temperature = {
    Value = nil,
    Max = 100,
    Min = 0,
    Font = Config.Text.Info,
    Colors = Config.Temperature and Config.Temperature.CPU

}

Temperature.__index = Temperature

--- Creates a temperature indicator with a font, range and color profile.
---@param value number|string|nil Temperature in degrees Celsius.
---@param font FontStyle|nil Font style; nil leaves the current font unchanged.
---@param max number|string|nil Upper temperature bound in Celsius.
---@param min number|string|nil Lower temperature bound in Celsius.
---@param colors TemperatureColorProfile|nil Temperature color profile.
---@return Temperature instance
function Temperature:new(value, font, max, min, colors)
    local o = setmetatable({}, self)

    o.Value = tonumber(value)
    o.Max = tonumber(max) or self.Max
    o.Min = tonumber(min) or self.Min
    o.Font = font or self.Font
    o.Colors = colors or self.Colors

    return o
end

--- Selects the color for the normalized temperature or an invalid-value fallback.
---@return string color
function Temperature:GetColor()
    local value = tonumber(self.Value)
    local min = tonumber(self.Min)
    local max = tonumber(self.Max)


    -- Validate temperature value.
    if not value or value ~= value or math.abs(value) == math.huge then
        return self.Colors.InvalidColor
    end

    -- Validate temperature range.
    if not min or not max or min ~= min or max ~= max or math.abs(min) == math.huge or math.abs(max) == math.huge or max <= min then
        return self.Colors.DefaultColor
    end

    -- Normalize temperature to a range of 0 to 1.
    local ratio = math.max(0, math.min(1, (value - min) / (max - min)))

    -- Find the matching color range.
    -- Find the matching color range.
    for _, entry in ipairs(self.Colors.Colors or {}) do
        if type(entry) == "table" and IsHexColor(entry.Color) then
            local lower = entry.Min
            local upper = entry.Max

            -- Handle unlimited ranges.
            if lower == nil then
                lower = -math.huge
            end

            if upper == nil then
                upper = math.huge
            end

            -- Validate range and check temperature ratio.
            if type(lower) == "number" and type(upper) == "number" and lower < upper and ratio >= lower and ratio < upper then
                return entry.Color
            end
        end
    end

    return self.Colors.DefaultColor
end

--- Draws the formatted temperature at the specified point.
---@param cr cairo_t Cairo drawing context.
---@param x number Horizontal coordinate in pixels.
---@param y number Vertical coordinate in pixels.
---@return number x
---@return number y
function Temperature:Draw(cr, x, y)
    local value = tonumber(self.Value)
    local text = Locale.NA

    if value and math.abs(value) < math.huge then
        text = FormatTemperature(value, nil, 2) or Locale.NA
    end

    local font = TableMerge(self.Font, {
        FontColor = self:GetColor()
    })
    Draw:Font(cr, font)
    return Draw:PointText(cr, text, x, y)
end
