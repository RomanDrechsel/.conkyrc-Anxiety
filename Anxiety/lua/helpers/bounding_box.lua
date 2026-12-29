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

--- Returns the y coordinate of the top edge of the bounding box.
--- @return number y y coordinate of the top edge.
function BoundingBox:GetTop()
    return self.Y;
end

--- Returns the y coordinate of the bottom edge of the bounding box.
--- @return number y y coordinate of the bottom edge.
function BoundingBox:GetBottom()
    return self.Y + self.Height
end

--- Returns the x coordinate of the left edge of the bounding box.
--- @return number x x coordinate of the left edge.
function BoundingBox:GetLeft()
    return self.X;
end

--- Returns the x coordinate of the right edge of the bounding box.
--- @return number x x coordinate of the right edge.
function BoundingBox:GetRight()
    return self.X + self.Width
end

--- Creates an empty bounding box.
--- @return BoundingBox
function BoundingBox:Empty()
    return BoundingBox:new(0, 0, 0, 0)
end
