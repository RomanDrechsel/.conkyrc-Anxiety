--- Defines optional paths and semantic validation.
---@class CustomizationRules
---@field validate fun(object: table, context: table|nil): boolean, string|nil Semantic validator.

--- Describes the settings shared by theme and language loaders.
---@class CustomizationLoader
---@field setting string Configuration key.
---@field objectName string Name of the customization object.
---@field schema table Schema definition.
---@field rules CustomizationRules|nil Semantic rules.
---@field dateFormats table<string, boolean>|nil Date format paths.
---@field customDirectory string Custom file directory.
---@field builtInDirectory string Built-in file directory.
---@field fallback string Built-in fallback name.
---@field load fun(self: CustomizationLoader, root: string, load_file: string|nil, context: table|nil): table Load a customization.

--- Loads and validates schema-based customizations.
---@class Customization
local Customization = {}
local UNSET = {}
Customization.UNSET = UNSET

--- Recursively validates schema values.
---@param value any Value to process.
---@param schema table|string Expected type or nested customization schema.
---@param path string File path or schema property path.
---@param dateFormats table<string, boolean>|nil Optional date format paths.
---@return boolean|nil valid
---@return string|nil error
local function validate(value, schema, path, dateFormats)
    -- Handle optional schema types.
    if type(schema) == "string" and schema:sub(-1) == "?" then
        if value == nil then
            return true
        end

        schema = schema:sub(1, -2)
    end

    -- A union is valid when at least one alternative accepts the value.
    if type(schema) == "table" and schema["$union"] ~= nil then
        local errors = {}
        for _, alternative in ipairs(schema["$union"]) do
            local ok, err = validate(value, alternative, path, dateFormats)
            if ok then
                return true
            end
            errors[#errors + 1] = tostring(err)
        end
        return nil, path .. ": no union alternative matched (" .. table.concat(errors, "; ") .. ")"
    end

    local expected = type(schema) == "table" and "table" or schema

    local actual = type(value)
    if actual ~= expected and not (expected == "color" and actual == "string") and not (expected == "integer" and actual == "number") then
        return nil, ("%s: expected %s, got %s"):format(path, expected, actual)
    end

    if expected == "integer" then
        if value % 1 ~= 0 then
            return nil, path .. ": expected a finite integer"
        end
    elseif expected == "color" then
        local hex = value:gsub("^#", "")
        if (#hex ~= 6 and #hex ~= 8) or not hex:match("^%x+$") then
            return nil, path .. ": expected RRGGBB or RRGGBBAA (optionally prefixed with #)"
        end
    elseif expected == "number" and (value ~= value or math.abs(value) == math.huge) then
        return nil, path .. ": expected a finite number"
    elseif type(schema) == "table" and schema["$array"] ~= nil then
        local count, highest = 0, 0
        for key in pairs(value) do
            if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
                return nil, path .. ": expected an array with positive integer indices"
            end
            count = count + 1
            highest = math.max(highest, key)
        end
        if count ~= highest then
            return nil, path .. ": array must not contain holes"
        end
        for index = 1, count do
            local ok, err = validate(value[index], schema["$array"], path .. "[" .. index .. "]", dateFormats)
            if not ok then
                return nil, err
            end
        end
    elseif type(schema) == "table" then
        for key, field in pairs(schema) do
            local optionalKey = key:sub(-1) == "?"
            local name = optionalKey and key:sub(1, -2) or key
            local item = rawget(value, name)
            if not optionalKey or item ~= nil then
                local ok, err = validate(item, field, path .. "." .. name, dateFormats)
                if not ok then return nil, err end
            end
        end
    end

    if dateFormats and dateFormats[path] then
        local ok, formatted = pcall(os.date, value, 0)
        if not ok or type(formatted) ~= "string" then
            return nil, path .. ": invalid date/time format"
        end
    end

    return true
end

--- Loads a customization file with its restricted environment.
---@param path string File path or schema property path.
---@param objectName string Name of the customization object.
---@return any object
---@return string|nil error
---@return integer|nil code
function Customization.read(path, objectName)
    local environment = { UNSET = UNSET }
    if objectName == "Theme" then
        local themeHelpers = require("helpers.theme_helpers")
        environment.font = themeHelpers.font
    end

    local chunk, err = loadfile(path, "t", environment)
    if not chunk then
        local file, _, code = io.open(path, "r")
        if file then
            file:close()
        end
        return nil, err, code
    end

    local ok, result = pcall(chunk)
    if not ok then
        return nil, tostring(result)
    end

    if result == nil then
        result = environment[objectName]
    end
    return result
end

--- Recursively copies tables while preserving scalar values.
---@generic T
---@param value T Value to copy.
---@return T copy
local function deepCopy(value)
    if value == UNSET then return nil end
    if type(value) ~= "table" then
        return value
    end

    local result = {}

    for key, entry in pairs(value) do
        result[key] = deepCopy(entry)
    end

    return result
end

--- Merges customization overrides, replacing schema-defined arrays.
---@param defaults table Default values.
---@param overrides table|nil Values overriding defaults.
---@param schema table|string|nil Schema used to identify replaceable arrays.
---@return table result
local function deepMerge(defaults, overrides, schema)
    -- Preserve defaults when no overrides are provided.
    if overrides == nil then
        return deepCopy(defaults)
    end

    -- Resolve union alternatives before merging tables.
    if type(schema) == "table" and schema["$union"] ~= nil then
        local firstTable = nil
        local matchingTable = nil
        for _, alternative in ipairs(schema["$union"]) do
            if type(alternative) == "table" then
                firstTable = firstTable or alternative
                if validate(overrides, alternative, "", nil) then
                    matchingTable = alternative
                    break
                end
            end
        end
        schema = matchingTable or firstTable
    end

    -- Arrays are replaced as a whole, including explicitly empty arrays.
    if type(schema) == "table" and schema["$array"] ~= nil then
        return deepCopy(overrides)
    end

    local result = deepCopy(defaults)

    for key, value in pairs(overrides) do
        local field = type(schema) == "table" and (schema[key] or schema[tostring(key) .. "?"]) or nil
        if value == UNSET then
            result[key] = nil
        elseif type(value) == "table" and not (type(field) == "table" and field["$array"]) then
            result[key] = deepMerge(type(result[key]) == "table" and result[key] or {}, value, field)
        else
            result[key] = deepCopy(value)
        end
    end

    return result
end

Customization.validate = validate
Customization.merge = deepMerge

--- Selects, merges and validates a custom or built-in customization.
---@param loader CustomizationLoader Customization loader settings.
---@param root string Directory path.
---@param load_file string|nil Requested customization file name.
---@return table object
function Customization.load(loader, root, load_file, context)
    local fallbackObject = nil

    --- Checks schema validity and applies semantic customization rules.
    ---@param object table Customization data table.
    ---@return boolean|nil valid
    ---@return string|nil error
    local function validateObject(object)
        local rules = loader.rules or {}

        -- Validate the schema.
        local ok, err = validate(
            object,
            loader.schema,
            loader.objectName,
            loader.dateFormats
        )
        if not ok then
            return nil, err
        end

        -- Apply semantic customization rules.
        if type(rules.validate) == "function" then
            return rules.validate(object, context)
        end
        return true
    end

    --- Loads and validates the built-in fallback, then returns an independent copy.
    ---@param reason string|nil Optional fallback reason to log.
    ---@return table object
    local function useFallback(reason)
        if reason then
            Log(("%s: %s. Using %s."):format(loader.objectName, reason, loader.fallback))
        end

        if fallbackObject then
            return deepCopy(fallbackObject)
        end

        local path = root .. loader.builtInDirectory .. "/" .. loader.fallback .. ".lua"
        local object, err = Customization.read(path, loader.objectName)

        if not object then
            error(("[Anxiety] Invalid %s fallback at %s: %s"):format(loader.objectName, path, tostring(err)), 0)
        end

        local ok, validationError = validateObject(object)

        if not ok then
            error(("[Anxiety] Invalid %s fallback at %s: %s"):format(loader.objectName, path, tostring(validationError)), 0)
        end

        fallbackObject = object

        return deepCopy(fallbackObject)
    end

    --- Loads a customization, merges fallback properties and validates the result.
    ---@param path string File path or schema property path.
    ---@return table|nil object
    ---@return string|nil error
    ---@return integer|nil code
    local function readValid(path)
        local object, err, code = Customization.read(path, loader.objectName)

        if not object then
            return nil, err, code
        end

        -- Merge missing properties from the fallback object.
        if type(object) ~= "table" then
            return nil, loader.objectName .. ": expected a table"
        end
        object = deepMerge(useFallback(), object, loader.schema)

        -- Validate the complete merged object.
        local ok, validationError = validateObject(object)

        if not ok then
            return nil, validationError
        end

        return object
    end

    if load_file == nil then
        return useFallback()
    end

    local name = type(load_file) == "string" and load_file:gsub("%.lua$", "")
    if not name or not name:match("^[%w_-]+$") then
        return useFallback("invalid file name in " .. loader.setting)
    end

    local file = "/" .. name .. ".lua"
    local path = root .. loader.customDirectory .. file

    local object, err, code = readValid(path)

    if object then
        return object
    end

    -- Fall back immediately if the custom file exists but is invalid.
    if code ~= 2 then
        return useFallback(path .. ": " .. tostring(err))
    end

    if name == loader.fallback then
        return useFallback()
    end

    -- Try the requested built-in customization.
    path = root .. loader.builtInDirectory .. file

    object, err = readValid(path)

    if object then
        return object
    end

    return useFallback(path .. ": " .. tostring(err))
end

return Customization
