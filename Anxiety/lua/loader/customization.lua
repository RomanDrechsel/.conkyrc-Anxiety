local Customization = {}

local function validate(value, schema, path, optional, dateFormats)
    local expected = type(schema) == "table" and "table" or schema
    if value == nil and optional[path] then
        return true
    end

    local actual = type(value)
    if actual ~= expected and not (expected == "color" and actual == "string") then
        return nil, ("%s: expected %s, got %s"):format(path, expected, actual)
    end

    if expected == "color" then
        local hex = value:gsub("^#", "")
        if (#hex ~= 6 and #hex ~= 8) or not hex:match("^%x+$") then
            return nil, path .. ": expected RRGGBB or RRGGBBAA (optionally prefixed with #)"
        end
    elseif expected == "number" and (value ~= value or math.abs(value) == math.huge) then
        return nil, path .. ": expected a finite number"
    elseif expected == "table" and schema["$array"] ~= nil then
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
            local ok, err = validate(value[index], schema["$array"],
                path .. "[" .. index .. "]", optional, dateFormats)
            if not ok then
                return nil, err
            end
        end
    elseif expected == "table" then
        for key, field in pairs(schema) do
            local ok, err = validate(rawget(value, key), field, path .. "." .. key, optional, dateFormats)
            if not ok then
                return nil, err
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

function Customization.read(path, objectName)
    local environment = {}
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

local function deepCopy(value)
    if type(value) ~= "table" then
        return value
    end

    local result = {}

    for key, entry in pairs(value) do
        result[key] = deepCopy(entry)
    end

    return result
end

local function deepMerge(defaults, overrides, schema)
    -- Arrays are replaced as a whole, including explicitly empty arrays.
    if type(schema) == "table" and schema["$array"] ~= nil then
        return deepCopy(overrides)
    end
    local result = deepCopy(defaults)

    for key, value in pairs(overrides) do
        if type(value) == "table" and type(result[key]) == "table" then
            result[key] = deepMerge(result[key], value,
                type(schema) == "table" and schema[key] or nil)
        else
            result[key] = deepCopy(value)
        end
    end

    return result
end

function Customization.load(loader, root, load_file)
    local fallbackObject = nil

    local function validateObject(object)
        local ok, err = validate(
            object,
            loader.schema,
            loader.objectName,
            loader.optional or {},
            loader.dateFormats
        )
        if not ok then
            return nil, err
        end

        -- Apply semantic theme rules after structural validation.
        if loader.objectName == "Theme" then
            local rules = require("loader.customization_rules")
            return rules.theme.validate(object)
        end
        return true
    end

    local function useFallback(reason)
        if reason then
            print(("[Anxiety] %s: %s. Using %s."):format(loader.objectName, reason, loader.fallback))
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
