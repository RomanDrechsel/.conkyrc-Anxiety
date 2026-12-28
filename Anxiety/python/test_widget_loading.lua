--- Tests global dependencies and shared service lifecycle without Conky.
package.path = "../lua/?.lua;../lua/?/init.lua;" .. package.path
local registry = require("loader.widget_definitions")
local WidgetLoader = require("loader.widget_loader")
local events = {}
local function record(event)
    events[#events+1] = event
end
for _, module in ipairs(registry.Dependencies) do
    package.preload[module] = function()
        record(module)
        return {}
    end
end
for _, definition in ipairs(registry.Widgets) do
    for _, module in ipairs(definition.Dependencies or {}) do
        package.preload[module] = function() return {} end
    end
    package.preload[definition.Module] = function()
        return { Update = function() record(definition.ConfigName) end }
    end
end
local configured
package.preload["services.cpu_stats"] = function()
    record("service loaded")
    return {
        Configure = function(self, ...)
            assert(select("#", ...) == 0)
            configured = Config
            record("configured")
        end,
        Update = function() record("service updated") end,
    }
end
for _, flags in ipairs({ { false, false }, { true, false }, { false, true }, { true, true } }) do
    Config = {}
    for _, definition in ipairs(registry.Widgets) do
        Config[definition.ConfigName] = { Enabled = false }
    end
    Config.CPU.Enabled = flags[1]
    Config.Processes.Enabled = flags[2]
    events = {}
    configured = nil
    for _, module in ipairs(registry.Dependencies) do
        package.loaded[module] = nil
    end
    package.loaded["services.cpu_stats"] = nil
    local loader = WidgetLoader:new()
    loader:Load(registry, Config)
    for index, module in ipairs(registry.Dependencies) do
        assert(events[index] == module)
    end
    local enabled = flags[1] or flags[2]
    assert(#loader.Services == (enabled and 1 or 0))
    if enabled then
        assert(configured == Config)
        assert(events[4] == "service loaded" and events[5] == "configured" and #events == 5)
    else
        assert(configured == nil and #events == 3)
    end
    events = {}
    loader:Update(nil)
    local expected = {}
    if enabled then
        expected[#expected+1] = "service updated"
    end
    if flags[1] then
        expected[#expected+1] = "CPU"
    end
    if flags[2] then
        expected[#expected+1] = "Processes"
    end
    assert(table.concat(events, ",") == table.concat(expected, ","))
end
print("Passed widget loader lifecycle tests")
