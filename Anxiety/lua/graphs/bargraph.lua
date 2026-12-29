--- Renders a single value as a horizontal bar.
--- @class BarGraph
--- @field Theme BarGraphTheme Independent graph settings copied from the theme.
--- @field Height number Graph height in pixels.
BarGraph = {}
BarGraph.__index = BarGraph

--- Creates a bar graph with independent configuration.
--- @param theme table|nil Optional graph configuration.
--- @param height number|nil Optional graph height in pixels.
--- @return BarGraph instance
function BarGraph:new(theme, height)
    local graph = setmetatable({}, self)
    graph.Theme = TableMerge(Theme.BarGraph, theme)
    graph.Height = height or graph.Theme.DefaultHeight or 15
    return graph
end

--- Draws a filled bar for the supplied value.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param data number|string|nil Measurement value.
--- @return BoundingBox|nil bb
function BarGraph:Draw(cr, x, y, data)
    local graph = self.Theme.Graph or {}
    local width = conky_window.width - x - Theme.MarginX
    local height = GraphStyle.number(self.Height, 0)
    if width <= 0 or height == nil or height <= 0 then
        return
    end

    local scale = GraphStyle.number(graph.Scale, 100)
    if scale <= 0 then
        scale = 100
    end

    local fill = width * Clamp(GraphStyle.number(data, 0) / scale, 0, 1)
    cairo_save(cr)

    GraphStyle.frame(cr, x, y, width, height, self.Theme)

    if fill > 0 and graph.StartColor then
        GraphStyle.rounded(cr, x, y, fill, height, GraphStyle.number(self.Theme.Radius, 5))
        if graph.EndColor then
            GraphStyle.gradient(cr, x, y, x + fill, y, graph.StartColor, graph.EndColor)
        else
            Draw:Color(cr, graph.StartColor)
        end
        cairo_fill(cr)
    end

    GraphStyle.grid(cr, x, y, width, height, self.Theme)
    cairo_restore(cr)
    cairo_save(cr)
    GraphStyle.border(cr, x, y, width, height, self.Theme)
    cairo_restore(cr)

    if graph.Dot and graph.Dot.Enabled ~= false then
        GraphStyle.dot(cr, x + fill, y + height / 2, height, graph.EndColor or graph.StartColor, graph.Dot)
    end

    BoundingBox:new(x, y, width, height):Draw(cr)
    return BoundingBox:new(x, y, width, height)
end
