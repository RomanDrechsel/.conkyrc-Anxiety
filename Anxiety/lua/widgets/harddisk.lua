--- Tracks configured filesystem usage and renders storage bars.
--- @class Disk : IWidget
--- @field private _clicksRegistered boolean Whether the widget has registered click events
--- @field private _graphs table<string, BarGraph> Partition usage graphs.
--- @field private _storage Storage Cached physical device data.
local Disk = {}
Disk.__index = Disk

--- Initializes the Disk name, utilization and temperature widget.
--- @param services table Disk statistics service.
--- @return Disk instance
function Disk:new(services)
    return setmetatable({
        _clicksRegistered = false,
        _graphs = {},
        _storage = services.Storage,
    }, self)
end

--- Draws configured filesystems and their physical drive details.
--- @param cr cairo_t
--- @param y number
--- @return number y
function Disk:Display(cr, y)
    local partitions = (Config.Disk.Partitions or {})  --[=[@as string[]]=]
    if #partitions == 0 then
        return y
    end

    local config = Config.Disk or {}
    local padding = Theme.Padding or 0

    y = Draw:Header(cr, Locale.DiskWidget, y):GetBottom() + padding

    Draw:Font(cr, Theme.Text.Label)

    local barOnNewLine = false
    local barX = GetTextWidth(cr, partitions) + Theme.MarginX + 15
    if barX > (conky_window.width - (2 * Theme.MarginX)) * 0.6 then
        -- the names of the partitions are too long, so the bar would not have at least 40% of the width
        -- so we draw the bar on the next line
        barOnNewLine = true
        barX = Theme.MarginX
    end

    for _, part in ipairs(partitions) do
        local data = self._storage:UsageForMount(part)
        if data then
            local usage = self:_formatUsage(data.used, data.size)
            if usage then
                local bbPart = Draw:LeftText(cr, part, y)
                if not self._clicksRegistered then
                    MouseManager:Register(bbPart, function(event)
                        return CopyToClipboard(part, event)
                    end)
                end
                local bbBar = nil

                local graph = Theme.BarGraph and Theme.BarGraph.Graph
                if graph and graph.StartColor then
                    local barY = y
                    -- draw the bar on the next line
                    if barOnNewLine then
                        barY = bbPart:GetBottom()
                    end
                    self._graphs[part] = self._graphs[part] or BarGraph:new(Theme.BarGraph, bbPart.Height)
                    bbBar = self._graphs[part]:Draw(cr, barX, barY, data.percent)
                end

                y = BoundingBox:GetBottom(bbPart, bbBar)

                local temperature = config.ShowTemperature == true and self._storage:TemperatureForMount(part) or nil
                local bbRow = Draw:Row(cr, y, usage, Theme.Text.Info, nil, nil, data.percentStr, nil)
                if temperature then
                    temperature.Font = Theme.Text.Info
                    temperature.Colors = Theme.Disk and Theme.Disk.TemperatureColors

                    local right_x = conky_window.width - GetTextWidth(cr, FormatPercentage(100, Config.Disk.PartitionUsagePercentPrecisions or 2) or Locale.NA) - 10
                    local bbTemp = temperature:RightDraw(cr, y, right_x)
                    y = BoundingBox:GetBottom(bbRow, bbTemp)
                else
                    y = bbRow:GetBottom()
                end

                for _, device in ipairs(self._storage:ForMount(part)) do
                    y = self:_drawDevice(cr, y, device, config)
                end
                y = y + padding
            end
        end
    end
    return y
end

--- Returns the widget definition and its requirements.
--- @return WidgetDefinition
function Disk:GetDefinition()
    return {
        ConfigName = "Disk",
        Dependencies = {
            "graphs.graphstyle",
            "graphs.bargraph",
            "helpers.popup",
        },
        Services = {
            "Storage",
        },
    }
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

    if not showModel and not showType then
        return y
    end

    Draw:Font(cr, Theme.Text.Info)

    if showType then
        local bbLeft = Draw:LeftText(cr, device.Name .. " · " .. device.Kind, y)
        if not self._clicksRegistered then
            MouseManager:Register(bbLeft, function(event)
                return CopyToClipboard(device.Name .. " · " .. device.Kind, event)
            end)
        end
        y = bbLeft:GetBottom()
    end

    if showModel then
        local bbLeft = Draw:LeftText(cr, device.Model, y)
        if not self._clicksRegistered then
            MouseManager:Register(bbLeft, function(event)
                return CopyToClipboard(device.Model, event)
            end)
        end
        y = bbLeft:GetBottom()
    end

    return y
end

return Disk
