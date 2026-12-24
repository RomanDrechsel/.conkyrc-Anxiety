--- Ordered widget definitions. Modules are loaded only after configuration is available.
--- @type WidgetDefinition[]
local definitions = {
    { Name = "Clock", Module = "widgets.clock", Update = false, Display = true },
    { Name = "System", Module = "widgets.system", Update = false, Display = true },
    { Name = "CPU", Module = "widgets.cpu", Update = true, Display = true, Dependencies = { "graphs.piegraph", "graphs.linegraph", "helpers.temperature" }, Services = { CPUStats = "services.cpu_stats" } },
    { Name = "RAM", Module = "widgets.ram", Update = true, Display = true, Dependencies = { "graphs.linegraph" } },
    { Name = "GPU", Module = "widgets.gpu_nvidia", Update = true, Display = true, Dependencies = { "graphs.linegraph", "helpers.temperature" }, Modules = { nvidia = "widgets.gpu_nvidia", amd = "widgets.gpu_amd" } },
    { Name = "Disk", Module = "widgets.harddisk", Update = true, Display = true, Dependencies = { "graphs.bargraph", "services.storage", "helpers.temperature" }, Services = { Storage = "services.storage" } },
    { Name = "Network", Module = "widgets.network", Update = true, Display = true, Dependencies = { "graphs.linegraph" } },
    { Name = "Processes", Module = "widgets.processes", Update = true, Display = true, Services = { CPUStats = "services.cpu_stats" } },
}

--- @type WidgetRegistry
local registry = {
    Dependencies = { "helpers.timer", "helpers.draw", "graphs.graphstyle" },
    Widgets = definitions,
}

return registry
