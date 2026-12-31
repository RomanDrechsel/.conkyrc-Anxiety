--- Initializes Anxiety and coordinates data updates and widget rendering.

--[[

Conky:
https://conky.cc/

]]  --

local pwd = debug.getinfo(1, "S").source:sub(2):match("^.*/") or "./"

--- Adds a directory to the Lua module search path.
--- @param directory string Relative directory.
local function addModulePath(directory)
    local path = pwd .. directory

    if path:sub(-1) ~= "/" then
        path = path .. "/"
    end

    package.path = table.concat({
        path .. "?.lua",
        path .. "?/init.lua",
        package.path,
    }, ";")
end

addModulePath("")  -- my stuff
addModulePath("vendor/lunajson/src")  -- json implementation - https://github.com/grafi-tt/lunajson

require("helpers.functions")
LunaJson = require("lunajson")
MouseManager = require("services.mouse_manager"):new()

-- Load config
local root = pwd .. "../"
local ConfigLoader = require("loader.config_loader")
local configLoader = ConfigLoader:new(pwd .. "buildIn/", pwd .. "../customizable/")
configLoader.Debug = false
--- @type DefaultConfig
Config = configLoader:load()

-- Load theme independently from the application configuration.
local themeLoader = require("loader.theme_loader")
--- @type DefaultTheme
Theme = themeLoader:load(root, Config.Theme, Config)

-- load
--- @class LoadedLocaleClass: LocaleClass
Locale = require("loader.language_loader"):load(root, Config.Language)

Log("Using localization: '" .. Config.Language .. "'")
Log("Using theme: '" .. Config.Theme .. "'")

--- check, if all dependency packages are installed
do
    require("helpers.dependency_check")
    DependenciesResult = CheckDependencies({
        {
            Command = "wl-copy",
            Package = "wl-clipboard",
            Description = "Clipboard support under Wayland",
            When = function()
                return os.getenv("XDG_SESSION_TYPE") == "wayland"
            end,
        },
        {
            Command = "xclip",
            Description = "Clipboard support under X11",
            When = function()
                return os.getenv("XDG_SESSION_TYPE") == "x11"
            end,
        },
        {
            Command = "nvidia-smi",
            Description = "NVIDIA GPU monitoring",
            TestCommand = "nvidia-smi -L",
            Packages = {
                pacman = "nvidia-utils",
            },
            When = function()
                return Config.GPU ~= nil and Config.GPU.Driver == "nvidia"
            end,
        },
    })

    if not DependenciesResult.Success then
        os.exit(1, true)
        return
    end

    package.loaded["helpers.dependency_check"] = nil
end
collectgarbage("collect")

require("cairo")
CacheDir = HomePath() .. ".cache/conky-Anxiety/"

local widgetLoader = require("loader.widget_loader"):new()

CopyToClipboard("ogog")


--- Refreshes system data and renders the enabled widgets into the Conky surface.
--- @diagnostic disable-next-line: lowercase-global
function conky_pre()
    if conky_window == nil or conky_window.width <= 0 or conky_window.height <= 0 then
        return
    end

    local cs = conky_surface()
    if not cs then
        Log("No cairo surface")
        return
    end
    local cr = cairo_create(cs)
    if not cr then
        return
    end
    widgetLoader:Update(cr)
    Draw:WindowBackground(cr, conky_window)
    widgetLoader:Display(cr, Theme.MarginY, conky_window.height)
    Draw:WindowBorder(cr, conky_window)
    cairo_destroy(cr)
end

--- Register mouse events for the conky window.
--- @param event ConkyMouseEvent The mouse event data.
--- @diagnostic disable-next-line: lowercase-global
function conky_mouse_event(event)
    return MouseManager:Handle(event)
end
