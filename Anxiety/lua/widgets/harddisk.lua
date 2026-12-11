local Storage = require("helpers.storage")

--- Contains filesystem capacity and percentage.
---@class DiskUsage
---@field size number Total bytes.
---@field used number Used bytes.
---@field percent number Numeric usage percentage.
---@field percentStr string Formatted usage percentage.

--- Tracks configured filesystem usage and renders storage bars.
---@class Disk
---@field Graphs table<string, BarGraph> Partition usage graphs.
---@field Storage Storage Cached physical device data.
---@field private _df table<string, DiskUsage> Usage by mount point.
---@field private _lastUsage number|nil Last capacity refresh timestamp.
---@field private _selection string|nil Cached partition selection.
local Disk = { Graphs = {}, Storage = Storage:new(), _df = {} }

--- Draws an extra device row without modifying shared theme fonts.
---@param cr cairo_t
---@param y number
---@param device StorageDevice
---@param settings table
---@return number
local function drawDevice(cr, y, device, settings)
    local showModel = settings.ShowModel == true and device.Model ~= nil
    local showType = settings.ShowType == true
    local temperature = settings.ShowTemperature == true and device.Temperature or nil
    if not showModel and not showType and not temperature then return y end
    local label = device.Name .. (showType and (" · " .. device.Kind) or "")
    local tempText
    local infoFont = Config.Text.Info --[[@as FontStyle]]
    ---@type FontStyle|nil
    local tempFont
    if temperature then
        tempText = FormatTemperature(temperature.Current)
        tempFont = infoFont
        local profile = (Config.Temperature and Config.Temperature.Disk) --[[@as TemperatureColorProfile|nil]]
        local reference = Storage.reference(device, settings)
        if profile and reference and reference > 0 and tempFont then
            -- This existing helper defines a global Temperature class.
            if not Temperature then require("helpers.temperature") end
            local indicator = Temperature:new(temperature.Current, tempFont, reference, 0, profile)
            tempFont = TableMerge(tempFont, { FontColor = indicator:GetColor() })
        end
    end
    y = Draw:Row(cr, y, label, infoFont, nil, nil, tempText, tempFont)
    if showModel then
        -- A long device model gets a separate line; it cannot overlap temperature.
        y = Draw:Row(cr, y, device.Model, infoFont, nil, nil, nil, nil)
    end
    return y
end

--- Draws configured filesystems and their physical drive details.
---@param cr cairo_t
---@param y number
---@return number y
function Disk:Display(cr, y)
    local partitions = (Config.Partitions or {}) --[=[@as string[]]=]
    if #partitions == 0 then return y end
    local settings = Config.Disk or {}
    y = Draw:Header(cr, Locale.Disk, y)
    local labelFont = Config.Text.Label --[[@as FontStyle]]
    local infoFont = Config.Text.Info --[[@as FontStyle]]
    Draw:Font(cr, labelFont)
    local barX = TextWidth(cr, partitions) + Config.MarginX + 15
    for _, part in ipairs(partitions) do
        local data = self._df[part]
        if data then
            local usage = self:Usage(data.used, data.size)
            if usage ~= "" then
                local graph = Config.BarGraph and Config.BarGraph.Graph
                if graph and graph.Color then
                    self.Graphs[part] = self.Graphs[part] or BarGraph:new(Config.BarGraph)
                    self.Graphs[part]:Draw(cr, barX, y + 6, data.percent)
                end
                Draw:Font(cr, labelFont)
                y = select(2, Draw:LeftText(cr, part, y)) + Config.Padding
                y = Draw:Row(cr, y, usage, infoFont, nil, nil, data.percentStr, nil)
                for _, device in ipairs(self.Storage:ForMount(part)) do
                    y = drawDevice(cr, y, device, settings)
                end
            end
        end
    end
    return y
end

--- Formats used and total storage capacity, including an empty filesystem.
---@param used number|nil
---@param size number|nil
---@return string
function Disk:Usage(used, size)
    if used == nil or used < 0 then return "" end
    if size and size > 0 then return FormatBytes(used) .. " / " .. FormatBytes(size) end
    return FormatBytes(used)
end

--- Parses POSIX df output, preserving mount points containing spaces.
---@param output string|nil
---@param partitions string[]
---@return table<string, DiskUsage>
function Disk.parseUsage(output, partitions)
    local usage, selected = {}, {}
    for _, mount in ipairs(partitions) do selected[mount] = true end
    for line in (output or ""):gmatch("[^\n]+") do
        local sizeText, usedText, mount = line:match("^.-%s+(%d+)%s+(%d+)%s+%-?%d+%s+%d+%%%s+(.+)$")
        local size, used = tonumber(sizeText), tonumber(usedText)
        if mount and selected[mount] and size and size > 0 and used then
            local percent = used / size * 100
            usage[mount] = { size = size * 1024, used = used * 1024,
                percent = percent, percentStr = string.format("%.2f%%", percent) }
        end
    end
    return usage
end

--- Refreshes capacity and device data independently of the drawing cycle.
function Disk:Update()
    local partitions = (Config.Partitions or {}) --[=[@as string[]]=]
    local settings = Config.Disk or {}
    if #partitions == 0 then
        self._df, self._lastUsage = {}, nil
        self.Storage:Update(partitions, settings)
        return
    end
    local now = os.time()
    local key = table.concat(partitions, "\0")
    if key ~= self._selection or not self._lastUsage or now < self._lastUsage or now - self._lastUsage >= (settings.UsageUpdateInterval or 5) then
        self._selection, self._lastUsage = key, now
        -- Quote each configured path as a shell argument; do not query unrelated mounts.
        local arguments = {}
        for _, mount in ipairs(partitions) do
            arguments[#arguments + 1] = "'" .. mount:gsub("'", "'\\''") .. "'"
        end
        self._df = Disk.parseUsage(ReadCli("LC_ALL=C df -kP -- " .. table.concat(arguments, " ") .. " 2>/dev/null"), partitions)
    end
    self.Storage:Update(partitions, settings)
end

return Disk
