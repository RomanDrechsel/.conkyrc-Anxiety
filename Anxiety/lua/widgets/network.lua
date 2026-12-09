--- Contains current transfer rates and cumulative interface counters.
---@class NetworkTraffic
---@field speed_down number Download bytes per second.
---@field speed_up number Upload bytes per second.
---@field total_down number Received bytes.
---@field total_up number Transmitted bytes.

--- Represents a previous interface counter sample.
---@class NetworkCounterSample
---@field interface string Network interface.
---@field timestamp number System uptime in seconds.
---@field received number Received bytes.
---@field transmitted number Transmitted bytes.

--- Tracks interface counters, public IP and network latency.
---@class NET
---@field CurrentIP string Current public IP text.
---@field CurrentPing number|nil Latency in milliseconds or a negative sentinel.
---@field Graph LineGraph|nil Network transfer history.
---@field private _lastInet number|nil Last successful connection timestamp.
---@field private _timerIP Timer|nil IP refresh timer.
---@field private _timerPing Timer|nil Latency refresh timer.
---@field private _json NetworkTraffic|nil Latest traffic statistics.
---@field private _lastTraffic NetworkCounterSample|nil Previous counter sample.
NET = { CurrentIP = Locale.NA, CurrentPing = -1, _lastInet = nil, _timerIP = nil, _timerPing = nil, _json = nil, Graph = nil }
NET.__index = NET

--- Initializes the network traffic and connectivity widget.
---@return NET instance
function NET:new()
    local net = setmetatable({
        CurrentIP = Locale.NA,
        CurrentPing = -1,
        _lastInet = nil,
        _timerIP = nil,
        _timerPing = nil,
        _json = nil,
        Graph = nil
    }, self)

    net._timerIP = Timer:new(60)
    net._timerPing = Timer:new(5)
    net:_getIP()
    net:_getPing()

    net._json = nil
    net.Graph = LineGraph:new(nil, nil, 70)

    net.Graph.Lines = {
        ["down"] = TableMerge(Config.NetworkLineGraph.Download, {
            Scale = Config.Network.DownloadMaxBytesPerSecond
        }),
        ["up"] = TableMerge(Config.NetworkLineGraph.Upload, {
            Scale = Config.Network.UploadMaxBytesPerSecond
        })
    }
    return net
end

--- Draws the network traffic and connectivity widget and returns the next vertical position.
---@param cr cairo_t Cairo drawing context.
---@param y number Vertical coordinate in pixels.
---@return number y
function NET:Display(cr, y)
    y = Draw:Header(cr, Locale.Network, y)

    y = Draw:Row(cr, y, Locale.ExternIP, Config.Text.Label, nil, nil, Locale.Ping, nil)
    y = Draw:Row(cr, y, self.CurrentIP, Config.Text.Large, nil, nil, self:Ping(), nil)

    if self._json and self.Graph then
        local down      = self._json["speed_down"]
        local up        = self._json["speed_up"]

        local totalDown = self._json["total_down"]
        local totalUp   = self._json["total_up"]

        local downFont  = Config.NetworkLineGraph.Download.Text
        local upFont    = Config.NetworkLineGraph.Upload.Text

        -- Download speed and total.
        y               = Draw:Row(cr, y, "↓ " .. (down and FormatBytes(down) .. "/s" or "-"), downFont, nil, nil, totalDown and FormatBytes(totalDown) or "-", downFont)
        -- Upload speed and total.
        y               = Draw:Row(cr, y, "↑ " .. (up and FormatBytes(up) .. "/s" or "-"), upFont, nil, nil, totalUp and FormatBytes(totalUp) or "-", upFont)

        -- Draw the network graph.
        local data      = {
            ["down"] = down,
            ["up"] = up
        }

        y               = self.Graph:Draw(cr, Config.MarginX, y + 5, data)
    end

    return y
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

--- Formats latency or the duration since the last successful connection.
---@return string text
function NET:Ping()
    if self.CurrentPing and self.CurrentPing >= 0 then
        return string.format("%.1f ms", self.CurrentPing)
    end

    local ret = Locale.NoNetwork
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
---@private
function NET:_getIP()
    local ip = ReadCli("curl -s https://ipinfo.io/ip")
    if ip then
        self.CurrentIP = ip
    else
        self.CurrentIP = Locale.NA
    end
end

--- Measures network latency and caches the last successful connection time.
---@private
function NET:_getPing()
    local ping = tonumber(ReadCli(
        "LC_ALL=C ping -c 1 -q -w 1 google.com"
        .. " 2>/dev/null | awk -F'/' '/^rtt/ {print $5}'"
    ))

    if ping and ping >= 0 then
        self.CurrentPing = ping
        self._lastInet = os.time()

        WriteToCacheFile("inet", self._lastInet)
    else
        self.CurrentPing = -1
    end
end

--- Reads received and transmitted byte counters from procfs.
---@private
---@param interface string Linux network interface name.
---@return number|nil received
---@return number|nil transmitted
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
                fields[#fields + 1] = tonumber(value)
            end

            file:close()

            return fields[1], fields[9]
        end
    end

    file:close()
    return nil, nil
end

--- Reads system uptime for traffic-rate calculation.
---@private
---@return number|nil seconds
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
---@private
function NET:_getTraffic()
    local interface = Config.Network and Config.Network.Interface

    if not interface or interface == "" then
        self._json = nil
        self._lastTraffic = nil
        return
    end

    local received, transmitted = self:_getCounters(interface)
    local now = self:_getTimestamp()

    if not received or not transmitted or not now then
        self._json = nil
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
        transmitted = transmitted
    }

    -- Preserve the existing data structure
    self._json = {
        speed_down = speedDown,
        speed_up = speedUp,
        total_down = received,
        total_up = transmitted
    }
end

NET = NET:new()
