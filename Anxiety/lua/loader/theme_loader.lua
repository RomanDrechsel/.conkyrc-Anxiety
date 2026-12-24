local customization = require("loader.customization")

--- Loads and validates themes independently of application configuration.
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

--- Loads the selected theme, using the configuration only for validation.
---@param root string Project root directory.
---@param filename string|nil Theme name.
---@param config DefaultConfig|nil Active application configuration.
---@return DefaultTheme theme
function ThemeLoader:load(root, filename, config)
    return customization.load(self, root, filename, config) --[[@as DefaultTheme]]
end

return ThemeLoader
