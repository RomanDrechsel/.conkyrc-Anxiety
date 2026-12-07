--- Renders a single value as a horizontal bar.
---@class BarGraph
---@field Config table Graph configuration.
---@field Height number Graph height in pixels.
BarGraph = {}
BarGraph.__index = BarGraph

--- Creates a bar graph with independent configuration.
---@param config table|nil Optional graph configuration.
---@param height number|nil Optional graph height in pixels.
---@return BarGraph instance
function BarGraph:new(config, height)
    local graph = setmetatable({}, self)
    graph:_setConfig(config or Config.BarGraph)
    graph.Height = height or graph.Config.DefaultHeight
    return graph
end

--- Copies the configuration for this graph.
---@private
---@param config table|nil Graph configuration to copy.
function BarGraph:_setConfig(config)
    self.Config = TableCopy(config or {})
end

--- Draws a filled bar for the supplied value.
---@param cr cairo_t Cairo drawing context.
---@param x number Horizontal coordinate in pixels.
---@param y number Vertical coordinate in pixels.
---@param data number|string|nil Measurement value.
---@return number|nil y
function BarGraph:Draw(cr, x, y, data)
    local graph = self.Config.Graph or {}
    local width = conky_window.width - x - Config.MarginX
    local height = GraphStyle.number(self.Height, 0)
    if width <= 0 or height == nil or height <= 0 then
        return
    end

    local scale = GraphStyle.number(graph.Scale, 100)
    if scale <= 0 then
        scale = 100
    end

    local fill = width * GraphStyle.clamp(GraphStyle.number(data, 0) / scale, 0, 1)
    cairo_save(cr)

    GraphStyle.frame(cr, x, y, width, height, self.Config)

    if fill > 0 and graph.Color then
        GraphStyle.rounded(cr, x, y, fill, height, GraphStyle.number(self.Config.Radius, 5))
        if graph.EndColor then
            GraphStyle.gradient(cr, x, y, x + fill, y, graph.Color, graph.EndColor)
        else
            Draw:Color(cr, graph.Color)
        end
        cairo_fill(cr)
    end

    if fill > 0 and graph.Dot and graph.Dot.Enabled then
        Draw:GraphDot(cr, x + fill, y + height / 2, height, graph.Color, graph.Dot)
    end

    GraphStyle.grid(cr, x, y, width, height, self.Config)
    cairo_restore(cr)
    cairo_save(cr); GraphStyle.border(cr, x, y, width, height, self.Config); cairo_restore(cr)

    return y + height
end
