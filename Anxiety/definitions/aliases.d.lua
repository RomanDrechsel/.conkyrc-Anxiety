--- @meta

--- Represents a label used by PieGraph component.
--- @alias GraphLabel string|number|Temperature

--- Represents a list of graph labels.
--- @alias GraphLabels GraphLabel[]

--- Supported temperature units
--- @alias SupportedTemperatureUnit "C"|"F"|"K"

--- State of a temperature value
--- @alias TemperatureState "nil"|"normal"|"warning"|"high"|"critical"|"invalid"

--- Represents an object that can draw itself.
--- @class Drawable
--- @field LeftDraw fun(self: Drawable, cr: cairo_t, y: number): BoundingBox
--- @field CenterDraw fun(self: Drawable, cr: cairo_t, y: number, offset_x: number|nil): BoundingBox
--- @field RightDraw fun(self: Drawable, cr: cairo_t, y: number, right_x: number|nil): BoundingBox
--- @field PointDraw fun(self: Drawable, cr: cairo_t, cx: number, cy: number): BoundingBox
--- @field Draw fun(self: Drawable, cr: cairo_t, x: number, y: number): BoundingBox

--- represents a gradient color
--- @alias GradientColor {color: string, offsetStart: number|nil, offsetEnd: number|nil}

--- Explicitly removes an inherited optional configuration or theme field.
--- Available only in customization file environments.
--- @type table
UNSET = {}
