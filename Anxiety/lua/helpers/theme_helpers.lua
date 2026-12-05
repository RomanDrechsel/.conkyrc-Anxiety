--- Describes a Cairo font style.
---@class FontStyle
---@field FontFamily string|nil Family name.
---@field FontSize number|nil Font size.
---@field FontColor string|nil Hexadecimal color.
---@field Bold boolean|nil Bold weight flag.

--- Provides constructors used by theme files.
---@class ThemeHelpers
local ThemeHelpers = {}

--- Creates a font style table.
---@param family string Font family name.
---@param size number Font size in Cairo user units.
---@param color string|nil Hexadecimal color.
---@param bold boolean|nil Whether to use bold font weight.
---@return FontStyle font
function ThemeHelpers.font(family, size, color, bold)
    return {
        FontFamily = family,
        FontSize = size,
        FontColor = color,
        Bold = bold
    }
end

return ThemeHelpers
