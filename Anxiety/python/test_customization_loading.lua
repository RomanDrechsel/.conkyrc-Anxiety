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
    local settings = { "return { Theme = 'test', Disk.Partitions = {}," }
    for _, definition in ipairs(Definitions) do
        settings[#settings+1] = definition.Name .. " = { Enabled = false },"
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
    assert(#config.Partitions == 0)
    local loader = setmetatable({ customDirectory = directory .. "/themes", builtInDirectory = "../lua/buildIn/themes" }, { __index = ThemeLoader })
    local theme = loader:load("", config.Theme, config)
    assert(theme.Text == nil and theme.WindowBorder.Left == nil and theme.LineGraph == nil)
    loader:apply(config, theme)
    assert(config.Clock.Enabled == false and config.Clock.FontSize == nil)
    assert(config.GPU.Enabled == false and config.GPU.Driver == "nvidia")
    assert(config.Text == nil and config.LineGraph == nil)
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
