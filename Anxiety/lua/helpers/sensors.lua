--- Caches and searches lm-sensors JSON data.
---@class Sensors
---@field Init boolean Whether the sensors command is available.
---@field Json table|nil Latest parsed sensor output.
Sensors = { Init = false, Json = nil }
Sensors.__index = Sensors

--- Creates the sensor reader and performs an initial update if sensors is installed.
---@return Sensors instance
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

--- Refreshes cached lm-sensors JSON output.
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

--- Traverses the cached sensor data using the supplied keys.
---@param ... string|number Nested sensor keys or requested labels.
---@return any value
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

--- Returns a numeric sensor value or the supplied default.
---@param default number|nil Fallback for a missing numeric sensor value.
---@param ... string|number Nested sensor keys or requested labels.
---@return number|nil value
function Sensors:GetNumber(default, ...)
    return tonumber(self:Get(...)) or default
end

--- Finds the first matching chip prefix with the requested nested value.
---@param chipPrefix string Prefix of the sensor chip name.
---@param ... string|number Nested sensor keys or requested labels.
---@return any value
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

--- Returns a numeric sensor value or the supplied default.
---@param default number|nil Fallback for a missing numeric sensor value.
---@param chipPrefix string Prefix of the sensor chip name.
---@param ... string|number Nested sensor keys or requested labels.
---@return number|nil value
function Sensors:FindNumber(default, chipPrefix, ...)
    return tonumber(self:Find(chipPrefix, ...)) or default
end

Sensors = Sensors:new()
