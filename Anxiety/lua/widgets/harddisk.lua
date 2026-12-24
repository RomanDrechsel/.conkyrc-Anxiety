local Storage = require("helpers.storage")

--- Tracks configured filesystem usage and renders storage bars.
--- @class Disk
--- @field Graphs table<string, BarGraph> Partition usage graphs.
--- @field Storage Storage Cached physical device data.
Disk = {}
Disk.__index = Disk

function Disk:new()
    local disk = setmetatable({
        Graphs = {},
        Storage = Storage:new(),
    }, Disk)
    return disk
end

--- Draws configured filesystems and their physical drive details.
--- @param cr cairo_t
--- @param y number
--- @return number y
function Disk:Display(cr, y)
    local partitions = (Config.Disk.Partitions or {})  --[=[@as string[]]=]
    if #partitions == 0 then return y end

    local config = Config.Disk or {}

    y = Draw:Header(cr, Locale.DiskWidget, y)
    Draw:Font(cr, Config.Text.Label)

    local barOnNewLine = false
    local barX = TextWidth(cr, partitions) + Config.MarginX + 15
    if barX > (conky_window.width - (2 * Config.MarginX)) * 0.6 then
        -- the names of the partitions are too long, so the bar would not have at least 40% of the width
        -- so we draw the bar on the next line
        barOnNewLine = true
        barX = Config.MarginX
    end

    for _, part in ipairs(partitions) do
        local data = self.Storage:UsageForMount(part)
        if data then
            local usage = self:_formatUsage(data.used, data.size)
            if usage then
                local yt = select(2, Draw:LeftText(cr, part, y))
                local yb = yt;

                local graph = Config.BarGraph and Config.BarGraph.Graph
                if graph and graph.StartColor then
                    local barY = y
                    -- draw the bar on the next line
                    if barOnNewLine then
                        barY = yt + Config.Padding
                    end
                    self.Graphs[part] = self.Graphs[part] or BarGraph:new(Config.BarGraph)
                    yb = self.Graphs[part]:Draw(cr, barX, barY + 6, data.percent)
                end

                y = math.max(yt, yb) + Config.Padding

                local temperature = config.ShowTemperature == true and self.Storage:TemperatureForMount(part) or nil
                local y1 = Draw:Row(cr, y, usage, Config.Text.Info, nil, nil, data.percentStr, nil)
                if temperature then
                    temperature.Font = Config.Text.Info
                    temperature.Colors = Config.Disk and Config.Disk.TemperatureColors

                    local right_x = conky_window.width - TextWidth(cr, FormatPercentage(100, Config.Disk.PartitionUsagePercentPrecisions or 2) or Locale.NA) - 20
                    local y2 = select(2, temperature:RightDraw(cr, y, right_x))
                    y = math.max(y1, y2)
                else
                    y = y1
                end

                for _, device in ipairs(self.Storage:ForMount(part)) do
                    y = self:_drawDevice(cr, y, device, config)
                end

                y = y + Config.Padding
            end
        end
    end
    return y
end

--- Refreshes capacity and device data independently of the drawing cycle.
function Disk:Update()
    --- @type string[]
    local partitions = Config.Disk.Partitions or {}
    if #partitions > 0 then self.Storage:Update(partitions, Config.Disk) end
end

--- Formats used and total storage capacity, including an empty filesystem.
--- @private
--- @param used number|nil
--- @param size number|nil
--- @return string|nil
function Disk:_formatUsage(used, size)
    if used == nil or used < 0 then return nil end
    if size and size > 0 then
        return FormatBytes(used, Config.Disk.PartitionUsagePrecision) .. " / " .. FormatBytes(size, Config.Disk.PartitionUsagePrecision)
    end
    return FormatBytes(used, Config.Disk.PartitionUsagePrecision)
end

--- Draws an extra device row without modifying shared theme fonts.
--- @private
--- @param cr cairo_t
--- @param y number
--- @param device StorageDevice
--- @param config table
--- @return number
function Disk:_drawDevice(cr, y, device, config)
    local showModel = config.ShowModel == true and device.Model ~= nil
    local showType = config.ShowType == true

    if not showModel and not showType then return y end

    Draw:Font(cr, Config.Text.Info)

    if showType then
        y = select(2, Draw:LeftText(cr, device.Name .. " · " .. device.Kind, y))
    end

    if showModel then
        y = y + Config.Padding
        y = select(2, Draw:LeftText(cr, device.Model, y))
    end

    y = y + Config.Padding

    return y
end

Disk = Disk:new()

return Disk
