--- Provides shared Cairo graph styling utilities.
--- @class GraphStyle
GraphStyle = {}

--- Converts a finite numeric value or returns the supplied fallback.
--- @param value number|string|nil Value to convert.
--- @param fallback number Fallback for an invalid numeric value.
--- @return number result
function GraphStyle.number(value, fallback)
    if type(value) ~= "number" and type(value) ~= "string" then
        return fallback
    end

    local n = tonumber(value)
    if not n or n ~= n or math.abs(n) == math.huge then
        return fallback
    end

    return n
end

--- Creates a rounded rectangle path in the Cairo context.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Dimension in pixels.
--- @param height number Dimension in pixels.
--- @param radius number|nil Radius in pixels; nil uses square corners.
function GraphStyle.rounded(cr, x, y, width, height, radius)
    local r = Clamp(radius or 0, 0, math.min(width, height) / 2)
    cairo_new_path(cr)

    if r == 0 then
        cairo_rectangle(cr, x, y, width, height)
        return
    end

    cairo_arc(cr, x + width - r, y + r, r, -math.pi / 2, 0)
    cairo_arc(cr, x + width - r, y + height - r, r, 0, math.pi / 2)
    cairo_arc(cr, x + r, y + height - r, r, math.pi / 2, math.pi)
    cairo_arc(cr, x + r, y + r, r, math.pi, math.pi * 1.5)
    cairo_close_path(cr)
end

--- Sets a linear color gradient or a fade to transparency.
--- @param cr cairo_t Cairo drawing context.
--- @param x1 number Horizontal coordinate in pixels.
--- @param y1 number Vertical coordinate in pixels.
--- @param x2 number Horizontal coordinate in pixels.
--- @param y2 number Vertical coordinate in pixels.
--- @param color1 string|nil Hexadecimal color.
--- @param color2 string|nil Hexadecimal color.
--- @param fade boolean|nil Whether the gradient fades to transparency.
function GraphStyle.gradient(cr, x1, y1, x2, y2, color1, color2, fade)
    local r, g, b, a = SplitHexColor(color1)
    if not r or not g or not b or not a then
        return
    end

    local p = cairo_pattern_create_linear(x1, y1, x2, y2)
    cairo_pattern_add_color_stop_rgba(p, 0, r, g, b, a)

    if fade then
        cairo_pattern_add_color_stop_rgba(p, 1, r, g, b, 0)
    else
        r, g, b, a = SplitHexColor(color2 or color1)
        if not r or not g or not b or not a then
            cairo_pattern_destroy(p)
            return
        end
        cairo_pattern_add_color_stop_rgba(p, 1, r, g, b, a)
    end

    cairo_set_source(cr, p)
    cairo_pattern_destroy(p)
end

--- Draws the graph background and clips to the graph outline.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Dimension in pixels.
--- @param height number Dimension in pixels.
--- @param graph_config table Configuration table.
function GraphStyle.frame(cr, x, y, width, height, graph_config)
    GraphStyle.rounded(cr, x, y, width, height, GraphStyle.number(graph_config.Radius, 5))
    if graph_config.Background then
        Draw:Color(cr, graph_config.Background)
        cairo_fill_preserve(cr)
    end
    cairo_clip(cr)
end

--- Draws the configured graph border inside its bounds.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Dimension in pixels.
--- @param height number Dimension in pixels.
--- @param graph_config table Configuration table.
function GraphStyle.border(cr, x, y, width, height, graph_config)
    local border = graph_config.Border or {}
    local lw = Clamp(GraphStyle.number(border.LineWidth, 0), 0, math.min(width, height))
    if lw <= 0 or not border.Color then
        return
    end
    GraphStyle.rounded(cr, x + lw / 2, y + lw / 2, width - lw, height - lw, math.max(0, GraphStyle.number(graph_config.Radius, 5) - lw / 2))
    Draw:Color(cr, border.Color); cairo_set_line_width(cr, lw)
    cairo_stroke(cr)
end

--- Draws the configured horizontal and vertical grid lines.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Dimension in pixels.
--- @param height number Dimension in pixels.
--- @param graph_config table Configuration table.
function GraphStyle.grid(cr, x, y, width, height, graph_config)
    local g = graph_config.Grid or {}
    local lw = GraphStyle.number(g.LineWidth, 0)
    if lw <= 0 or not g.Color then return end
    local nx = Clamp(math.floor(GraphStyle.number(g.PartsX, 0)), 0, 120)
    local ny = Clamp(math.floor(GraphStyle.number(g.PartsY, 0)), 0, 120)
    cairo_new_path(cr)
    for i = 1, nx - 1 do
        local p = x + width * i / nx; cairo_move_to(cr, p, y); cairo_line_to(cr, p, y + height)
    end
    for i = 1, ny - 1 do
        local p = y + height * i / ny; cairo_move_to(cr, x, p); cairo_line_to(cr, x + width, p)
    end
    Draw:Color(cr, g.Color); cairo_set_line_width(cr, lw); cairo_stroke(cr)
end

--- Draws a dot at the end of a graph line
--- @param cr cairo_t Cairo drawing context.
--- @param x number X coordinate.
--- @param y number Y coordinate.
--- @param line_thickness number Thickness of the graph line
--- @param line_color string|nil Hexadecimal color of the graph line
--- @param config table|nil Configuration of the dot
function GraphStyle.dot(cr, x, y, line_thickness, line_color, config)
    if not config or not config.Enabled then
        return
    end

    local radius = tonumber(config.RadiusFactor) or line_thickness * 0.4
    if radius <= 0 then
        return
    end
    radius = radius * line_thickness

    cairo_save(cr)
    cairo_new_path(cr)

    Draw:Color(cr, config.Color or line_color)
    cairo_arc(cr, x, y, radius, 0, math.pi * 2)
    cairo_fill(cr)

    cairo_restore(cr)
end
