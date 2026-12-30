--- Displays physical memory and swap usage.
--- @class RAM : IWidget
--- @field _memTotal number|nil Total RAM bytes.
--- @field _memUsed number|nil Used RAM bytes.
--- @field _swapTotal number|nil Total swap bytes.
--- @field _swapUsed number|nil Used swap bytes.
--- @field _graphLine LineGraph|nil RAM utilization history.
RAM = {}
RAM.__index = RAM

--- Initializes the memory and swap usage widget.
--- @return RAM instance
function RAM:new()
    local ram = setmetatable({
        _memTotal = -1,
        _memUsed = -1,
        _swapTotal = -1,
        _swapUsed = -1,
        _graphLine = nil,
    }, self)

    if Theme.LineGraph and Theme.LineGraph.Graph and Theme.LineGraph.Graph.LineColor and Theme.LineGraph.Graph.LineWidth and Theme.LineGraph.Graph.LineWidth > 0 then
        self._graphLine = LineGraph:new({
            MaxSamples = Config.RAM.LineGraphMaxSamples,
        }, nil, 70)
    end
    return ram
end

--- Refreshes RAM and swap byte counts using free.
function RAM:Update()
    local pipe = ReadCli("LANG=C && free -b")
    if pipe then
        local mem_total, mem_used, _, _, _, _ = pipe:match("Mem:%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)")
        local swap_total, swap_used, _ = pipe:match("Swap:%s+(%d+)%s+(%d+)%s+(%d+)")

        if mem_total then
            self._memTotal = tonumber(mem_total)
        end
        if mem_used then
            self._memUsed = tonumber(mem_used)
        end
        if swap_total then
            self._swapTotal = tonumber(swap_total)
        end
        if swap_used then
            self._swapUsed = tonumber(swap_used)
        end
    end
end

--- Draws the memory and swap usage widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function RAM:Display(cr, y)
    local padding = Theme.Padding or 0
    y = Draw:Header(cr, Locale.RAMWidget, y):GetBottom()
    y = y + padding

    if self._graphLine and self._memUsed and self._memTotal and self._memTotal > 0 then
        y = self._graphLine:Draw(cr, Theme.MarginX, y, self._memUsed / self._memTotal * 100):GetBottom()
        y = y + padding
    end

    local usage = self:_formatUsage()
    if usage then
        Draw:Font(cr, Theme.Text.Label)
        local bbLeft = Draw:LeftText(cr, Locale.RAMWidget_Memory, y)

        Draw:Font(cr, Theme.Text.Info)
        local bbCenter = Draw:CenterText(cr, usage, y)
        local bbRight = Draw:RightText(cr, self:_formatUsagePercentage(), y)
        y = BoundingBox:GetBottom(bbLeft, bbCenter, bbRight)
        y = y + padding
    end

    local swap = self:_formatUsageSwap()
    if swap then
        Draw:Font(cr, Theme.Text.Label)
        local bbLeft = Draw:LeftText(cr, Locale.RAMWidget_Swap, y)

        Draw:Font(cr, Theme.Text.Info)
        local bbCenter = Draw:CenterText(cr, swap, y)
        local bbRight = Draw:RightText(cr, self:_formatPercentageSwap(), y)
        y = BoundingBox:GetBottom(bbLeft, bbCenter, bbRight)
        y = y + padding
    end

    return y
end

--- Returns the widget definition and its requirements.
--- @return WidgetDefinition
function RAM:GetDefinition()
    return {
        ConfigName = "RAM",
        Dependencie = {
            "graphs.linegraph",
        },
    }
end

--- Formats RAM capacity when available.
--- @private
--- @return string|nil text
function RAM:_formatUsage()
    local used = nil
    local size = nil
    if self._memUsed and self._memUsed > 0 then
        used = FormatBytes(self._memUsed, Config.RAM.MemoryUsagePrecisions)
    end
    if used and self._memTotal and self._memTotal > 0 then
        size = FormatBytes(self._memTotal, Config.RAM.MemoryUsagePrecisions)
    end

    if used and size then
        return used .. " / " .. size
    elseif used then
        return used
    elseif size then
        return size
    end
    return nil
end

--- Formats the RAM usage percentage or an empty string.
--- @private
--- @return string text
function RAM:_formatUsagePercentage()
    if self._memTotal and self._memTotal > 0 and self._memUsed and self._memUsed >= 0 then
        return FormatPercentage(self._memUsed / self._memTotal * 100, Config.RAM.MemoryPercentagePrecision or 1)
    end
    return ""
end

--- Formats swap capacity when available.
--- @private
--- @return string|nil text
function RAM:_formatUsageSwap()
    local used = nil
    local size = nil
    if self._swapTotal and self._swapTotal > 0 then
        size = FormatBytes(self._swapTotal, Config.RAM.MemoryUsagePrecisions)
    end
    if size and self._swapUsed and self._swapUsed > 0 then
        used = FormatBytes(self._swapUsed, Config.RAM.MemoryUsagePrecisions)
    end

    if used and size then
        return string.format("%s / %s", used, size)
    elseif used then
        return used
    elseif size then
        return size
    end
    return nil
end

--- Formats the swap usage percentage or an empty string.
--- @private
--- @return string text
function RAM:_formatPercentageSwap()
    if self._swapTotal and self._swapTotal > 0 and self._swapUsed and self._swapUsed >= 0 then
        return FormatPercentage(self._swapUsed / self._swapTotal * 100, Config.RAM.MemoryPercentagePrecision or 1)
    end
    return ""
end

return RAM
