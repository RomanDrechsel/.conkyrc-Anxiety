--- Initializes Anxiety and coordinates data updates and widget rendering.

--[[

Conky:
https://conky.cc/

]] --

local pwd = debug.getinfo(1, "S").source:sub(2):match("^.*/") or "./"
package.path = pwd .. "?.lua;" .. package.path

JSON = require("helpers.json")
require("helpers.functions")

-- Load config
local root = pwd .. "../"
local ConfigLoader = require("loader.config_loader")
local configLoader = ConfigLoader:new(pwd .. "buildIn/", pwd .. "../customizable/")
configLoader.Debug = true
Config = configLoader:load()

-- load theme and merge with config
local themeLoader = require("loader.theme_loader")
Theme = themeLoader:load(root, Config.Theme)
themeLoader:apply(Config, Theme)

-- load locale
Locale = require("loader.language_loader"):load(root, Config.Language)

configLoader:finalize(Config)

Log("Using localization: '" .. Config.Language .. "'")
Log("Using theme: '" .. Config.Theme .. "'")

require('cairo')
CacheDir = HomePath() .. ".cache/conky-Anxiety/"

require('helpers.timer')
require('helpers.draw')
require("helpers.sensors")
require('graphs.graph_style')
require('graphs.linegraph')
require('graphs.piegraph')
require('graphs.bargraph')
require('widgets.clock')
require('widgets.system')
require("widgets.gpu_nvidia")
require("widgets.cpu")
require("widgets.harddisk")
require("widgets.ram")
require("widgets.network")
require("widgets.processes")

--- Refreshes system data and renders the widgets into the Conky surface.
function conky_pre() -- called before drawing
    if conky_window == nil or conky_window.width <= 0 or conky_window.height <= 0 then
        return
    end

    -- update ticks for some classes
    if Sensors then
        Sensors:Update()
    end


    if GPU_Nvidia then
        GPU_Nvidia:Update()
    elseif GPU_AMD then
        GPU_AMD:Update()
    end

    if Disk then
        Disk:Update()
    end

    if RAM then
        RAM:Update()
    end

    if NET then
        NET:Update()
    end

    -- create cairo surface and cairo context to draw on
    local cs = conky_surface()
    if not cs then
        Log("No cairo surface")
        return
    end
    local cr = cairo_create(cs)

    -- Draw all widgets
    if cr then
        if Draw then
            Draw:WindowBackground(cr, conky_window)
        end

        local y = Config.MarginY
        if Clock then
            y = Clock:Display(cr, y)
        end
        if System and y < conky_window.height then
            y = System:Display(cr, y)
        end
        if CPU and y < conky_window.height then
            y = CPU:Display(cr, y) or 0
        end
        if RAM and y < conky_window.height then
            y = RAM:Display(cr, y) or 0
        end

        if y < conky_window.height then
            if GPU_Nvidia then
                y = GPU_Nvidia:Display(cr, y) or 0
            elseif GPU_AMD then
                y = GPU_AMD:Display(cr, y) or 0
            end
        end
        if Disk and y < conky_window.height then
            y = Disk:Display(cr, y)
        end
        if NET and y < conky_window.height then
            y = NET:Display(cr, y) or 0
        end
        if Processes then
            y = Processes:Display(cr, y)
        end

        if Draw then
            Draw:WindowBorder(cr, conky_window)
        end
    end

    -- destory cairo context
    cairo_destroy(cr)
end
