--- Contains raw process measurements.
--- @class ProcessSample
--- @field Ticks integer Cumulative user and system CPU ticks.
--- @field Start string Process start time in clock ticks.
--- @field Name string Process name
--- @field Comm string Original kernel process name.
--- @field Executable string Process executable path.
--- @field Memory integer Resident memory usage in bytes.

--- Reads aggregate and per-CPU counters without counting guest time twice.
local function readCPUs()
    local file = io.open("/proc/stat", "r")
    if not file then
        return nil, 0
    end

    local samples, count = {}, 0
    for line in file:lines() do
        local id, user, nice, system, idle, iowait, irq, softirq, steal = line:match("^cpu(%d*)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)")
        if not id then
            break
        end
        local index = id == "" and 0 or (tonumber(id) or 0) + 1
        samples[index] = {
            Total = tonumber(user) + tonumber(nice) + tonumber(system) + tonumber(idle) + tonumber(iowait) + tonumber(irq) + tonumber(softirq) + tonumber(steal),
            Idle = tonumber(idle) + tonumber(iowait),
        }
        if index ~= 0 then
            count = count + 1
        end
    end
    file:close()
    return samples, count
end

--- Reads cumulative process CPU ticks and start time from /proc/PID/stat.
--- @param pid number Process ID.
--- @return table|nil Process data or nil on error.
local function readProcess(pid)
    local file = io.open("/proc/" .. pid .. "/stat", "r")
    if not file then
        return nil
    end
    local line = file:read("*a")
    file:close()
    -- The command may contain spaces and parentheses; match the last closing parenthesis.
    local name, tail = (line or ""):match("^%d+ %((.*)%) (.+)$")
    if not tail then
        return nil
    end
    local fields = {}
    for value in tail:gmatch("%S+") do
        fields[#fields+1] = value
    end
    -- The tail begins at field 3 (state).
    local user, system, start = tonumber(fields[12]), tonumber(fields[13]), fields[20]
    if not user or not system or not start then
        return nil
    end
    return { Ticks = user + system, Start = start, Name = name }
end

--- Enumerates processes once; ps supplies names and RSS, not CPU percentages.
--- @return ProcessSample[]? samples Process samples, or nil on error.
local function readProcesses()
    local output = ReadCli("LC_ALL=C ps -ww -eo pid=,rss=,exe= 2>/dev/null")
    if type(output) ~= "string" or output == "" then
        return nil
    end
    local samples = {}
    for line in output:gmatch("[^\n]+") do
        local pid, rss, exe = line:match("^%s*(%d+)%s+(%d+)%s*(.*)$")
        if pid and rss then
            local sample = readProcess(pid)
            if sample then
                sample.Comm = sample.Name
                sample.Memory = tonumber(rss) * 1024
                sample.Executable = Trim(exe) or ""
                if sample.Executable == "-" then
                    sample.Executable = ""
                end
                if not IsEmpty(sample.Executable) then
                    sample.Name = sample.Executable:match("([^/]+)$")
                end

                if IsEmpty(sample.Name) or sample.Name == "-" then
                    sample.Name = "unknown"
                end

                if IsEmpty(sample.Executable) then
                    sample.Executable = sample.Name
                end

                samples[tonumber(pid)] = sample
            end
        end
    end
    return samples
end

--- Provides shared CPU and process statistics.
--- @class CPUStats
--- @field CPUName string Processor name.
--- @field CPUCount integer Number of logical CPUs.
--- @field CoreIndices integer[] Available CPU core indices.
--- @field Usage table<integer, number> CPU utilization by index.
--- @field Processes ProcessInfo[] Process information.
--- @field private _sampleProcesses boolean Whether process statistics are collected.
--- @field private _enabled boolean Whether statistics collection is enabled.
--- @field private _timer Timer|nil Update interval timer.
local CPUStats = {}
CPUStats.__index = CPUStats

--- @type CPUStats|nil
local instance = nil

--- Creates or returns the shared CPUStats instance (Singleton).
--- @return CPUStats
function CPUStats:new()
    if not instance then
        instance = setmetatable({
            CoreIndices = {},
            Usage = {},
        }, self)

        instance.CPUName = ReadCli("grep model /proc/cpuinfo | cut -d : -f2 | tail -1 | sed 's/\\s//'") or ""
        local cpu, processes = Config.CPU or {}, Config.Processes or {}
        instance._sampleProcesses = processes.Enabled ~= false and processes.UseConkyNative ~= true
        local sampleCPU = cpu.Enabled ~= false and cpu.UseConkyNative ~= true
        instance._enabled = sampleCPU or instance._sampleProcesses
        instance._timer = instance._sampleProcesses and Timer:new(processes.UpdateInterval or 2, true) or nil
        local _, count = readCPUs()
        instance.CPUCount = math.max(1, count)
        instance._previous = nil
        instance._previousProcesses = {}
        instance.Processes = {}
    end

    return instance
end

--- Samples both widgets together before their Update methods run.
function CPUStats:Update()
    if not self._enabled then
        return
    end
    if self._previous and self._timer and not self._timer:Ready() then
        return
    end
    if not self._previous and self._timer then
        self._timer:Ready()
    end

    local samples, count = readCPUs()
    if not samples or not samples[0] or count == 0 then
        self._previous = nil
        self._previousProcesses = {}
        self.Usage = {}
        self.Processes = {}
        return
    end
    local processes = self._sampleProcesses and readProcesses() or nil
    local previous = self._previous
    local usage, ranked = {}, {}  --- @cast ranked ProcessInfo[]
    if previous and count == self.CPUCount then
        for index, sample in pairs(samples) do
            local old = previous[index]
            if old then
                local totalDelta = sample.Total - old.Total
                local idleDelta = sample.Idle - old.Idle
                if totalDelta > 0 then
                    usage[index] = math.max(0, math.min(100, 100 * (totalDelta - idleDelta) / totalDelta))
                end
            end
        end
        local totalDelta = samples[0].Total - previous[0].Total
        if totalDelta > 0 and processes then
            for pid, sample in pairs(processes) do
                local old = self._previousProcesses[pid]
                if old and old.Start == sample.Start and sample.Ticks >= old.Ticks then
                    local cpu = 100 * (sample.Ticks - old.Ticks) / totalDelta
                    ranked[#ranked+1] = { PID = pid, Name = sample.Name, Executable = sample.Executable, Memory = sample.Memory, CPU = cpu, CPUNormalized = cpu * self.CPUCount }
                end
            end
        end
    end
    self.CoreIndices = {}
    for index in pairs(samples) do
        if index ~= 0 then
            self.CoreIndices[#self.CoreIndices+1] = index
        end
    end
    table.sort(self.CoreIndices)
    self.CPUCount = count
    self.Usage = usage
    self.Processes = ranked
    self._previous = samples
    self._previousProcesses = processes or {}
end

return CPUStats
