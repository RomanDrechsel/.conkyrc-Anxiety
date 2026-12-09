local customization = require("loader.customization")

--- Loads themes and applies their styles to the active configuration.
---@class ThemeLoader: CustomizationLoader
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
--- Recursively copies tables while preserving scalar values.
---@generic T
---@param value T Value to copy.
---@return T copy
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
--- Applies schema-defined theme fields while optionally preserving existing values.
---@param target table Customization data table.
---@param style table Customization data table.
---@param schema table|string Expected type or nested customization schema.
---@param keepExisting boolean Whether existing target fields are preserved.
local function applyFields(target, style, schema, keepExisting)
    if type(style) ~= "table" or type(schema) ~= "table" then
        return
    end

    for schemaKey, field in pairs(schema) do
        local key = schemaKey:gsub("%?$", "")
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
        elseif not keepExisting then
            -- Explicitly removed styles must not survive as legacy config values.
            if type(field) == "table" and not field["$array"] and type(target[key]) == "table" then
                applyFields(target[key], {}, field, false)
                if next(target[key]) == nil then target[key] = nil end
            else
                target[key] = nil
            end
        end
    end
end

--- Applies schema-defined theme styles to the active configuration.
---@param config table Configuration table.
---@param theme table Customization data table.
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
