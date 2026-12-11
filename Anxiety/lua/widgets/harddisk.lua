--- Contains filesystem capacity and percentage.
---@class DiskUsage
---@field size number Total bytes.
---@field used number Used bytes.
---@field percentStr string Usage percentage.

--- Tracks configured filesystem usage and renders storage bars.
---@class Disk
---@field Sensors table|nil Optional sensor data.
---@field Used number Fallback used bytes.
---@field Size number Fallback total bytes.
---@field Percent string Fallback percentage text.
---@field Graphs BarGraph[]|nil Partition usage graphs.
---@field private _df table<string, DiskUsage>|nil Usage by mount point.
Disk = { Sensors = nil, Used = -1, Size = -1, Percent = "" }

--- Initializes the partition usage widget.
---@return Disk instance
function Disk:new()
    return self
end

--- Draws the partition usage widget and returns the next vertical position.
---@param cr cairo_t Cairo drawing context.
---@param y number Vertical coordinate in pixels.
---@return number y
function Disk:Display(cr, y)
    if not Config.Partitions or #Config.Partitions == 0 then
        return y
    end
    y = Draw:Header(cr, Locale.Disk, y)

    if Config.Partitions then
        if self.Graphs == nil then
            self.Graphs = {}
        end

        local i = 1
        Draw:Font(cr, Config.Text.Label)
        local bar_x = TextWidth(cr, Config.Partitions) + Config.MarginX + 15
        for _, part in ipairs(Config.Partitions --[=[@as string[]]=]) do
            if self._df and self._df[part] then
                local usage = self:Usage(self._df[part]["used"], self._df[part]["size"])
                if usage and usage ~= "" then
                    if Config.BarGraph and Config.BarGraph.Graph and Config.BarGraph.Graph.Color then
                        if self.Graphs[i] == nil then
                            self.Graphs[i] = BarGraph:new(Config.BarGraph)
                        end
                        self.Graphs[i]:Draw(cr, bar_x, y + 6, self._df[part]["percent"])
                    end

                    Draw:Font(cr, Config.Text.Label)
                    y = select(2, Draw:LeftText(cr, part, y)) + Config.Padding
                    --TODO: add temperature
                    y = Draw:Row(cr, y, usage, Config.Text.Info, nil, nil, self._df[part]["percentStr"], nil)
                    i = i + 1
                end
            end
        end
    end

    return y
end

--- Returns the formatted NVMe temperature or an empty string.
---@return string text
--- TODO: return Temperature Object with max and current temperature
function Disk:Temp()
    if Sensors and Sensors.Json then
        local curr = Sensors:FindNumber(nil, "nvme-pci-", "Composite", "temp1_input");
        if curr then
            return FloatToNumber(curr) .. "°C"
        end
    end
    return "";
end

--- Formats used and total storage capacity.
---@param used number|nil Used capacity in bytes.
---@param size number|nil Total capacity in bytes.
---@return string text
function Disk:Usage(used, size)
    if used == nil then
        used = self.Used
    end
    if size == nil then
        size = self.Size
    end

    if used > 0 then
        if size > 0 then
            return FormatBytes(used) .. " / " .. FormatBytes(size)
        else
            return FormatBytes(used)
        end
    end

    return ""
end

--- Refreshes usage statistics for the configured mount points.
function Disk:Update()
    if Config.Partitions and #Config.Partitions > 0 then
        if type(Config.Partitions) ~= "table" then
            Config.Partitions = { Config.Partitions }
        end

        self._df = {}
        local disk = ReadCli("df -P --sync")
        if disk then
            local lines = Split(disk)
            for _, line in ipairs(lines) do
                local _, size, used, _, _, mount = line:match("(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)")
                if InArray(Config.Partitions, mount) then
                    local percent = Round(used / size * 100,2) or Locale.NA
                    local percentStr = string.format("%.2f%%", percent) or Locale.NA
                    self._df[mount] = { size = FloatToNumber(size) * 1024, used = FloatToNumber(used) * 1024, percent = percent, percentStr = percentStr }
                end
            end
        end
    end
end

Disk:new()

return Disk
