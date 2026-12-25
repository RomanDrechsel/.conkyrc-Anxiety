local customization = require("loader.customization")

--- Loads localized strings and validates date formats.
--- @class LanguageLoader: CustomizationLoader
local LanguageLoader = {
    setting = "Config.Language",
    objectName = "Locale",
    schema = require("loader.customization_schema").language,
    dateFormats = { ["Locale.ClockWidget_TimeFormat"] = true, ["Locale.ClickWidget_DateFormat"] = true },
    customDirectory = "customizable/languages",
    builtInDirectory = "lua/buildIn/languages",
    fallback = "en",
}

LanguageLoader.load = customization.load

return LanguageLoader
