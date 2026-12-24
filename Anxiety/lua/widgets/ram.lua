--- Displays physical memory and swap usage.
--- @class RAM
--- @field private _memTotal number|nil Total RAM bytes.
--- @field private _memUsed number|nil Used RAM bytes.
--- @field private _swapTotal number|nil Total swap bytes.
--- @field private _swapUsed number|nil Used swap bytes.
--- @field private _gGraphLine LineGraph|nil RAM utilization history.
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
    }, self)

    if Config.LineGraph and Config.LineGraph.Graph and Config.LineGraph.Graph.LineColor and Config.LineGraph.Graph.LineWidth and Config.LineGraph.Graph.LineWidth > 0 then
        ram._gGraphLine = LineGraph:new(Config.LineGraph, nil, 70)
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
    y = Draw:Header(cr, Locale.RAMWidget, y)
    if self._gGraphLine and self._memUsed and self._memTotal and self._memTotal > 0 then
        y = self._gGraphLine:Draw(cr, Config.MarginX, y, self._memUsed / self._memTotal * 100)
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
--- @return string text
function RAM:Percentage()
    if self._memTotal and self._memTotal > 0 and self._memUsed and self._memUsed >= 0 then
        return FormatPercentage(self._memUsed / self._memTotal * 100, Config.RAM.MemoryPercentagePrecision or 1)
    end
    return ""
end

--- Formats swap capacity when available.
--- @return string|nil text
function RAM:UsageSwap()
    local used = nil
    local size = nil
    if self._swapTotal and self._swapTotal > 0 then
        size = FormatBytes(self._swapTotal, Config.RAM.MemoryUsagePrecisions)
    end
    if size and self._swapUsed and self._swapUsed > 0 then
        used = FormatBytes(self._swapUsed, Config.RAM.MemoryUsagePrecisions)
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
    if self._swapTotal and self._swapTotal > 0 and self._swapUsed and self._swapUsed >= 0 then
        return FormatNumber(self._swapUsed / self._swapTotal * 100, Config.RAM.MemoryPercentagePrecision or 1) .. "%"
    end
    return ""
end

RAM = RAM:new()

return RAM
