Sensors = { Init = false, Json = nil }
Sensors.__index = Sensors

function Sensors:new()
    local sensors = setmetatable({}, self)
    if not CommandExists("sensors") then
        Log("Package \"sensors\" not installed!")
    else
        sensors.Init = true
        sensors:Update()
    end

    return sensors
end

function Sensors:Update()
    self.Json = nil

    if not self.Init then
        return
    end

    local sensors = ReadCli("sensors -j")
    if IsEmpty(sensors) then
        return
    end

    local success, json = pcall(JSON.parse, sensors)

    if success and type(json) == "table" and json ~= JSON.null then
        self.Json = json
    end
end

function Sensors:Get(...)
    if not self.Init or not self.Json then
        return nil
    end

    local value = self.Json
    for i = 1, select("#", ...) do
        local key = select(i, ...)

        if type(value) ~= "table" or key == nil then
            return nil
        end

        value = value[key]
        if value == nil then
            return nil
        end
    end

    return value
end

function Sensors:GetNumber(default, ...)
    return tonumber(self:Get(...)) or default
end

function Sensors:Find(chipPrefix, ...)
    local json = self.Json

    if type(json) ~= "table" then
        return nil
    end

    for chipName in pairs(json) do
        if type(chipName) == "string" and chipName:sub(1, #chipPrefix) == chipPrefix then
            local value = self:Get(chipName, ...)

            if value ~= nil then
                return value
            end
        end
    end

    return nil
end

function Sensors:FindNumber(default, chipPrefix, ...)
    return tonumber(self:Find(chipPrefix, ...)) or default
end

Sensors = Sensors:new()
