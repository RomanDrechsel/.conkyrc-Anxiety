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
--- @return BoundingBox|nil
function BoundingBox:Copy(source)
    source = source or self
    if not source:Valid(true) then
        return nil
    end
    return BoundingBox:new(source.X, source.Y, source.Width, source.Height)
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

--- Returns the y coordinate of the bottom edge of the bounding box.
--- @return number y y coordinate of the bottom edge.
function BoundingBox:GetBottom()
    return self.Y + self.Height
end
