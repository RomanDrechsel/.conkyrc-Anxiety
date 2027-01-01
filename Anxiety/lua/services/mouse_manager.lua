--- @alias MouseClickAction fun(event: ConkyMouseEvent): boolean

--- @class MouseArea
--- @field Uuid string
--- @field Box BoundingBox
--- @field OnClick MouseClickAction

--- @type table<"button_up", boolean>
local supportedEventTypes = {
    -- button_down = true,
    button_up = true,
    -- mouse_enter = true,
    -- mouse_leave = true,
}


--- @type table<"left"|"right"|"middle", boolean>
local supportedEventButtons = {
    left = true,
    right = true,
    middle = true,
}

--- Manages interactive areas and mouse events.
--- @class MouseManager : IService
--- @field private _clickAreas table<string, MouseArea> all registered click areas
MouseManager = {}
MouseManager.__index = MouseManager

--- @type MouseManager|nil
local instance = nil

--- Creates or returns the shared MouseManager instance (Singleton).
--- @return MouseManager
function MouseManager:new()
    if not instance then
        instance = setmetatable({
            _initialized = true,
            _clickAreas = {},
        }, MouseManager)
    end

    return instance
end

--- Processes an incoming mouse event.
--- Unsupported event types and mouse buttons are ignored.
--- @param event ConkyMouseEvent The mouse event to process.
--- @return boolean handled True if the event was consumed.
function MouseManager:Handle(event)
    if not supportedEventTypes[event.type] then
        return false
    end

    if not supportedEventButtons[event.button] then
        return false
    end

    local area = self:_getClickArea(event.x, event.y)
    if area and area.OnClick(event) then
        return true
    end

    return false
end

--- Registers a clickable area.
--- @param box BoundingBox click area
--- @param onClick MouseClickAction
--- @return string|nil uuid unique identifier for the registered area. Use this to remove the area later.
function MouseManager:Register(box, onClick)
    local newArea = self:_getValidArea(box, onClick)
    if not newArea then
        return nil
    end

    self._clickAreas[newArea.Uuid] = newArea
    return newArea.Uuid
end

--- Removes a clickable area.
--- @param uuid_or_x string|number The UUID or x coordinate of the area.
--- @param y? number The y coordinate, required when passing an x coordinate.
--- @return boolean removed Whether the area was successfully removed.
function MouseManager:Unregister(uuid_or_x, y)
    if type(uuid_or_x) == "number" then
        if type(y) ~= "number" then
            return false
        end

        local _, uuid = self:_getClickArea(uuid_or_x, y)
        if not uuid then
            return false
        end

        self._clickAreas[uuid] = nil
        return true
    end

    if self._clickAreas[uuid_or_x] == nil then
        return false
    end

    self._clickAreas[uuid_or_x] = nil
    return true
end

--- returns the first area that contains the given point.
--- @private
--- @param x number The x coordinate of the point to check.
--- @param y number The y coordinate of the point to check.
--- @return MouseArea|nil area
--- @return string|nil uuid
function MouseManager:_getClickArea(x, y)
    for uuid, area in pairs(self._clickAreas) do
        if area.Box:ContainsPoint(x, y) then
            return area, uuid
        end
    end

    return nil, nil
end

--- check if an area is valid.
--- @private
--- @param box BoundingBox The bounding box for the click area
--- @param onClick MouseClickAction The click handler for the area.
--- @return MouseArea|nil if the area is valid, false otherwise.
function MouseManager:_getValidArea(box, onClick)
    if not onClick then
        Log("Could not register click area because no click handler was provided.\n" .. VarDump(false, { Box = box, OnClick = onClick }))
    end
    local newArea = box:Copy()
    if not newArea then
        return nil
    end

    for _, area in ipairs(self._clickAreas) do
        if area.Box:Intersect(newArea) then
            Log("Could not register click area because it intersects with an existing area:\n" .. VarDump(false, newArea))
            return nil
        end
    end

    local handlerId;
    repeat
        handlerId = self:_generateUUID()
    until not self._clickAreas[handlerId]

    return { Uuid = handlerId, Box = newArea, OnClick = onClick }
end

--- Generates a random UUID v4.
--- @private
--- @return string
function MouseManager:_generateUUID()
    return (string.gsub("xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx", "[xy]", function(character)
        local value

        if character == "y" then
            value = math.random(8, 11)
        else
            value = math.random(0, 15)
        end

        return string.format("%x", value)
    end))
end

return MouseManager
