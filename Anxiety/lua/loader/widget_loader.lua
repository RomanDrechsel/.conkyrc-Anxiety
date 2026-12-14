--- @class WidgetServiceDefinition
--- @field Module string Lua module name.
--- @field When (fun(config: table): any)|nil Optional service predicate.

--- @class WidgetDefinition
--- @field Name string Configuration section name.
--- @field Module string Default Lua module name.
--- @field Modules table<string, string>|nil Alternative modules by driver.
--- @field Update boolean Whether to call the update method, if present.
--- @field Display boolean Whether to call the display method, if present.
--- @field Dependencies string[]|nil Shared helper modules.
--- @field Services WidgetServiceDefinition[]|nil Shared update services.

--- @class ActiveWidget
--- @field Name string Widget name.
--- @field Instance table Loaded module instance.
--- @field Update (fun(instance: table, cr: cairo_t))|nil Cached update method.
--- @field Display (fun(instance: table, cr: cairo_t, y: number): number|nil)|nil Cached display method.

--- Loads enabled widgets and caches their available lifecycle methods.
--- @class WidgetLoader
--- @field Widgets ActiveWidget[] Active widgets in display order.
--- @field Services table[] Active update services.
local WidgetLoader = {}
WidgetLoader.__index = WidgetLoader

function WidgetLoader:new()
    return setmetatable({ Widgets = {}, Services = {} }, self)
end

--- Missing Enabled inherits the enabled default; false disables the widget.
--- @param definitions WidgetDefinition[] Ordered widget registry.
--- @param config table Effective configuration.
function WidgetLoader:Load(definitions, config)
    self.Widgets = {}
    self.Services = {}
    local loadedServices = {}
    for _, definition in ipairs(definitions) do
        local settings = config[definition.Name]
        if not settings or settings.Enabled ~= false then
            for _, service in ipairs(definition.Services or {}) do
                if not loadedServices[service.Module] and (not service.When or service.When(config)) then
                    local instance = require(service.Module)
                    loadedServices[service.Module] = true
                    if type(instance.Update) == "function" then
                        self.Services[#self.Services+1] = instance
                    end
                end
            end
            for _, module in ipairs(definition.Dependencies or {}) do
                require(module)
            end
            local module = definition.Module
            if definition.Modules then
                module = assert(definition.Modules[settings and settings.Driver or "nvidia"], "Unsupported GPU driver")
            end
            local instance = require(module)
            assert(type(instance) == "table", module .. " must return a widget table")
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
        if y >= height then break end
        if widget.Display then
            y = widget.Display(widget.Instance, cr, y) or y
        end
    end
    return y
end

return WidgetLoader
