--- Displays physical memory and swap usage.
--- @class RAM
--- @field MemTotal number|nil Total RAM bytes.
--- @field MemUsed number|nil Used RAM bytes.
--- @field SwapTotal number|nil Total swap bytes.
--- @field SwapUsed number|nil Used swap bytes.
--- @field GraphLine LineGraph|nil RAM utilization history.
RAM = { MemTotal = -1, MemUsed = -1, SwapTotal = -1, SwapUsed = -1 }

--- Initializes the memory and swap usage widget.
--- @return RAM instance
function RAM:new()
    if Config.LineGraph and Config.LineGraph.Graph and Config.LineGraph.Graph.LineColor
        and Config.LineGraph.Graph.LineWidth and Config.LineGraph.Graph.LineWidth > 0 then
        self.GraphLine = LineGraph:new(Config.LineGraph, nil, 70)
    end
    return self
end

--- Refreshes RAM and swap byte counts using free.
function RAM:Update()
    local pipe = ReadCli("LANG=C && free -b")
    if pipe then
        local mem_total, mem_used, _, _, _, _ = pipe:match("Mem:%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)")
        local swap_total, swap_used, _ = pipe:match("Swap:%s+(%d+)%s+(%d+)%s+(%d+)")

        if mem_total then
            self.MemTotal = tonumber(mem_total)
        end
        if mem_used then
            self.MemUsed = tonumber(mem_used)
        end
        if swap_total then
            self.SwapTotal = tonumber(swap_total)
        end
        if swap_used then
            self.SwapUsed = tonumber(swap_used)
        end
    end
end

--- Draws the memory and swap usage widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function RAM:Display(cr, y)
    y = Draw:Header(cr, Locale.RAMWidget, y)
    if self.GraphLine and self.MemUsed and self.MemTotal and self.MemTotal > 0 then
        y = self.GraphLine:Draw(cr, Config.MarginX, y, self.MemUsed / self.MemTotal * 100)
    end

    local usage = self:Usage()
    if usage then
        Draw:Font(cr, Config.Text.Label)
        local y1 = select(2, Draw:LeftText(cr, Locale.RAMWidget_Memory, y))

        Draw:Font(cr, Config.Text.Info)
        local y2 = select(2, Draw:CenterText(cr, usage, y))
        local y3 = select(2, Draw:RightText(cr, self:Percentage(), y))

        y = math.max(y1, y2, y3)
    end

    local swap = self:UsageSwap()
    if swap then
        Draw:Font(cr, Config.Text.Label)
        local y1 = select(2, Draw:LeftText(cr, Locale.RAMWidget_Swap, y))

        Draw:Font(cr, Config.Text.Info)
        local y2 = select(2, Draw:CenterText(cr, swap, y))
        local y3 = select(2, Draw:RightText(cr, self:PercentageSwap(), y))
        y = math.max(y1, y2, y3)
    end

    return y
end

--- Formats RAM capacity when available.
--- @return string|nil text
function RAM:Usage()
    local used = nil
    local size = nil
    if self.MemUsed and self.MemUsed > 0 then
        used = FormatBytes(self.MemUsed, Config.RAM.MemoryUsagePrecisions)
    end
    if used and self.MemTotal and self.MemTotal > 0 then
        size = FormatBytes(self.MemTotal, Config.RAM.MemoryUsagePrecisions)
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
--- @return string text
function RAM:Percentage()
    if self.MemTotal and self.MemTotal > 0 and self.MemUsed and self.MemUsed >= 0 then
        return FormatPercentage(self.MemUsed / self.MemTotal * 100, Config.RAM.MemoryPercentagePrecision or 1)
    end
    return ""
end

--- Formats swap capacity when available.
--- @return string|nil text
function RAM:UsageSwap()
    local used = nil
    local size = nil
    if self.SwapTotal and self.SwapTotal > 0 then
        size = FormatBytes(self.SwapTotal, Config.RAM.MemoryUsagePrecisions)
    end
    if size and self.SwapUsed and self.SwapUsed > 0 then
        used = FormatBytes(self.SwapUsed, Config.RAM.MemoryUsagePrecisions)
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

--- Formats the swap usage percentage or an empty string.
--- @return string text
function RAM:PercentageSwap()
    if self.SwapTotal and self.SwapTotal > 0 and self.SwapUsed and self.SwapUsed >= 0 then
        return FormatNumber(self.SwapUsed / self.SwapTotal * 100, Config.RAM.MemoryPercentagePrecision or 1) .. "%"
    end
    return ""
end

RAM:new()

return RAM
