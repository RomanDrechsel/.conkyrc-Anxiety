--- Integration test for the actual config and theme loaders (no Conky required).
package.path = "../lua/?.lua;../lua/?/init.lua;" .. package.path
local ConfigLoader = require("loader.config_loader")
local ThemeLoader = require("loader.theme_loader")
local Definitions = require("loader.widget_definitions")
local Customization = require("loader.customization")
local Schema = require("loader.customization_schema")
function Log() end

local directory = os.tmpname()
os.remove(directory)
local quoted = "'" .. directory:gsub("'", "'\\''") .. "'"
assert(os.execute("mkdir -p " .. quoted .. "/themes"))
local function write(file, content)
    local handle = assert(io.open(directory .. "/" .. file, "w"))
    handle:write(content)
    handle:close()
end
local function run()
    local settings = { "return { Theme = 'test'," }
    for _, definition in ipairs(Definitions) do
        if definition.Name == "Disk" then
            settings[#settings+1] = "Disk = { Enabled = false, Partitions = {} },"
        else
            settings[#settings+1] = definition.Name .. " = { Enabled = false },"
        end
    end
    settings[#settings+1] = "}"
    write("config.lua", table.concat(settings, "\n"))
    write("themes/test.lua", [[
        Theme = {
            Clock = UNSET, Date = UNSET, Text = UNSET, Header = UNSET,
            WindowBackgroundColor = UNSET, WindowBorder = { Left = UNSET },
            GPU = UNSET, NetworkLineGraph = UNSET, Temperature = UNSET,
            LineGraph = UNSET, PieGraph = UNSET, BarGraph = UNSET,
        }
    ]])
    local config = ConfigLoader:new("../lua/buildIn", directory):load()
    for _, definition in ipairs(Definitions) do assert(config[definition.Name].Enabled == false) end
    assert(#config.Disk.Partitions == 0)
    local loader = setmetatable({ customDirectory = directory .. "/themes", builtInDirectory = "../lua/buildIn/themes" }, { __index = ThemeLoader })
    local theme = loader:load("", config.Theme, config)
    assert(theme.Text == nil and theme.WindowBorder.Left == nil and theme.LineGraph == nil)
    assert(loader.apply == nil)
    assert(config.Clock.Enabled == false and config.Clock.FontSize == nil)
    assert(config.GPU.Enabled == false and config.GPU.Driver == "nvidia")
    assert(config.Text == nil and config.LineGraph == nil)
    assert(config.MarginX == nil and config.WindowBorder == nil)
    assert(config.GPU.LineGraph == nil and config.CPU.TemperatureColors == nil)
    assert(theme.GPU == nil and theme.CPU.TemperatureColors ~= nil)
    assert(theme.Disk.Enabled == nil and theme.Disk.Partitions == nil)
    assert(theme.Processes.MaxProcesses == nil)

    -- Loading a second theme must not alter either the config or the first theme.
    write("themes/second.lua", "return { MarginX = 25, Clock = { FontSize = 32 }, GPU = { UtilizationFont = { FontSize = 15 } } }")
    local second = loader:load("", "second", config)
    assert(second.MarginX == 25 and second.Clock.FontSize == 32)
    assert(second.GPU.UtilizationFont.FontSize == 15)
    assert(second.GPU.Driver == nil and second.Clock.Enabled == nil)
    assert(config.MarginX == nil and config.Clock.FontSize == nil)
    assert(config.GPU.Enabled == false and config.GPU.Driver == "nvidia")
    assert(theme.Clock == nil and theme.GPU == nil)
    second.Disk.TemperatureColors.NormalColor = "#123456"
    assert(theme.Disk.TemperatureColors.NormalColor ~= "#123456")

    -- Graph instances use theme defaults and keep their overrides independent.
    Config = config
    Theme = second
    dofile("../lua/helpers/functions.lua")
    require("graphs.linegraph")
    require("graphs.bargraph")
    require("graphs.piegraph")
    local line = LineGraph:new({ DefaultHeight = 42 })
    local bar = BarGraph:new(nil, 18)
    local pie = PieGraph:new(nil)
    assert(line.Config.DefaultHeight == 42 and Theme.LineGraph.DefaultHeight ~= 42)
    assert(bar.Height == 18 and bar.Config.Graph.StartColor == Theme.BarGraph.Graph.StartColor)
    assert(pie.Config.Graph.StartColor == Theme.PieGraph.Graph.StartColor)
    pie.Config.Graph.StartColor = "#123456"
    assert(Theme.PieGraph.Graph.StartColor ~= "#123456")
    assert(Config.LineGraph == nil and Config.BarGraph == nil and Config.PieGraph == nil)

    -- Without a custom configuration, defaults must remain separate as well.
    local defaultsConfig = ConfigLoader:new("../lua/buildIn", directory):load("missing.lua")
    assert(defaultsConfig.Clock.Enabled == true and defaultsConfig.Text == nil)
    local defaultsTheme = loader:load("", defaultsConfig.Theme, defaultsConfig)
    assert(defaultsTheme.Clock.FontSize ~= nil and defaultsTheme.Clock.Enabled == nil)
    assert(defaultsTheme.GPU.Driver == nil and defaultsConfig.GPU.LineGraph == nil)

    -- An incomplete theme must fall back when an enabled widget needs text styles.
    local fallback = loader:load("", "test", defaultsConfig)
    assert(fallback.Text ~= nil and fallback.GPU ~= nil)
    assert(defaultsConfig.Text == nil and defaultsConfig.GPU.LineGraph == nil)

    -- An invalid setting must not silently restore enabled widgets.
    write("config.lua", "return { Clock = { Enabled = false }, Network = { Interface = 123 } }")
    assert(not pcall(function() ConfigLoader:new("../lua/buildIn", directory):load() end))
    -- A required layout field cannot be explicitly removed.
    local defaults = assert(Customization.read("../lua/buildIn/themes/theme_nebula.lua", "Theme"))
    local invalid = Customization.merge(defaults, { MarginX = Customization.UNSET }, Schema.theme)
    assert(not Customization.validate(invalid, Schema.theme, "Theme"))
end
local ok, err = pcall(run)
os.execute("rm -rf -- " .. quoted)
assert(ok, err)
print("Passed config and theme loader integration tests")
