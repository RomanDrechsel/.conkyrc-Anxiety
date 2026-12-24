--- Stores and renders scrolling histories for one or more data series.
--- @class LineGraph
--- @field Data table<string|number, number[]> Sample histories by series key.
--- @field Lines table<string|number, table|number> Per-series style overrides or numeric scales.
--- @field CompleteSeriesStyles boolean|nil Use per-series styles without inheriting optional visual fields.
--- @field Width number|nil Explicit graph width.
--- @field Height number|nil Explicit graph height.
--- @field Config table Independent graph settings copied from the theme.
LineGraph = { Data = {}, Lines = {}, Width = nil, Height = nil, Config = {} }
LineGraph.__index = LineGraph

--- Creates a history graph with independent configuration.
--- @param config table|nil Optional graph overrides.
--- @param width number|nil Graph width; nil uses available width.
--- @param height number|nil Graph height; nil uses the configured default.
--- @return LineGraph instance
function LineGraph:new(config, width, height)
    local o = setmetatable({
        Data = {},
        Lines = {},
        Width = width,
        Height = height,
        Config = TableMerge(Theme.LineGraph, config),
    }, self)

    return o
end

--- Appends samples to the history and renders all configured series.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param data number|string|table<string|number, number|string>|nil Single sample or named series samples.
--- @return number y
function LineGraph:Draw(cr, x, y, data)
    if data == nil and next(self.Data) == nil then
        return y
    end

    local width = GraphStyle.number(self.Width, conky_window.width - x - Theme.MarginX)
    if width < 0 then
        width = conky_window.width - x - Theme.MarginX
    end

    local height = GraphStyle.number(self.Height, 0)
    if height <= 0 then
        height = GraphStyle.number(self.Config.DefaultHeight, 100)
    end
    if width <= 0 or height <= 0 then
        return y
    end

    local count = math.max(2, math.min(120, math.floor(width), math.floor(GraphStyle.number(self.Config.HistoryCount, 10))))
    if data == nil then
        data = {}
    elseif type(data) ~= "table" then
        data = { line = data }
    end

    for key, _ in pairs(data) do
        self.Data[key] = self.Data[key] or {}
    end

    local keys = {}
    for key, history in pairs(self.Data) do
        history[#history+1] = GraphStyle.number(data[key], 0)
        while #history > count do table.remove(history, 1) end
        keys[#keys+1] = key
    end

    -- Sort series keys by their string representations for deterministic drawing order.
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    cairo_save(cr)

    GraphStyle.frame(cr, x, y, width, height, self.Config)
    GraphStyle.grid(cr, x, y, width, height, self.Config)

    local series = {}
    local baseGraph = self.Config.Graph or {}
    for _, key in ipairs(keys) do
        local history = self.Data[key]
        local line = self.Lines[key]

        -- Accept a numeric scale or a table of per-line overrides.
        if type(line) == "number" then
            line = { Scale = line }
        end

        local style = self.CompleteSeriesStyles and type(line) == "table" and line or TableMerge(baseGraph, line)

        -- Use the graph scale if the line scale is missing or invalid.
        local fallbackScale = GraphStyle.number(baseGraph.Scale, 100)
        if fallbackScale <= 0 or fallbackScale ~= fallbackScale or fallbackScale == math.huge then
            fallbackScale = 100
        end

        local scale = GraphStyle.number(style.Scale, fallbackScale)
        if scale <= 0 or scale ~= scale or scale == math.huge then
            scale = fallbackScale
        end
        local lw = Clamp(GraphStyle.number(style.LineWidth, 1), 0, math.min(width, height))
        local dot = (style.ShowLastPoint == true or (style.ShowLastPoint == nil and self.Config.ShowLastPoint == true)) and lw > 0
        local inset = math.min(math.min(width, height) / 2, math.max(lw / 2, dot and math.max(2, lw * 1.4) or 0))
        local left, right = x + inset, x + width - inset
        local top, bottom = y + inset, y + height - inset
        local step = (right - left) / (count - 1)
        local points = {}
        for i, value in ipairs(history) do
            points[i] = { right - (#history - i) * step, bottom - (bottom - top) * Clamp(value / scale, 0, 1) }
        end

        series[#series+1] = { points = points, style = style, lw = lw, dot = dot }
        if style.Background and #points > 1 then
            cairo_new_path(cr)
            cairo_move_to(cr, points[1][1], y + height)
            for _, p in ipairs(points) do
                cairo_line_to(cr, p[1], p[2])
            end
            cairo_line_to(cr, points[#points][1], y + height)
            cairo_close_path(cr)
            if self.Config.Gradient == true and style.Gradient ~= false then
                GraphStyle.gradient(cr, x, y, x, y + height, style.Background, nil, true)
            else
                Draw:Color(cr, style.Background)
            end
            cairo_fill(cr)
        end
    end

    -- Draw all strokes above all fills.
    for _, s in ipairs(series) do
        if s.style.LineColor and s.lw > 0 and #s.points > 0 then
            cairo_new_path(cr); cairo_move_to(cr, s.points[1][1], s.points[1][2])
            for i = 2, #s.points do
                cairo_line_to(cr, s.points[i][1], s.points[i][2])
            end
            Draw:Color(cr, s.style.LineColor)
            cairo_set_line_width(cr, s.lw)
            cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND)
            cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND)
            cairo_stroke(cr)
            if s.dot then
                local last = s.points[#s.points]
                cairo_new_path(cr); cairo_arc(cr, last[1], last[2], math.max(2, s.lw * 1.4), 0, 2 * math.pi); cairo_fill(cr)
            end
        end
    end
    cairo_restore(cr)
    cairo_save(cr); GraphStyle.border(cr, x, y, width, height, self.Config); cairo_restore(cr)
    return y + height
end
