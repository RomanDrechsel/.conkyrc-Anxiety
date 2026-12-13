--- Tracks elapsed wall-clock intervals.
--- @class Timer
--- @field Interval number Interval in seconds.
--- @field LastRun integer|nil Unix timestamp of the last trigger.
Timer = { Interval = -1, LastRun = nil }
Timer.__index = Timer

--- Creates an interval timer with an optional immediate first trigger.
--- @param interval number Timer interval in seconds.
--- @param immediate boolean|nil Whether the first readiness check triggers immediately. Default is false
--- @return Timer instance
function Timer:new(interval, immediate)
    local instance = setmetatable({ Interval = interval }, self)

    if immediate == false then
        instance.LastRun = os.time()
    else
        instance.LastRun = nil
    end

    return instance
end

--- Checks whether the interval elapsed and records the trigger time.
--- @return boolean ready
function Timer:Ready()
    local now = os.time()

    if self.LastRun == nil or now < self.LastRun or now - self.LastRun >= self.Interval then
        self.LastRun = now
        return true
    end

    return false
end
