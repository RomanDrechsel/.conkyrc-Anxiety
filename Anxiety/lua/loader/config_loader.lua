--- Loads and merges user configuration with built-in defaults.
---@class ConfigLoader
---@field BuiltInDirectory string Built-in configuration directory.
---@field CustomDirectory string User configuration directory.
---@field DefaultFile string Default file name.
---@field CustomFile string Custom file name.
---@field Debug boolean Enables diagnostic logging.
---@field ReplaceTables table<string, boolean> Paths replaced instead of merged.
---@field OptionalTypes table<string, string> Types of optional configuration values.
local ConfigLoader = {}
ConfigLoader.__index = ConfigLoader

--- Creates a configuration loader for the built-in and custom directories.
---@param builtInDirectory string Directory path.
---@param customDirectory string Directory path.
---@return ConfigLoader instance
function ConfigLoader:new(builtInDirectory, customDirectory)
    return setmetatable({
        BuiltInDirectory = builtInDirectory,
        CustomDirectory = customDirectory,
        DefaultFile = "default_config.lua",
        CustomFile = "config.lua",
        Debug = false,

        -- Tables that must be replaced instead of merged
        ReplaceTables = {
            ["Config.Partitions"] = true
        },

        -- Optional properties without a default value
        OptionalTypes = {
            ["Config.VideoCard"] = "string",
            ["Config.AMDGPUAddress"] = "string"
        }
    }, self)
end

--- Loads defaults and merges valid user configuration overrides.
---@param filename string|nil Optional custom configuration filename.
---@return table config
function ConfigLoader:load(filename)
    filename = filename or self.CustomFile

    if type(filename) ~= "string" or not filename:match("^[%w_%-]+%.lua$") then
        error("Invalid configuration filename.")
    end

    local defaultPath = self:_joinPath(self.BuiltInDirectory, self.DefaultFile)
    local customPath = self:_joinPath(self.CustomDirectory, filename)
    local defaults, defaultError = self:_loadFile(defaultPath)

    if not defaults then
        error("[ConfigLoader] Unable to load default configuration: " .. tostring(defaultError))
    end

    local custom, customError = self:_loadFile(customPath)

    if not custom then
        Log("[ConfigLoader] Using default configuration: " .. tostring(customError))
        return self:_copy(defaults)
    end

    return self:_merge(defaults, custom, "Config")
end

--- Applies the configured network speed limits to graph scales.
---@param config table Configuration table.
---@return table config
function ConfigLoader:finalize(config)
    config.NetworkLineGraph.Download.Scale = config.Network.DownloadMaxBytesPerSecond
    config.NetworkLineGraph.Upload.Scale = config.Network.UploadMaxBytesPerSecond
    return config
end

--- Writes a loader message when debugging is enabled.
---@private
---@param message string Diagnostic message.
function ConfigLoader:_log(message)
    if self.Debug then
        Log("[ConfigLoader] " .. message)
    end
end

--- Joins a directory and filename using one separator.
---@private
---@param directory string Directory path.
---@param filename string File name.
---@return string path
function ConfigLoader:_joinPath(directory, filename)
    return directory:gsub("/+$", "") .. "/" .. filename
end

--- Recursively copies configuration values.
---@private
---@generic T
---@param value T Value to copy.
---@return T copy
function ConfigLoader:_copy(value)
    if type(value) ~= "table" then
        return value
    end

    local result = {}

    for key, entry in pairs(value) do
        result[key] = self:_copy(entry)
    end

    return result
end

--- Executes a configuration file in an isolated environment and checks its result.
---@private
---@param path string File path or schema property path.
---@return table|nil result
---@return string|nil error
function ConfigLoader:_loadFile(path)
    -- Execute the configuration in an isolated environment
    local environment = {}
    local chunk, loadError = loadfile(path, "t", environment)

    if not chunk then
        return nil, loadError
    end

    local success, result = pcall(chunk)

    if not success then
        return nil, result
    end

    if type(result) ~= "table" then
        return nil, "Configuration must return a table."
    end

    return result
end

--- Merges valid overrides while respecting replacement and optional-type rules.
---@private
---@param defaults table Default values.
---@param overrides table|nil Values overriding defaults.
---@param path string File path or schema property path.
---@return table result
function ConfigLoader:_merge(defaults, overrides, path)
    local result = self:_copy(defaults)

    if type(overrides) ~= "table" then
        return result
    end

    for key, value in pairs(overrides) do
        local currentPath = path .. "." .. tostring(key)
        local defaultValue = defaults[key]
        local expectedType = self.OptionalTypes[currentPath]

        if defaultValue ~= nil then
            expectedType = type(defaultValue)
        end

        if expectedType and type(value) ~= expectedType then
            self:_log("Invalid type: " .. currentPath .. " (expected " .. expectedType .. ", got " .. type(value) .. ")")
        elseif type(value) == "number" and (value ~= value or math.abs(value) == math.huge) then
            self:_log("Invalid number: " .. currentPath)
        elseif type(value) == "table" and type(defaultValue) == "table" and not self.ReplaceTables[currentPath] then
            result[key] = self:_merge(defaultValue, value, currentPath)
        else
            result[key] = self:_copy(value)
            self:_log("Override: " .. currentPath)
        end
    end

    return result
end

return ConfigLoader
