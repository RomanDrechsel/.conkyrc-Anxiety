--- Initializes Anxiety and coordinates data updates and widget rendering.

--[[

Conky:
https://conky.cc/

]] --

local pwd = debug.getinfo(1, "S").source:sub(2):match("^.*/") or "./"

--- Adds a directory to the Lua module search path.
---@param directory string Relative directory.
local function addModulePath(directory)
    local path = pwd .. directory

    if path:sub(-1) ~= "/" then
        path = path .. "/"
    end

    package.path = table.concat({
        path .. "?.lua",
        path .. "?/init.lua",
        package.path
    }, ";")
end

addModulePath("") -- my stuff
addModulePath("vendor/lunajson/src") -- json implementation - https://github.com/grafi-tt/lunajson

LunaJson = require("lunajson")
require("helpers.functions")

-- Load config
local root = pwd .. "../"
local ConfigLoader = require("loader.config_loader")
local configLoader = ConfigLoader:new(pwd .. "buildIn/", pwd .. "../customizable/")
configLoader.Debug = false
---@type AnxietyConfig
Config = configLoader:load() --[[@as AnxietyConfig]]

-- load theme and merge with config
local themeLoader = require("loader.theme_loader")
---@type AnxietyTheme
Theme = themeLoader:load(root, Config.Theme, Config) --[[@as AnxietyTheme]]
themeLoader:apply(Config, Theme)

-- load locale
---@type AnxietyLocale
Locale = require("loader.language_loader"):load(root, Config.Language) --[[@as AnxietyLocale]]

Log("Using localization: '" .. Config.Language .. "'")
Log("Using theme: '" .. Config.Theme .. "'")

require('cairo')
CacheDir = HomePath() .. ".cache/conky-Anxiety/"

require('helpers.timer')
require('helpers.draw')
require('graphs.graphstyle')

local widgetLoader = require("loader.widget_loader"):new()
widgetLoader:Load(require("loader.widget_definitions"), Config)

--- Refreshes system data and renders the enabled widgets into the Conky surface.
---@diagnostic disable-next-line: lowercase-global
function conky_pre()
    if conky_window == nil or conky_window.width <= 0 or conky_window.height <= 0 then
        return
    end

    widgetLoader:Update()
    local cs = conky_surface()
    if not cs then
        Log("No cairo surface")
        return
    end
    local cr = cairo_create(cs)
    if not cr then
        return
    end

    Draw:WindowBackground(cr, conky_window)
    widgetLoader:Display(cr, Config.MarginY, conky_window.height)
    Draw:WindowBorder(cr, conky_window)
    cairo_destroy(cr)
end
