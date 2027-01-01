--- Contains current transfer rates and cumulative interface counters.
--- @class NetworkTraffic
--- @field speed_down number Download bytes per second.
--- @field speed_up number Upload bytes per second.
--- @field total_down number Received bytes.
--- @field total_up number Transmitted bytes.

--- Represents a previous interface counter sample.
--- @class NetworkCounterSample
--- @field interface string Network interface.
--- @field timestamp number System uptime in seconds.
--- @field received number Received bytes.
--- @field transmitted number Transmitted bytes.

--- Tracks interface counters, public IP and network latency.
--- @class NET : IWidget
--- @field private _clicksRegistered boolean Whether the widget has registered click events
--- @field private _currentIP string Current public IP text.
--- @field private _currentPing number|nil Latency in milliseconds or a negative sentinel.
--- @field private _graphLine LineGraph|nil Network transfer history.
--- @field private _lastInet number|nil Last successful connection timestamp.
--- @field private _timerIP Timer IP refresh timer.
--- @field private _timerPing Timer Latency refresh timer.
--- @field private _networkTraffic NetworkTraffic|nil Latest traffic statistics.
--- @field private _lastTraffic NetworkCounterSample|nil Previous counter sample.
NET = {}
NET.__index = NET

--- Initializes the network traffic and connectivity widget.
--- @return NET instance
function NET:new()
    local net = setmetatable({
        _clicksRegistered = false,
        _currentIP = Locale.NA,
        _currentPing = -1,
        _lastInet = nil,
        _networkTraffic = nil,
        _graphLine = nil,
        _timerIP = Timer:new(60),
        _timerPing = Timer:new(5),
    }, self)

    net:_getIP()
    net:_getPing()

    net._networkTraffic = nil
    local styles = Theme.NetworkLineGraph or {}
    if Theme.LineGraph and Theme.LineGraph.Graph and Config.Network.Interface then
        local lines = {}
        for key, style in pairs({ down = styles.Download, up = styles.Upload }) do
            local scale
            if key == "down" then
                scale = Config.Network.DownloadMaxBytesPerSecond
            else
                scale = Config.Network.UploadMaxBytesPerSecond
            end
            if style.LineColor and (style.LineWidth or 0) > 0 and scale and scale > 0 then
                lines[key] = TableMerge(style, { Scale = scale })
            end
        end
        if next(lines) then
            net._graphLine = LineGraph:new({
                MaxSamples = Config.Network.LineGraphMaxSamples,
            }, nil, 70)
            net._graphLine.Lines = lines
            net._graphLine.CompleteSeriesStyles = true
        end
    end
    return net
end

--- Draws the network traffic and connectivity widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function NET:Display(cr, y)
    local padding = Theme.Padding or 0
    y = Draw:Header(cr, Locale.NetworkWidget, y):GetBottom()

    y = Draw:Row(cr, y, Locale.NetworkWidget_ExternalIP, Theme.Text.Label, nil, nil, Locale.NetworkWidget_Ping, nil):GetBottom()

    Draw:Font(cr, Theme.Text.Large)
    local bbIP = Draw:LeftText(cr, self._currentIP, y)
    if not self._clicksRegistered then
        MouseManager:Register(bbIP, function(event)
            return CopyToClipboard(self._currentIP, event)
        end)
    end

    local ping = self:_formatPing()
    local bbPing = Draw:RightText(cr, ping, y)
    if not self._clicksRegistered then
        MouseManager:Register(bbPing, function(event)
            return CopyToClipboard(ping, event)
        end)
    end
    y = BoundingBox:Merge(bbIP, bbPing):GetBottom() + padding

    if self._networkTraffic then
        local down = self._networkTraffic["speed_down"]
        local up = self._networkTraffic["speed_up"]

        local totalDown = self._networkTraffic["total_down"]
        local totalUp = self._networkTraffic["total_up"]

        local styles = Theme.NetworkLineGraph or {}
        local downFont = styles.Download and styles.Download.Text
        local upFont = styles.Upload and styles.Upload.Text
        local downData = down or totalDown
        local upData = up or totalUp

        -- Download speed and total.
        if downFont and downData then
            local downString = "↓ " .. (down and FormatBytes(down, Config.Network.SpeedPrecision) .. "/s" or "-")
            local totalDownString = totalDown and FormatBytes(totalDown, Config.Network.TrafficPrecision) or "-"
            y = Draw:Row(cr, y, downString, downFont, nil, nil, totalDownString, downFont):GetBottom()
        end
        -- Upload speed and total.
        if upFont and upData then
            local upString = "↑ " .. (up and FormatBytes(up, Config.Network.SpeedPrecision) .. "/s" or "-")
            local totalUpString = totalUp and FormatBytes(totalUp, Config.Network.TrafficPrecision) or "-"
            y = Draw:Row(cr, y, upString, upFont, nil, nil, totalUpString, upFont):GetBottom()
        end

        -- Draw the network graph.
        local data = {
            ["down"] = down,
            ["up"] = up,
        }

        if self._graphLine then
            for key in pairs(data) do
                if not self._graphLine.Lines[key] then
                    data[key] = nil
                end
            end
            y = self._graphLine:Draw(cr, Theme.MarginX, y + padding, data):GetBottom()
        end
    end

    return y + padding
end

--- Refreshes traffic counters and runs scheduled IP and latency checks.
function NET:Update()
    self:_getTraffic()

    if self._timerIP:Ready() then
        self:_getIP()
    end

    if self._timerPing:Ready() then
        self:_getPing()
    end
end

--- Returns the widget definition and its requirements.
--- @return WidgetDefinition
function NET:GetDefinition()
    return {
        ConfigName = "Network",
        Dependencies = {
            "graphs.graphstyle",
            "graphs.linegraph",
            "helpers.popup",
        },
    }
end

--- Formats latency or the duration since the last successful connection.
--- @private
--- @return string text
function NET:_formatPing()
    if self._currentPing and self._currentPing >= 0 then
        return FormatNumber(self._currentPing, Config.Network.PingPrecision or 1) .. " ms"
    end

    -- if no internet connection is available, print how long no connection has been available unitl now.
    local ret = Locale.NetworkWidget_NoNetwork
    if not self._lastInet then
        self._lastInet = tonumber(ReadFromCacheFile("inet"))
    end

    if self._lastInet then
        local diff = math.max(0, os.time() - self._lastInet)

        local seconds = math.floor(diff % 60)
        local minutes = math.floor(diff / 60) % 60
        local hours = math.floor(diff / 3600)

        ret = ret .. " " .. (hours > 0 and hours .. "h " or "") .. (minutes > 0 and minutes .. "m " or "") .. seconds .. "s"
    end

    return ret
end

--- Refreshes the public IP address using the configured external service.
--- @private
function NET:_getIP()
    local ip = ReadCli("curl -s https://ipinfo.io/ip")
    if ip then
        self._currentIP = ip
    else
        self._currentIP = Locale.NA
    end
end

--- Measures network latency and caches the last successful connection time.
--- @private
function NET:_getPing()
    local ping = tonumber(ReadCli("LC_ALL=C ping -c 1 -q -w 1 google.com 2>/dev/null | awk -F'/' '/^rtt/ {print $5}'"))

    if ping and ping >= 0 then
        self._currentPing = ping
        self._lastInet = os.time()

        WriteToCacheFile("inet", self._lastInet)
    else
        self._currentPing = -1
    end
end

--- Reads received and transmitted byte counters from procfs.
--- @private
--- @param interface string Linux network interface name.
--- @return number|nil received
--- @return number|nil transmitted
function NET:_getCounters(interface)
    local file = io.open("/proc/net/dev", "r")

    if not file then
        return nil, nil
    end

    for line in file:lines() do
        local name, counters = line:match("^%s*(.-):%s*(.+)$")

        if name == interface then
            local fields = {}

            for value in counters:gmatch("%d+") do
                fields[#fields+1] = tonumber(value)
            end

            file:close()

            return fields[1], fields[9]
        end
    end

    file:close()
    return nil, nil
end

--- Reads system uptime for traffic-rate calculation.
--- @private
--- @return number|nil seconds
function NET:_getTimestamp()
    local file = io.open("/proc/uptime", "r")

    if not file then
        return nil
    end

    local uptime = file:read("*n")
    file:close()

    return uptime
end

--- Calculates transfer rates from consecutive interface counters.
--- @private
function NET:_getTraffic()
    local interface = Config.Network and Config.Network.Interface

    if not interface or interface == "" then
        self._networkTraffic = nil
        self._lastTraffic = nil
        return
    end

    local received, transmitted = self:_getCounters(interface)
    local now = self:_getTimestamp()

    if not received or not transmitted or not now then
        self._networkTraffic = nil
        self._lastTraffic = nil
        return
    end

    local speedDown = 0
    local speedUp = 0
    local previous = self._lastTraffic

    -- Calculate transfer rates in bytes per second
    if previous and previous.interface == interface then
        local elapsed = now - previous.timestamp

        if elapsed > 0 then
            speedDown = math.max(0, received - previous.received) / elapsed
            speedUp = math.max(0, transmitted - previous.transmitted) / elapsed
        end
    end

    received = math.floor(received + 0.5)
    transmitted = math.floor(transmitted + 0.5)

    -- Store counters for the next update
    self._lastTraffic = {
        interface = interface,
        timestamp = now,
        received = received,
        transmitted = transmitted,
    }

    -- Preserve the existing data structure
    self._networkTraffic = {
        speed_down = speedDown,
        speed_up = speedUp,
        total_down = received,
        total_up = transmitted,
    }
end

return NET
