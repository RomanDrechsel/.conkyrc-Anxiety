--- @class WidgetDefinition
--- @field Name string Configuration section name.
--- @field Module string Default Lua module name.
--- @field Modules table<string, string>|nil Alternative modules by driver.
--- @field Update boolean Whether to call the update method.
--- @field Display boolean Whether to call the display method.
--- @field Dependencies string[]|nil Shared helper modules.
--- @field Services table<string, string>|nil Named service dependencies.

--- @class WidgetRegistry
--- @field Dependencies string[] Global helper modules loaded even without active widgets.
--- @field Widgets WidgetDefinition[] Ordered widget definitions.

--- @class ActiveWidget
--- @field Name string Widget name.
--- @field Instance table Loaded module instance.
--- @field Update (fun(instance: table, cr: cairo_t))|nil Cached update method.
--- @field Display (fun(instance: table, cr: cairo_t, y: number): number|nil)|nil Cached display method.

--- Loads enabled widgets and caches their available lifecycle methods.
--- @class WidgetLoader
--- @field Widgets ActiveWidget[] Active widgets in display order.
--- @field Services table[] Active update services.
--- @field private _loadedServices table<string, table> Cached service instances.
local WidgetLoader = {}
WidgetLoader.__index = WidgetLoader

function WidgetLoader:new()
    return setmetatable({ Widgets = {}, Services = {} }, self)
end

--- Missing Enabled inherits the enabled default; false disables the widget.
--- @param registry WidgetRegistry Widget registry.
--- @param config DefaultConfig Application configuration.
function WidgetLoader:Load(registry, config)
    self.Widgets = {}
    self.Services = {}
    self._loadedServices = {}
    for _, module in ipairs(registry.Dependencies) do
        require(module)
    end

    for _, definition in ipairs(registry.Widgets) do
        local settings = config[definition.Name]
        if not settings or settings.Enabled ~= false then
            for _, dependency in ipairs(definition.Dependencies or {}) do
                require(dependency)
            end

            local services = {}

            for name, serviceModule in pairs(definition.Services or {}) do
                services[name] = self:_loadService(serviceModule)
            end
            local module = definition.Module
            if definition.Modules then
                module = assert(definition.Modules[settings and settings.Driver or "nvidia"], "Unsupported GPU driver")
            end
            local widget = require(module)
            assert(type(widget) == "table", module .. " must return a widget table")
            local instance = widget
            if type(widget.new) == "function" then
                instance = widget:new(services)
            end

            self.Widgets[#self.Widgets+1] = {
                Name = definition.Name,
                Instance = instance,
                Update = definition.Update and type(instance.Update) == "function" and instance.Update or nil,
                Display = definition.Display and type(instance.Display) == "function" and instance.Display or nil,
            }
        end
    end
end

function WidgetLoader:Update(cr)
    for _, service in ipairs(self.Services) do
        service:Update()
    end
    for _, widget in ipairs(self.Widgets) do
        if widget.Update then
            widget.Update(widget.Instance, cr)
        end
    end
end

--- Renders active widgets in registry order without resetting the layout on nil returns.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Current vertical position.
--- @param height number Available window height.
--- @return number y
function WidgetLoader:Display(cr, y, height)
    for _, widget in ipairs(self.Widgets) do
        if y >= height then
            break
        end
        if widget.Display then
            y = widget.Display(widget.Instance, cr, y) or y
        end
    end
    return y
end

--- Loads and initializes a shared service.
--- @private
--- @param module string
--- @return table
function WidgetLoader:_loadService(module)
    if self._loadedServices[module] then
        return self._loadedServices[module]
    end

    local service = require(module)

    assert(type(service) == "table", module .. " must return a service table")

    if type(service.new) == "function" then
        service = service:new()
    end

    if type(service.Configure) == "function" then
        service:Configure()
    end

    self._loadedServices[module] = service

    if type(service.Update) == "function" then
        self.Services[#self.Services+1] = service
    end

    return service
end

return WidgetLoader
