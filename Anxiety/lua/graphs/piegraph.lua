--- Renders a value as a circular utilization ring.
--- @class PieGraph
--- @field Config table Graph configuration.
--- @field Data table Instance data table.
--- @field Width number Graph width.
--- @field Height number Graph height.
--- @field Radius number|nil Calculated outer radius.
--- @field BarWidth number|nil Calculated ring thickness.
PieGraph = { Width = 100, Height = 100 }
PieGraph.__index = PieGraph

--- Creates a ring graph with independent configuration.
--- @param config table|nil Optional graph configuration.
--- @param width number|nil Optional graph width in pixels.
--- @param height number|nil Optional graph height in pixels.
--- @return PieGraph instance
function PieGraph:new(config, width, height)
    local o = setmetatable({ Data = {} }, self)
    o:_setConfig(config or Config.PieGraph)
    o.Width = width or o.Config.DefaultSize or o.Width
    o.Height = height or o.Height
    return o
end

--- Copies the configuration for this graph.
--- @private
--- @param config table|nil Graph configuration to copy.
function PieGraph:_setConfig(config)
    self.Config = TableCopy(config or Config.PieGraph or {})
    self.Config.Graph = self.Config.Graph or {}
end

--- Draws a ring graph with optional value and labels.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param data number|string|nil Measurement value.
--- @param label GraphLabel|GraphLabels|nil Optional label or list of labels below the ring.
--- @return number|nil y
function PieGraph:Draw(cr, x, y, data, label)
    local graph = self.Config.Graph or {}
    local width, height = GraphStyle.number(self.Width, 0), GraphStyle.number(self.Height, 0)

    if not width or width <= 0 or not height or height <= 0 or not graph.StartColor then
        return
    end

    local size = math.min(width, height) * (1 - Clamp(GraphStyle.number(self.Config.PaddingPercent, 5), 0, 95) / 100)
    local radius = size / 2
    local thickness = radius * Clamp(GraphStyle.number(graph.BarWidthPercent, 22), 1, 100) / 100
    local r = radius - thickness / 2
    self.Radius, self.BarWidth = radius, thickness
    local cx, cy = x + width / 2, y + height / 2
    local scale = GraphStyle.number(graph.Scale, 100)

    if scale <= 0 then
        scale = 100
    end

    local value = GraphStyle.number(data, 0) + 50  -- TODO: remove "+50"
    local fraction = Clamp(value / scale, 0, 1)
    local start = math.rad(GraphStyle.number(graph.StartAngle, -90) or -90)
    cairo_save(cr)
    cairo_set_line_width(cr, thickness)
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND)

    -- draw background
    if graph.EmptyColor then
        cairo_new_path(cr)
        cairo_arc(cr, cx, cy, r, 0, 2 * math.pi)
        Draw:Color(cr, graph.EmptyColor)
        cairo_stroke(cr)
    end

    -- draw foreground
    if fraction > 0 then
        cairo_new_path(cr)
        cairo_arc(cr, cx, cy, r, start, start + 2 * math.pi * fraction)
        if graph.EndColor then
            GraphStyle.gradient(cr, cx - radius, cy - radius, cx + radius, cy + radius, graph.StartColor, graph.EndColor)
        else
            Draw:Color(cr, graph.StartColor)
        end
        cairo_stroke(cr)
    end

    -- draw bar border
    local border = self.Config.Border or {}
    local borderWidth = Clamp(GraphStyle.number(border.LineWidth, 0), 0, thickness)
    if borderWidth > 0 and border.Color then
        Draw:Color(cr, border.Color)
        cairo_set_line_width(cr, borderWidth)
        cairo_new_path(cr)
        cairo_arc(cr, cx, cy, radius - borderWidth / 2, 0, 2 * math.pi)
        cairo_stroke(cr)
        if radius - thickness > borderWidth / 2 then
            cairo_new_path(cr)
            cairo_arc(cr, cx, cy, radius - thickness + borderWidth / 2, 0, 2 * math.pi)
            cairo_stroke(cr)
        end
    end

    -- draw dot at the end
    if graph.Dot and graph.Dot.Enabled ~= false then
        local endAngle = start + 2 * math.pi * fraction
        local dotX = cx + r * math.cos(endAngle)
        local dotY = cy + r * math.sin(endAngle)
        GraphStyle.dot(cr, dotX, dotY, thickness, graph.EndColor or graph.StartColor, graph.Dot)
    end

    if graph.ShowValue and (graph.ValueFont or graph.Label) then
        Draw:Font(cr, graph.ValueFont or graph.Label)
        local text = string.format("%.0f%%", fraction * 100)
        local ext = cairo_text_extents_t:create()
        cairo_text_extents(cr, text, ext)
        cairo_new_path(cr); cairo_move_to(cr, cx - ext.width / 2 - ext.x_bearing, cy - ext.height / 2 - ext.y_bearing); cairo_show_text(cr, text); cairo_new_path(cr)
    end

    if label ~= nil and graph.Label then
        if label == nil then
            label = {}
        elseif type(label) ~= "table" or getmetatable(label) == Temperature then
            label = { label }  --[[@as GraphLabels]]
        end

        local fontHeight = GetFontHeight(cr)

        for i, line in ipairs(label) do
            local textY = cy + radius * 1.4 + fontHeight * (i - 1)

            if type(line) == "table" and getmetatable(line) == Temperature then
                line:Draw(cr, cx, textY)
            else
                --- @cast line -Temperature
                Draw:Font(cr, graph.Label)
                Draw:PointText(cr, line, cx, textY)
            end
        end
    end

    cairo_restore(cr)
    return y + height
end
