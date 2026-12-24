--- Displays operating system, hostname, kernel and user details.
--- @class System
--- @field System string|nil Operating system name.
--- @field Host string|nil Hostname.
--- @field Kernel string|nil Kernel release.
--- @field User string|nil Current user.
--- @field Processes string|nil Reserved process information.
--- @field Uptime string|nil Reserved uptime information.
System = {}
System.__index = System

--- Initializes the host and system information widget.
--- @return System instance
function System:new()
    local system = setmetatable({
        System = nil,
        Host = nil,
        Kernel = nil,
        User = ReadCli("whoami"),
        Processes = nil,
        Uptime = nil,
    }, System)
    local sys = ReadCli("hostnamectl | grep \"Operating System:\"")
    if sys then
        system.System = sys:match("Operating System:%s+(.-)%s+%(")
    end

    if IsEmpty(self.System) then
        system.System = ReadCli("cat /etc/os-release | grep PRETTY_NAME | awk -F'\"' '{gsub(/\\(.*)/, \"\", $2); gsub(/\\(.*)/, \"\", $2); print $2}'")
    end

    local version = ReadCli("cat /etc/lsb-release | grep DISTRIB_RELEASE | awk -F'\"' '{gsub(/\\(.*)/, \"\", $2); gsub(/\\(.*)/, \"\", $2); print $2}'")
    if version then
        system.System = system.System .. " " .. version
    end

    local uname = ReadCli("uname -a")
    if uname then
        local _, host, kernel = uname:match("(%S+)%s+(%S+)%s+(%S+)")
        if host then
            system.Host = Trim(host)
        end
        if kernel then
            system.Kernel = Trim(kernel)
        end
    end

    return system
end

--- Draws the host and system information widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function System:Display(cr, y)
    y = Draw:Header(cr, Locale.SystemWidget, y)

    -- System + Kernel
    y = Draw:Row(cr, y, self.System, Config.Text.Label, nil, nil, self.Kernel, Config.Text.Info)

    -- Host + User
    y = Draw:Row(cr, y, Locale.SystemWidget_Host, Config.Text.Label, nil, nil, self.Host .. " / " .. self.User, Config.Text.Info)

    -- Uptime
    y = Draw:Row(cr, y, Locale.SystemWidget_Uptime, Config.Text.Label, nil, nil, self:_uptime(), Config.Text.Info)

    -- processes
    y = Draw:Row(cr, y, Locale.SystemWidget_Processes, Config.Text.Label, nil, nil, self:_processes(), Config.Text.Info)

    return y
end

--- Formats the elapsed time since system startup.
--- @private
--- @return string text
function System:_uptime()
    local uptimeCommandOutput = ReadCli("uptime -s")
    if uptimeCommandOutput then
        local year, month, day, hour, min, sec = uptimeCommandOutput:match("(%d+)%-(%d+)%-(%d+)%s+(%d+):(%d+):(%d+)")

        local startTimestamp = os.time {
            year = year,
            month = month,
            day = day,
            hour = hour,
            min = min,
            sec = sec }

        local uptimeSeconds = os.time() - startTimestamp
        local days = math.floor(uptimeSeconds / 3600 / 24)
        local hours = math.floor(uptimeSeconds / 3600) % 24
        local minutes = math.floor((uptimeSeconds % 3600) / 60)
        local seconds = uptimeSeconds % 60

        local ret = seconds .. "s"
        if uptimeSeconds >= 60 then
            ret = minutes .. "m " .. ret
        end
        if uptimeSeconds >= 3600 then
            ret = hours .. "h " .. ret
        end
        if uptimeSeconds >= 86400 then
            ret = days .. "d " .. ret
        end

        return ret
    end
    return Locale.NA
end

--- Returns the total and optionally per-user process count.
--- @private
--- @return string text
function System:_processes()
    local pse = ReadCli("ps -e | wc -l")
    local psu = ReadCli("ps -U \"" .. System.User .. "\" | wc -l")

    if pse then
        if pse == psu or psu == nil then
            return pse
        else
            return pse .. " (" .. psu .. ")"
        end
    end

    return Locale.NA
end

System = System:new()

return System
