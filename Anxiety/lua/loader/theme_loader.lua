local customization = require("loader.customization")

local ThemeLoader = {
    setting = "Config.Theme",
    objectName = "Theme",
    schema = require("loader.customization_schema").theme,
    rules = require("loader.customization_rules").theme,
    customDirectory = "customizable/themes",
    builtInDirectory = "lua/buildIn/themes",
    fallback = "theme_nebula"
}

ThemeLoader.load = customization.load

-- Create an independent copy of a value.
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

-- Keep graph data settings while applying only fields
-- declared by the theme schema.
local function applyFields(target, style, schema, keepExisting)
    if type(style) ~= "table" then
        return
    end

    for key, field in pairs(schema) do
        local value = style[key]

        if value ~= nil then
            if type(field) == "table" then
                if field["$array"] ~= nil then
                    -- Arrays must be replaced instead of merged.
                    if not keepExisting or target[key] == nil then
                        target[key] = deepCopy(value)
                    end
                else
                    -- Recursively apply regular table fields.
                    local values = type(target[key]) == "table"
                        and target[key] or {}

                    target[key] = values

                    applyFields(
                        values,
                        value,
                        field,
                        keepExisting
                    )
                end
            elseif not keepExisting or target[key] == nil then
                target[key] = value
            end
        end
    end
end

function ThemeLoader:apply(config, theme)
    -- Older configurations without Config.Theme
    -- can still supply their own styles.
    applyFields(
        config,
        theme,
        self.schema,
        config.Theme == nil
    )
end

return ThemeLoader
