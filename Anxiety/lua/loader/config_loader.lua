local Customization = require("loader.customization")
local schema = require("loader.customization_schema").config
local rules = require("loader.customization_rules").config

--- Loads and merges user configuration with built-in defaults.
---@class ConfigLoader
---@field BuiltInDirectory string Built-in configuration directory.
---@field CustomDirectory string User configuration directory.
---@field DefaultFile string Default file name.
---@field CustomFile string Custom file name.
---@field Debug boolean Enables diagnostic logging.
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
        Debug = false
    }, self)
end

--- Loads defaults and merges valid user configuration overrides.
---@param filename string|nil Optional custom configuration filename.
---@return DefaultConfig config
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

    local valid, defaultValidationError = Customization.validate(defaults, schema, "Config")
    if valid then valid, defaultValidationError = rules.validate(defaults) end
    if not valid then error("[ConfigLoader] Invalid defaults: " .. tostring(defaultValidationError), 0) end

    local custom, customError = self:_loadFile(customPath)

    if not custom then
        local file = io.open(customPath, "r")
        if file then
            file:close()
            error("[ConfigLoader] Invalid custom configuration: " .. tostring(customError), 0)
        end
        Log("[ConfigLoader] Using default configuration: " .. tostring(customError))
        return self:_copy(defaults) --[[@as DefaultConfig]]
    end

    local merged = Customization.merge(defaults, custom, schema)
    local ok, err = Customization.validate(merged, schema, "Config")
    if ok then ok, err = rules.validate(merged) end
    if not ok then
        -- Do not silently re-enable widgets by replacing an invalid custom config with defaults.
        error("[ConfigLoader] Invalid configuration: " .. tostring(err), 0)
    end
    self:_log("Loaded configuration: " .. customPath)
    return merged --[[@as DefaultConfig]]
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
    local environment = { UNSET = Customization.UNSET }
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

return ConfigLoader
