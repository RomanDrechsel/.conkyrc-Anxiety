--- @alias ServicesNames "MouseManager"|"Storage"|"CPUStats" all services names.

--- @alias LoadedServices table<ServicesNames, IService>

--- @class WidgetDefinition
--- @field ConfigName WidgetName Configuration and Theme section name.
--- @field Dependencies? string[] Required helper modules.
--- @field Services? ServicesNames[] Required services.

--- @class IWidget Defines the common widget interface.
--- @field new fun(self: IWidget, services: LoadedServices|nil) Creates a new widget instance.
--- @field GetDefinition fun(self: IWidget): WidgetDefinition Returns the widget definition.
--- @field Display fun(self: IWidget, cr: cairo_t, y: number): number y y coordinate of the lower edge of the widget.
--- @field Update? fun(self: IWidget, cr: cairo_t) Updates the widget data.

--- @class IService Defines the common service interface.
--- @field Update? fun(self: IService) Updates the service.

--- @class ActiveWidget
--- @field ConfigName string Configuration and Theme section name.
--- @field Instance table Loaded module instance.
--- @field Update (fun(instance: table, cr: cairo_t))|nil Cached update method.
--- @field Display (fun(instance: table, cr: cairo_t, y: number): number)|nil Cached display method.

--- Maps widget names to their module paths.
--- @type table<WidgetName, string|nil>
local widgetModules = {
    Clock = "widgets.clock",
    System = "widgets.system",
    CPU = "widgets.cpu",
    RAM = "widgets.ram",
    GPU = Config.GPU.Driver == "amd" and "widgets.gpu_amd" or Config.GPU.Driver == "nvidia" and "widgets.gpu_nvidia" or nil,
    Disk = "widgets.harddisk",
    Network = "widgets.network",
    Processes = "widgets.processes",
}

--- Maps service names to their module paths.
--- @type table<ServicesNames, string>
local serviceModules = {
    MouseManager = "services.mouse_manager",
    Storage = "services.storage",
    CPUStats = "services.cpu_stats",
}

local globalDependencies = {
    "helpers.functions",
    "helpers.bounding_box",
    "helpers.draw",
    "helpers.timer",
}

--- Loads enabled widgets and caches their available lifecycle methods.
--- @class WidgetLoader
--- @field Widgets ActiveWidget[] Active widgets in display order.
--- @field private _loadedServices LoadedServices Cached service instances by name.
--- @field private _loadedDependencies table<string, boolean> Loaded dependencies by module path.
local WidgetLoader = {}
WidgetLoader.__index = WidgetLoader

--- @type WidgetLoader|nil
local instance = nil

--- Initializes the widget loader and loads all enabled widgets.
--- @return WidgetLoader instance
function WidgetLoader:new()
    if not instance then
        instance = setmetatable({
            Widgets = {},
            _loadedServices = {},
            _loadedDependencies = {},
        }, self)

        for _, dependency in ipairs(globalDependencies) do
            local success, errorMessage = xpcall(WidgetLoader._loadDependency, debug.traceback, instance, dependency)

            if not success then
                print("Dependency '" .. dependency .. "' failed to load:\n" .. tostring(errorMessage))
            end
        end

        local widgetsOrder = Config.Widgets or { "Clock", "System", "CPU", "RAM", "GPU", "Disk", "Network", "Processes" }
        for _, name in ipairs(widgetsOrder) do
            local module = widgetModules[name]
            if not module then
                Log("No module available for widget '" .. (name or "<nil>") .. "'\n" .. VarDump(false, widgetsOrder))
                goto continue
            end

            local success, errorMessage = xpcall(WidgetLoader._loadWidget, debug.traceback, instance, module)

            if not success then
                Log("Widget '" .. module .. "' failed to load:\n" .. tostring(errorMessage))
            end

            ::continue::
        end
    end

    return instance
end

--- Updates services and widgets every tick.
--- @param cr cairo_t Cairo drawing context.
function WidgetLoader:Update(cr)
    for _, service in pairs(self._loadedServices) do
        if service.Update then
            service:Update()
        end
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
            y = (widget.Display(widget.Instance, cr, y) + (Theme.Padding or 0)) or y
        end
    end

    Popup:DrawAll(cr)
    Popup:UpdateAll()

    return y
end

--- Return s all loaded widgets.
--- @returns string[] ConfigName of all loaded widgets.
function WidgetLoader:AllWidgets()
    local returns = {}
    for _, widget in ipairs(self.Widgets) do
        returns[#returns+1] = widget.ConfigName
    end
    return returns
end

--- Loads and initializes an individual widget.
--- @private
--- @param module string Widget module path.
function WidgetLoader:_loadWidget(module)
    --- @type IWidget
    local widget = require(module)

    local errors = {}
    if type(widget) ~= "table" then
        errors[#errors+1] = "Not a valid Widget"
    end
    if not widget.new or not type(widget.new) == "function" then
        errors[#errors+1] = "Missing constructor"
    end
    if not widget.GetDefinition or not type(widget.GetDefinition) == "function" then
        errors[#errors+1] = "Missing function GetDefinition()"
    end
    if not widget.Display or not type(widget.Display) == "function" then
        errors[#errors+1] = "Missing function Display()"
    end

    if #errors > 0 then
        Log("Widget '" .. module .. "' failed to load:\n" .. table.concat(errors, ",\n") .. "\n\n" .. ClassDump(module, widget, false) .. "\n\n----------------------------")
        return
    end

    local definition = widget:GetDefinition()
    if Config[definition.ConfigName] and Config[definition.ConfigName].Enabled == false then
        return
    end

    for _, dependency in ipairs(definition.Dependencies or {}) do
        self:_loadDependency(dependency)
    end

    --- @type LoadedServices
    local services = {}

    for _, name in ipairs(definition.Services or {}) do
        local service = self:_loadService(name)
        if service then
            services[name] = service
        end
    end

    local instance = widget:new(services)
    if not instance then
        Log("Widget '" .. module .. "' failed to load: :new() did not return an instance!\n" .. ClassDump(module, widget, false))
        return
    else
        self.Widgets[#self.Widgets+1] = {
            ConfigName = definition.ConfigName,
            Instance = instance,
            Update = type(instance.Update) == "function" and instance.Update or nil,
            Display = type(instance.Display) == "function" and instance.Display or nil,
        }
    end
end

--- Loads and initializes a shared service.
--- @private
--- @param name ServicesNames Service name.
--- @return IService|nil service
function WidgetLoader:_loadService(name)
    if self._loadedServices[name] then
        return self._loadedServices[name]
    end

    local module = serviceModules[name]
    if not module then
        Log("Service '" .. name .. "' unknown!\n\n" .. VarDump(false, serviceModules) .. "\n\n----------------------------")
        return nil
    end
    local class = require(module)

    local errors = {}
    if type(class) ~= "table" then
        errors[#errors+1] = "Not a valid Service"
    end
    if not class.new or not type(class.new) == "function" then
        errors[#errors+1] = "Missing constructor"
    end

    if #errors > 0 then
        Log("Service '" .. module .. "' failed to load:\n" .. table.concat(errors, ",\n") .. "\n\n" .. ClassDump(module, class, false) .. "\n\n----------------------------")
        return nil
    end

    local service = class:new()

    if not service then
        Log("Service '" .. name .. "' failed to load: :new() did not return an instance!\n" .. ClassDump(module, class, false))
    else
        self._loadedServices[name] = service
        return service
    end
end

--- Loads a dependency unless it has already been loaded.
--- @private
--- @param module string Lua module name.
function WidgetLoader:_loadDependency(module)
    if self._loadedDependencies[module] then
        return
    end

    require(module)

    self._loadedDependencies[module] = true
end

return WidgetLoader
