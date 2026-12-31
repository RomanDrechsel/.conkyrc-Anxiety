--- @alias ClickActionNames "kernel"|"host"|"user"

--- Displays operating system, hostname, kernel and user details.
--- @class System : IWidget
--- @field private _operatingSystem string Operating system name.
--- @field private _host string Hostname.
--- @field private _kernel string Kernel release.
--- @field private _user string Current user.
--- @field private _formatUptime string Reserved uptime information.
--- @field private _clicksRegistered boolean Whether the widget has registered click events
System = {}
System.__index = System

--- Initializes the host and system information widget.
--- @return System instance
function System:new()
    local s = setmetatable({
        _operatingSystem = "",
        _uptime = Locale.NA,
        _clicksRegistered = false,
    }, self)

    local sys = ReadCli("hostnamectl | grep \"Operating System:\"")
    if sys then
        s._operatingSystem = sys:match("Operating System:%s+(.-)%s+%(")
    end

    if IsEmpty(s._operatingSystem) then
        s._operatingSystem = ReadCli("cat /etc/os-release | grep PRETTY_NAME | awk -F'\"' '{gsub(/\\(.*)/, \"\", $2); gsub(/\\(.*)/, \"\", $2); print $2}'") or Locale.NA
    end

    local version = ReadCli("cat /etc/lsb-release | grep DISTRIB_RELEASE | awk -F'\"' '{gsub(/\\(.*)/, \"\", $2); gsub(/\\(.*)/, \"\", $2); print $2}'")
    if version then
        s._operatingSystem = s._operatingSystem and (s._operatingSystem .. " ") or "" .. version
    end

    s._operatingSystem = (s._operatingSystem and Trim(s._operatingSystem)) or Locale.NA

    local uname = ReadCli("uname -a")
    if uname then
        local _, host, kernel = uname:match("(%S+)%s+(%S+)%s+(%S+)")
        self._host = (host and Trim(host)) or Locale.NA
        self._kernel = (kernel and Trim(kernel)) or Locale.NA
    end

    self._host = self._host or Locale.NA
    self._kernel = self._kernel or Locale.NA
    self._user = ReadCli("whoami") or Locale.NA

    return s
end

--- Draws the host and system information widget and returns the next vertical position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function System:Display(cr, y)
    y = Draw:Header(cr, Locale.SystemWidget, y):GetBottom()

    -- System + Kernel
    Draw:Font(cr, Theme.Text.Label)
    local bbLeft = Draw:LeftText(cr, self._operatingSystem, y)
    if not self._clicksRegistered then
        MouseManager:Register(bbLeft, function(event)
            return CopyToClipboard(self._operatingSystem, event)
        end)
    end

    Draw:Font(cr, Theme.Text.Info)
    local bbRight = Draw:RightText(cr, self._kernel, y)
    if not self._clicksRegistered then
        MouseManager:Register(bbRight, function(event)
            return CopyToClipboard(self._kernel, event)
        end)
    end
    y = BoundingBox:GetBottom(bbLeft, bbRight)

    -- Host + User
    Draw:Font(cr, Theme.Text.Label)
    bbLeft = Draw:LeftText(cr, Locale.SystemWidget_Host, y)

    Draw:Font(cr, Theme.Text.Info)
    bbRight = Draw:RightText(cr, self._host, y)
    if not self._clicksRegistered then
        MouseManager:Register(bbRight, function(event)
            return CopyToClipboard(self._host, event)
        end)
    end
    local bbRight2 = Draw:RightText(cr, " / ", y, bbRight.X)
    local bbRight3 = Draw:RightText(cr, self._user, y, bbRight2.X)
    if not self._clicksRegistered then
        MouseManager:Register(bbRight3, function(event)
            return CopyToClipboard(self._user, event)
        end)
    end
    y = BoundingBox:GetBottom(bbLeft, bbRight, bbRight2, bbRight3)

    -- Uptime
    y = Draw:Row(cr, y, Locale.SystemWidget_Uptime, Theme.Text.Label, nil, nil, self:_formatUptime(), Theme.Text.Info):GetBottom()

    -- processes
    y = Draw:Row(cr, y, Locale.SystemWidget_Processes, Theme.Text.Label, nil, nil, self:_formatProcesses(), Theme.Text.Info):GetBottom()

    self._clicksRegistered = true;

    return y + (Theme.Padding or 0)
end

--- Returns the widget definition and its requirements.
--- @return WidgetDefinition
function System:GetDefinition()
    return {
        ConfigName = "System",
        Services = {
            "MouseManager",
        },
        Dependencies = {
            "helpers.popup",
        },
    }
end

--- Formats the elapsed time since system startup.
--- @private
--- @return string text
function System:_formatUptime()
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
function System:_formatProcesses()
    local pse = ReadCli("ps -e | wc -l")
    local psu = ReadCli("ps -U \"" .. System._user .. "\" | wc -l")

    if pse then
        if pse == psu or psu == nil then
            return pse
        else
            return pse .. " (" .. psu .. ")"
        end
    end

    return Locale.NA
end

--- action when clicked on kernel row
--- @private
--- @param event ConkyMouseEvent click-event
--- @return boolean handled was the click handled?
function System:_clickKernel(event)
    print("Clicked on kernel: " .. VarDump(false, event))
    return true
end

--- action when clicked on host text
--- @private
--- @param event ConkyMouseEvent click-event
--- @return boolean handled was the click handled?
function System:_clickHost(event)
    print("Clicked on host: " .. VarDump(false, event))
    return true
end

--- action when clicked on user text
--- @private
--- @param event ConkyMouseEvent click-event
--- @return boolean handled was the click handled?
function System:_clickUser(event)
    print("Clicked on user: " .. VarDump(false, event))
    return true
end

return System
