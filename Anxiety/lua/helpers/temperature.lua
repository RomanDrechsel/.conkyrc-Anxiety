Temperature = {
    Max = 100,
    Min = 0,
    Font = Config.Text.Info,
    Colors = Config.Temperature.CPU
}

Temperature.__index = Temperature

function Temperature:new(value, font, max, min, colors)
    local o = setmetatable({}, self)

    o.Value = tonumber(value)
    o.Max = tonumber(max) or self.Max
    o.Min = tonumber(min) or self.Min
    o.Font = font or self.Font
    o.Colors = colors or self.Colors

    return o
end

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

function Temperature:Draw(cr, x, y)
    local value = tonumber(self.Value)
    local text = Locale.NA or "-"

    if value and value == value and math.abs(value) < math.huge then
        text = string.format("%.0f °C", value)
    end

    local font = TableMerge(self.Font, {
        FontColor = self:GetColor()
    })
    Draw:Font(cr, font)
    return Draw:PointText(cr, text, x, y)
end
