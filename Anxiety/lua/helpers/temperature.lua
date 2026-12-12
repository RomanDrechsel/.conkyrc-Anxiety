--- Formats and colors a temperature using configurable thresholds.
---@class Temperature
---@field Value number|nil Temperature in degrees Celsius.
---@field Max number Upper bound in Celsius.
---@field Min number Lower bound in Celsius.
---@field Font FontStyle Font style.
---@field Colors TemperatureProfile Temperature color profile.
Temperature = {}
Temperature.__index = Temperature

--- Creates a temperature indicator with a font, range and color profile.
---@param value number|string|nil Temperature in degrees Celsius.
---@param font FontStyle|nil Font style; nil leaves the current font unchanged.
---@param max number|string|nil Upper temperature bound in Celsius.
---@param min number|string|nil Lower temperature bound in Celsius.
---@param colors TemperatureProfile|nil Temperature color profile.
---@return Temperature instance
function Temperature:new(value, font, max, min, colors)
    local o = setmetatable({
        Value = tonumber(value),
        Max = tonumber(max) or 100,
        Min = tonumber(min) or 0,
        Font = font or Config.Text.Info,
        Colors = colors or nil
    }, self)
    return o
end

--- Selects the color for the normalized temperature or an invalid-value fallback.
---@return string color
function Temperature:GetColor()
    -- Validate temperature value.
    if not self.Value or self.Value ~= self.Value or math.abs(self.Value) == math.huge then
        return self.Colors.InvalidColor
    end

    -- Validate temperature range.
    if not self.Min or not self.Max or self.Min ~= self.Min or self.Max ~= self.Max or math.abs(self.Min) == math.huge or math.abs(self.Max) == math.huge or self.Max <= self.Min then
        return self.Colors.DefaultColor
    end

    -- Normalize temperature to a range of 0 to 1.
    local ratio = math.max(0, math.min(1, (self.Value - self.Min) / (self.Max - self.Min)))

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

--- Returns the FontStyle for displaying the temperature
---@param font FontStyle? optional font to overwrite the temperature.Font
---@return FontStyle
function Temperature:GetFont(font)
    return TableMerge(font or self.Font, {
        FontColor = self:GetColor()
    })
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
    Draw:Font(cr, self:GetFont())
    return Draw:PointText(cr, text, x, y)
end
