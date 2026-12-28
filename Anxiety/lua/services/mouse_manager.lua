--- @class MouseArea
--- @field X number
--- @field Y number
--- @field Width number
--- @field Height number
--- @field OnClick fun(event: ConkyMouseEvent)

--- Manages interactive areas and mouse events.
--- @class MouseManager
--- @field private _clickAreas MouseArea[]
MouseManager = {}
MouseManager.__index = MouseManager

function MouseManager:new()
    local mm = setmetatable({
        _clickAreas = {},
    }, MouseManager)
    return mm
end

--- Processes an incoming mouse event.
--- @param event table
--- @return boolean
function MouseManager:Handle(event)
    if event.type ~= "button_down" or event.button ~= "left" then
        return false
    end

    local area = self:_getClickArea(event.x, event.y)
    if area then
        area.OnClick(event)
        return true
    end

    return false
end

--- Registers a clickable area.
--- @param x number
--- @param y number
--- @param width number
--- @param height number
--- @param onClick fun(event: table)
--- @return boolean Whether the registration was successful.
function MouseManager:Register(x, y, width, height, onClick)
    local newArea = self:_getValidArea(x, y, width, height, onClick)
    if not newArea then
        return false
    end

    self._clickAreas[#self._clickAreas+1] = newArea

    return true
end

--- returns the first area that contains the given point.
--- @private
--- @param x number The x coordinate of the point to check.
--- @param y number The y coordinate of the point to check.
--- @return MouseArea|nil The click area that contains the point, or nil if no such area exists.
function MouseManager:_getClickArea(x, y)
    for i = #self._clickAreas, 1, -1 do
        local area = self._clickAreas[i]

        if x >= area.X and x <= area.X + area.Width and y >= area.Y and y <= area.Y + area.Height then
            return area
        end
    end
    return nil
end

--- check if two areas intersect.
--- @private
--- @param area1 MouseArea The first area to check.
--- @param area2 MouseArea The second area to check.
--- @return boolean True if the areas intersect, false otherwise.
function MouseManager:_areaIntersects(area1, area2)
    return area1.X < area2.X + area2.Width and
        area1.X + area1.Width > area2.X and
        area1.Y < area2.Y + area2.Height and
        area1.Y + area1.Height > area2.Y
end

--- check if an area is valid.
--- @private
--- @param x number The x position of the area.
--- @param y number The y position of the area.
--- @param width number The width of the area.
--- @param height number The height of the area.
--- @param onClick function The click handler for the area.
--- @return MouseArea|false if the area is valid, false otherwise.
function MouseManager:_getValidArea(x, y, width, height, onClick)
    local newArea = {
        X = x,
        Y = y,
        Width = width,
        Height = height,
        OnClick = onClick,
    }

    if not newArea.X or not newArea.Y or not newArea.Width or not newArea.Height or not newArea.onClick  -- values not set
        or newArea.Width <= 0 or newArea.Height <= 0  -- invalid size
    then
        Log("Could not register click area because it has invalid values:\n" .. VarDump(false, newArea))
        return false
    end

    if newArea.X + newArea.Width < 0 or newArea.Y + newArea.Height < 0  -- completely outside of screen
        or newArea.X >= conky_window.width or newArea.Y >= conky_window.height  -- completely outside of screen
    then
        Log("Could not register click area because it is completely outside of the window:\n" .. VarDump(false, newArea))
        return false
    end

    for i = #self._clickAreas, 1, -1 do
        local area = self._clickAreas[i]
        if self:_areaIntersects(newArea, area) then
            Log("Could not register click area because it intersects with an existing area:\n" .. VarDump(false, newArea))
            return false
        end
    end

    return newArea
end

return MouseManager
