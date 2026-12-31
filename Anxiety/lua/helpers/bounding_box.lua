--- @alias BoundingBoxCornerDefinition "top-left"|"top-right"|"bottom-left"|"bottom-right"

--- A bounding box with x and y coordinates and width and height.
--- @class BoundingBox
--- @field X number X coordinate of the top-left corner.
--- @field Y number Y coordinate of the top-left corner.
--- @field Width number Width of the bounding box.
--- @field Height number Height of the bounding box.
BoundingBox = {}
BoundingBox.__index = BoundingBox

function BoundingBox:new(x, y, width, height)
    return setmetatable({
        X = x,
        Y = y,
        Width = width,
        Height = height,
    }, self)
end

--- Creates an independent copy of a bounding box.
--- @param source? BoundingBox The bounding box to copy.
--- @return BoundingBox
function BoundingBox:Copy(source)
    source = source or self

    if not source:Valid(true) then
        return BoundingBox:Empty()
    end

    return BoundingBox:new(source.X, source.Y, source.Width, source.Height)
end

--- Creates a bounding box enclosing this and all supplied bounding boxes.
--- Invalid bounding boxes and nil values are ignored.
--- @param ... BoundingBox|nil The bounding boxes to merge with.
--- @return BoundingBox
function BoundingBox:Merge(...)
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge

    if self:Valid(false) then
        minX = self.X
        minY = self.Y
        maxX = self.X + self.Width
        maxY = self.Y + self.Height
    end

    for i = 1, select("#", ...) do
        local source = select(i, ...)

        if source and source:Valid(false) then
            minX = math.min(minX, source.X)
            minY = math.min(minY, source.Y)
            maxX = math.max(maxX, source.X + source.Width)
            maxY = math.max(maxY, source.Y + source.Height)
        end
    end

    if minX == math.huge then
        return BoundingBox:Empty()
    end

    return BoundingBox:new(minX, minY, maxX - minX, maxY - minY)
end

--- Checks if this bounding box intersects with another.
--- @param other BoundingBox|nil The other bounding box to check against.
--- @return boolean intersect true if the boxes intersect, false otherwise.
function BoundingBox:Intersect(other)
    if not other or not self:Valid(false) or not other:Valid(false) then
        return false
    end

    return self.X < other.X + other.Width and
        self.X + self.Width > other.X and
        self.Y < other.Y + other.Height and
        self.Y + self.Height > other.Y
end

--- Checks if the bounding box is valid.
--- @param print boolean|nil whether to log invalid boxes. Default is false.
--- @return boolean valid true if the box is valid, false otherwise.
function BoundingBox:Valid(print)
    if not self.X or not self.Y or not self.Width or not self.Height  -- values not set
        or self.Width < 0 or self.Height < 0  -- invalid size
    then
        if print then
            Log("BoundingBox is not valid, because it has invalid values:\n" .. ClassDump("helpers.bounding_box", self, false))
        end
        return false
    end

    if self.X + self.Width < 0 or self.Y + self.Height < 0  -- completely outside of the window (top or left)
        or self.X >= conky_window.width or self.Y >= conky_window.height  -- completely outside of the window (bottom or right)
    then
        if print then
            Log("BoundingBox is not valid, because it is completely outside of the window:\n" .. ClassDump("helpers.bounding_box", self, false))
        end
        return false
    end

    return true
end

--- Checks whether a temperature has no assigned value.
--- If no temperature is supplied, the current instance is checked.
--- @param bb? BoundingBox The temperature to check. Defaults to self.
--- @return boolean empty True if the temperature has no value, false otherwise.
function BoundingBox:IsEmpty(bb)
    bb = bb or self
    return not bb.Valid or not bb:Valid(false)
end

--- Check if a point is inside the bounding box.
--- @param x number x coordinate of the point
--- @param y number y coordinate of the point
--- @return boolean true if the point is inside the bounding box, false otherwise
function BoundingBox:ContainsPoint(x, y)
    if x >= self.X and x <= self.X + self.Width and y >= self.Y and y <= self.Y + self.Height then
        return true
    end
    return false
end

--- Returns a corner of the BoundingBox
--- @param corner BoundingBoxCornerDefinition The corner to get.
--- @return { X: number, Y: number } point x and y coordinates of the corner.
function BoundingBox:GetCornerCoordinates(corner)
    if corner == "top-left" then
        return { X = self.X, Y = self.Y }
    elseif corner == "top-right" then
        return { X = self.X + self.Width, Y = self.Y }
    elseif corner == "bottom-left" then
        return { X = self.X, Y = self:GetBottom() }
    else
        return { X = self.X + self.Width, Y = self:GetBottom() }
    end
end

--- draws a line around the bounding box
--- @param cr cairo_t The cairo context to draw on.
--- @param color string? The color to draw the line in. Defaults if "#FF0000"
function BoundingBox:Draw(cr, color)
    if not color then
        color = "#FF0000"
    end

    local r, g, b, a = SplitHexColor(color)
    if not r or not g or not b or not a then
        r, g, b, a = 1, 0, 0, 1
    end
    cairo_set_source_rgba(cr, r, g, b, a)
    cairo_set_line_width(cr, 2)
    cairo_rectangle(cr, self.X, self.Y, self.Width, self.Height)
    cairo_stroke(cr)
end

--- Returns a new empty BoundingBox with all values set to 0.
--- @param x number|nil The optional x coordinate of the top-left corner. Default is 0.
--- @param y number|nil The optional y coordinate of the top-left corner. Default is 0.
--- @return BoundingBox
function BoundingBox:Empty(x, y)
    return BoundingBox:new(x or 0, y or 0, 0, 0)
end

--- Returns the minimum top edge coordinate.
--- @param ... BoundingBox|nil
--- @return number y
function BoundingBox:GetTop(...)
    return self:_getExtreme(function(box)
        return box.Y
    end, math.min, ...)
end

--- Returns the maximum bottom edge coordinate.
--- @param ... BoundingBox|nil
--- @return number y
function BoundingBox:GetBottom(...)
    return self:_getExtreme(function(box)
        return box.Y + box.Height
    end, math.max, ...)
end

--- Returns the minimum left edge coordinate.
--- @param ... BoundingBox|nil
--- @return number x
function BoundingBox:GetLeft(...)
    return self:_getExtreme(function(box)
        return box.X
    end, math.min, ...)
end

--- Returns the maximum right edge coordinate.
--- @param ... BoundingBox|nil
--- @return number x
function BoundingBox:GetRight(...)
    return self:_getExtreme(function(box)
        return box.X + box.Width
    end, math.max, ...)
end

--- Returns the minimum edge coordinate.
--- @param getter fun(box: BoundingBox): number Function that extracts the coordinate to compare.
--- @param compare fun(a: number, b: number): number Comparison function, typically math.min or math.max.
--- @param ... BoundingBox|nil Optional bounding boxes to evaluate.
--- @return number coordinate The resulting extreme coordinate.
function BoundingBox:_getExtreme(getter, compare, ...)
    local result = nil

    for i = 1, select("#", ...) do
        local box = select(i, ...)

        if box and box:Valid(false) then
            local value = getter(box)

            if result == nil then
                result = value
            else
                result = compare(result, value)
            end
        end
    end

    return result or getter(self)
end
