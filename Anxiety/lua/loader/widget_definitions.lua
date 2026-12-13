--- Ordered widget definitions. Modules are loaded only after configuration is available.
--- @type WidgetDefinition[]
local definitions = {
    { Name = "Clock", Module = "widgets.clock", Update = false, Display = true },
    { Name = "System", Module = "widgets.system", Update = false, Display = true },
    {
        Name = "CPU",
        Module = "widgets.cpu",
        Update = false,
        Display = true,
        Dependencies = { "graphs.piegraph", "graphs.linegraph" },
        Services = {
            {
                Module = "helpers.sensors",
                When = function(config)
                    local graph = config.PieGraph and config.PieGraph.Graph
                    return graph and graph.Color and graph.Label and config.Temperature and config.Temperature.CPU
                end
            },
        }
    },
    { Name = "RAM", Module = "widgets.ram", Update = true, Display = true, Dependencies = { "graphs.linegraph" } },
    { Name = "GPU", Module = "widgets.gpu_nvidia", Update = true, Display = true, Dependencies = { "graphs.linegraph" }, Modules = { nvidia = "widgets.gpu_nvidia", amd = "widgets.gpu_amd" } },
    { Name = "Disk", Module = "widgets.harddisk", Update = true, Display = true, Dependencies = { "graphs.bargraph", "helpers.storage" } },
    { Name = "Network", Module = "widgets.network", Update = true, Display = true, Dependencies = { "graphs.linegraph" } },
    { Name = "Processes", Module = "widgets.processes", Update = true, Display = true },
}

return definitions
