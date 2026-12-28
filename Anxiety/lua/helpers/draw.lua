-- https://www.cairographics.org/manual/
-- https://github.com/lutherush/conky/blob/master/conky/pie-ring-text/text.lua

--- Provides shared Cairo drawing and text layout operations.
--- @class Draw
--- @field _backgroundImage cairo_surface_t|nil Cached PNG surface.
--- @field _currentFont FontStyle|nil Cached font name.
Draw = {}
Draw.__index = Draw

--- @type Draw|nil
local instance = nil

--- Creates or returns the shared Draw instance (Singleton).
--- @return Draw
function Draw:new()
    if not instance then
        instance = setmetatable({
            _backgroundImage = nil,
            _currentFont = nil,
        }, Draw)
    end

    return instance
end

--- Draws the configured window image or background color.
--- @param cr cairo_t Cairo drawing context.
--- @param conky_window table Conky window geometry and drawing information.
function Draw:WindowBackground(cr, conky_window)
    if not cr or not conky_window or (not Theme.WindowBackgroundImage and not Theme.WindowBackgroundColor) then
        return
    end

    if Theme.WindowBackgroundImage and not self._backgroundImage then
        self._backgroundImage = cairo_image_surface_create_from_png(Theme.WindowBackgroundImage)
    end

    cairo_save(cr)
    cairo_set_operator(cr, CAIRO_OPERATOR_SOURCE)

    if self._backgroundImage then
        local width = cairo_image_surface_get_width(self._backgroundImage)
        local height = cairo_image_surface_get_height(self._backgroundImage)

        if width > 0 and height > 0 then
            cairo_scale(cr, conky_window.width / width, conky_window.height / height)
            cairo_set_source_surface(cr, self._backgroundImage, 0, 0)
            cairo_paint(cr)
        end
    elseif Theme.WindowBackgroundColor then
        self:FillRect(cr, 0, 0, conky_window.width, conky_window.height, Theme.WindowBackgroundColor)
    end

    cairo_restore(cr)
end

--- Draws the enabled edges of the window border.
--- @param cr cairo_t Cairo drawing context.
--- @param conky_window table Conky window geometry and drawing information.
function Draw:WindowBorder(cr, conky_window)
    if not cr or not conky_window or not Theme.WindowBorder then
        return
    end

    --- Checks whether a configured border edge has a positive width and valid color.
    --- @param edge string Window border edge name.
    --- @return boolean valid
    local function isValidBorder(edge)
        if (Theme.WindowBorder and Theme.WindowBorder[edge]) then
            local border = Theme.WindowBorder[edge]
            return type(border) == "table" and type(border.Width) == "number" and border.Width > 0 and IsHexColor(border.Color)
        else
            return false
        end
    end

    for _, edge in ipairs({ "Top", "Right", "Bottom", "Left" }) do
        if isValidBorder(edge) then
            local border = Theme.WindowBorder[edge]
            local x, y, w, h = -1, -1, -1, -1
            if edge == "Top" then
                x = 0
                y = 0
                w = conky_window.width
                h = border.Width
            elseif edge == "Right" then
                x = conky_window.width - border.Width
                y = 0
                w = border.Width
                h = conky_window.height
            elseif edge == "Bottom" then
                x = 0
                y = conky_window.height - border.Width
                w = conky_window.width
                h = border.Width
            elseif edge == "Left" then
                x = 0
                y = 0
                w = border.Width
                h = conky_window.height
            end
            if w > 0 and h > 0 then
                self:FillRect(cr, x, y, w, h, border.Color)
            end
        end
    end
end

--- Draws text at the supplied position and advances the coordinates.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|number|nil Text or value converted to text.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:Text(cr, text, x, y)
    text = tostring(text or "")

    local yStart = y

    y = y + GetFontHeight(cr)

    if text == "" then
        return BoundingBox:new(x, y, 0, 0)
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)

    cairo_save(cr)
    cairo_move_to(cr, x, y)
    cairo_show_text(cr, text)
    cairo_restore(cr)
    return BoundingBox:new(x, yStart, extents.width, extents.height)
end

--- Draws text at the configured left margin.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|number|Drawable|nil Text or value converted to text.
--- @param y number Vertical coordinate in pixels.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:LeftText(cr, text, y)
    if type(text) == "table" and type(text.LeftDraw) == "function" then
        return text:LeftDraw(cr, y)
    end

    text = tostring(text or "")
    if text == "" then
        return BoundingBox:new(Theme.MarginX, y, 0, GetFontHeight(cr))
    end

    return self:Text(cr, text, Theme.MarginX, y)
end

--- Centers text horizontally with an optional offset.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|number|Drawable|nil Text to display.
--- @param y number Vertical coordinate in pixels.
--- @param offset_x number|nil Optional horizontal positioning coordinate in pixels.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:CenterText(cr, text, y, offset_x)
    if type(text) == "table" and type(text.CenterDraw) == "function" then
        return text:CenterDraw(cr, y, offset_x)
    end

    if not offset_x then
        offset_x = 0
    end
    text = tostring(text or "")

    if text == "" then
        return BoundingBox:new((conky_window.width / 2) + offset_x, y, 0, GetFontHeight(cr))
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)
    local x = (conky_window.width / 2) - (extents.width / 2) + offset_x
    return self:Text(cr, text, x, y)
end

--- Aligns text to the given right edge or window margin.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|number|Drawable|nil Text to display.
--- @param y number Vertical coordinate in pixels.
--- @param right_x number|nil Optional horizontal positioning coordinate in pixels.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:RightText(cr, text, y, right_x)
    if type(text) == "table" and type(text.RightDraw) == "function" then
        return text:RightDraw(cr, y, right_x)
    end

    if not right_x then
        right_x = conky_window.width - Theme.MarginX
    end

    text = tostring(text or "")
    if text == "" then
        return BoundingBox:new(right_x, y, 0, GetFontHeight(cr))
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)

    local x = right_x - extents.width
    return self:Text(cr, text, x, y)
end

--- Centers text around a given point.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|number Text or value converted to text.
--- @param cx number Horizontal coordinate in pixels.
--- @param cy number Vertical coordinate in pixels.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:PointText(cr, text, cx, cy)
    if type(text) == "table" and type(text.PointDraw) == "function" then
        return text:PointDraw(cr, cx, cy)
    end

    local fontHeight = GetFontHeight(cr)
    text = tostring(text or "")
    if text == "" then
        return BoundingBox:new(cx, cy - fontHeight, 0, fontHeight)
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)
    local x = cx - extents.width / 2
    local y = cy - fontHeight / 2
    return self:Text(cr, text, x, y)
end

--- Draws rotated text using either bounding box edges or center coordinates.
--- @param cr cairo_t Cairo drawing context.
--- @param text string Text to draw.
--- @param x number|nil Left edge of the rotated bounding box.
--- @param y number|nil Top edge of the rotated bounding box.
--- @param angle number Rotation angle in degrees.
--- @param cx? number Horizontal center if x is nil.
--- @param cy? number Vertical center if y is nil.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:RotateText(cr, text, x, y, angle, cx, cy)
    text = tostring(text or "")

    if text == "" then
        local fontHeight = GetFontHeight(cr)
        return BoundingBox:new(x or cx or 0, (y or cy or 0) - (fontHeight / 2), 0, fontHeight)
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)

    angle = math.rad(angle)

    -- Calculate the rotated bounding box.
    local cos = math.abs(math.cos(angle))
    local sin = math.abs(math.sin(angle))

    local width = extents.width * cos + extents.height * sin
    local height = extents.width * sin + extents.height * cos

    -- Resolve the horizontal rotation center.
    if x ~= nil then
        cx = x + width / 2
    else
        cx = cx or 0
    end

    -- Resolve the vertical rotation center.
    if y ~= nil then
        cy = y + height / 2
    else
        cy = cy or 0
    end

    cairo_save(cr)
    cairo_translate(cr, cx, cy)
    cairo_rotate(cr, angle)

    cairo_move_to(cr, -extents.x_bearing - extents.width / 2, -extents.y_bearing - extents.height / 2)
    cairo_show_text(cr, text)

    cairo_restore(cr)

    return BoundingBox:new(cx + width / 2, cy + height / 2, width, height)
end

--- Draws up to three aligned text columns and returns the next row position.
--- @param cr cairo_t Cairo drawing context.
--- @param y number Vertical coordinate in pixels.
--- @param text_left string|nil Text to display.
--- @param font_left FontStyle|nil Font style; nil leaves the current font unchanged.
--- @param text_center string|nil Text to display.
--- @param font_center FontStyle|nil Font style; nil leaves the current font unchanged.
--- @param text_right string|nil Text to display.
--- @param font_right FontStyle|nil Font style; nil leaves the current font unchanged.
--- @return BoundingBox box Bounding box of the drawn text.
function Draw:Row(cr, y, text_left, font_left, text_center, font_center, text_right, font_right)
    local yStart = y

    local bbLeft = nil
    local bbCenter = nil
    local bbRight = nil

    if text_left then
        if font_left then
            self:Font(cr, font_left)
        end
        bbLeft = self:LeftText(cr, text_left, y)
    end

    if text_center then
        if font_center then
            self:Font(cr, font_center)
        end
        bbCenter = self:CenterText(cr, text_center, y, -30)
    end

    if text_right then
        if font_right then
            self:Font(cr, font_right)
        end
        bbRight = self:RightText(cr, text_right, y)
    end

    local width = (bbRight and bbRight.Y + bbRight.Width) - (bbLeft and bbLeft.X or Theme.MarginX)
    local height = math.max((bbLeft and bbLeft.Height or yStart), (bbCenter and bbCenter.Height or yStart), (bbRight and bbRight.Height or yStart))
    return BoundingBox:new(bbLeft and bbLeft.X or Theme.MarginX, yStart, width, height)
end

--- Applies the configured Cairo font family, size, weight and color.
--- @param cr cairo_t Cairo drawing context.
--- @param font FontStyle|nil Font style; nil leaves the current font unchanged.
--- @return FontStyle|nil previous previous loaded font
function Draw:Font(cr, font)
    local previous = self._currentFont
    if font then
        self._currentFont = font

        if font.FontFamily then
            local weight = CAIRO_FONT_WEIGHT_NORMAL
            if font.Bold then
                weight = CAIRO_FONT_WEIGHT_BOLD
            end
            cairo_select_font_face(cr, font.FontFamily, CAIRO_FONT_SLANT_NORMAL, weight)
        end
        if font.FontSize then
            cairo_set_font_size(cr, font.FontSize)
        end

        self:Color(cr, font.FontColor)
    end

    return previous
end

--- @param cr cairo_t Cairo drawing context.
--- @param font FontStyle|nil
--- @return boolean
function Draw:IsMonospaceFont(cr, font)
    local prev_font = nil
    if not font then
        font = self._currentFont
    else
        prev_font = self:Font(cr, font)
    end

    local extents = cairo_text_extents_t:create()
    local characters = { "i", "W", "M", "0", "1", ".", " " }

    cairo_text_extents(cr, characters[1], extents)

    local width = extents.x_advance

    for i = 2, #characters do
        cairo_text_extents(cr, characters[i], extents)

        if math.abs(extents.x_advance - width) > 0.000001 then
            if prev_font then
                self:Font(cr, prev_font)
            end
            return false
        end
    end

    if prev_font then
        self:Font(cr, prev_font)
    end

    return width > 0
end

--- Applies a valid hexadecimal color to the Cairo source.
--- @param cr cairo_t Cairo drawing context.
--- @param color string|nil Hexadecimal color.
function Draw:Color(cr, color)
    if IsHexColor(color) then
        local r, g, b, a = SplitHexColor(color)
        if r and g and b and a then
            cairo_set_source_rgba(cr, r, g, b, a)
        end
    end
end

--- applies a font as invalid font
--- @param cr cairo_t Cairo drawing context.
--- @param basefont FontStyle|nil Base FontStyle object. Values can be overwritten by the following parameters. Default is self._currentFont or Theme.Text.Info
--- @param bold boolean|nil Whether to use bold font weight, default is true
--- @param color string|nil Color of the font. Default is Theme.Colors.Invalid
--- @param sizeFactor number|nil Factor to multiply the font size by. Default is 1.2
--- @return FontStyle|nil prev_font previous loaded font style.
function Draw:InvalidFont(cr, basefont, bold, color, sizeFactor)
    basefont = basefont or self._currentFont or Theme.Text.Info
    local font = {
        FontFamily = basefont.FontFamily,
        FontSize = basefont.FontSize * (sizeFactor or 1.2),
        FontColor = color or Theme.Colors.Invalid,
        Bold = bold or true,
    }

    return self:Font(cr, font)
end

--- Draws a section title with decorative accent and gradient.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|nil Text to display.
--- @param y number Vertical coordinate in pixels.
--- @return number y
function Draw:Header(cr, text, y)
    if not Theme.Header or not Theme.Header.Text then return y end
    y = y + 3 * Theme.Padding
    local left = Theme.MarginX
    local right = conky_window.width - Theme.MarginX
    cairo_save(cr)

    self:Font(cr, Theme.Header.Text)
    local line = Theme.Header.Line
    local showLine = line and line.Color and line.Width and line.Width > 0
    local x, bottom = self:Text(cr, tostring(text or ""), left + (showLine and 9 or 0), y)
    if showLine then
        self:Color(cr, line.Color)
        cairo_new_path(cr)
        cairo_rectangle(cr, left, bottom - 10, 3, 10)
        cairo_fill(cr)
        if x + 9 < right then
            local p = cairo_pattern_create_linear(x + 9, 0, right, 0)
            local r, g, b, a = SplitHexColor(line.Color)
            if r and g and b and a then
                cairo_pattern_add_color_stop_rgba(p, 0, r, g, b, a * 0.65)
                cairo_pattern_add_color_stop_rgba(p, 1, r, g, b, a * 0.06)
                cairo_set_source(cr, p)
                cairo_pattern_destroy(p)
                cairo_new_path(cr)
                cairo_rectangle(cr, x + 9, bottom - line.Width, right - x - 9, line.Width)
                cairo_fill(cr)
            end
        end
    end
    cairo_restore(cr)
    return bottom + Theme.Padding
end

--- Draws a line between two points using the configured stroke.
--- @param cr cairo_t Cairo drawing context.
--- @param x1 number Horizontal coordinate in pixels.
--- @param y1 number Vertical coordinate in pixels.
--- @param x2 number Horizontal coordinate in pixels.
--- @param y2 number Vertical coordinate in pixels.
--- @param linewidth number|nil Stroke width in pixels.
--- @param color string|nil Hexadecimal color.
function Draw:Line(cr, x1, y1, x2, y2, linewidth, color)
    if linewidth == nil or linewidth <= 0 then
        linewidth = 1
    end

    self:Color(cr, color)

    if x2 < 0 then
        x2 = conky_window.width - Theme.MarginX
    end

    cairo_move_to(cr, x1, y1)
    cairo_line_to(cr, x2, y2)
    cairo_set_line_width(cr, linewidth)
    cairo_stroke(cr)
end

--- Draws a rectangle outline.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Dimension in pixels.
--- @param height number Dimension in pixels.
--- @param lineheight number|nil Stroke width in pixels.
--- @param bordercolor string|nil Hexadecimal color.
function Draw:Rect(cr, x, y, width, height, lineheight, bordercolor)
    if width < 0 then
        width = conky_window.width - x - Theme.MarginX
    end

    if lineheight == nil or lineheight <= 0 then
        return
    end

    self:Color(cr, bordercolor)

    cairo_rectangle(cr, x, y, width, height)
    cairo_set_line_width(cr, lineheight)
    cairo_stroke(cr)
end

--- Draws a filled rectangle.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Dimension in pixels.
--- @param height number Dimension in pixels.
--- @param color string|nil Hexadecimal color.
function Draw:FillRect(cr, x, y, width, height, color)
    if width < 0 then
        width = conky_window.width - x - Theme.MarginX
    end

    self:Color(cr, color)
    cairo_rectangle(cr, x, y, width, height)
    cairo_fill(cr)
end

--- Draws a connected sequence of coordinate pairs.
--- @param cr cairo_t Cairo drawing context.
--- @param points number[] Flat sequence of x/y coordinate pairs.
--- @param color string|nil Hexadecimal color.
--- @param linewidth number|nil Stroke width in pixels.
function Draw:Polygon(cr, points, color, linewidth)
    if #points < 4 or linewidth == nil or linewidth <= 0 then
        return
    end

    self:Color(cr, color)

    cairo_move_to(cr, points[1], points[2])

    local i = 3
    while i < #points do
        if i > #points - 1 then
            break
        end

        cairo_line_to(cr, points[i], points[i + 1])
        i = i + 2
    end
    cairo_stroke(cr)
end

--- Fills a polygon defined by coordinate pairs.
--- @param cr cairo_t Cairo drawing context.
--- @param points number[] Flat sequence of x/y coordinate pairs.
--- @param color string|nil Hexadecimal color.
function Draw:FillPolygon(cr, points, color)
    if #points < 4 or color == nil then
        return
    end

    self:Color(cr, color)

    cairo_move_to(cr, points[1], points[2])

    local i = 3
    while i < #points do
        if i > #points - 1 then
            break
        end

        cairo_line_to(cr, points[i], points[i + 1])
        i = i + 2
    end
    cairo_fill(cr)
end

--- Draws the outline of a circle.
--- @param cr cairo_t Cairo drawing context.
--- @param cx number Horizontal coordinate in pixels.
--- @param cy number Vertical coordinate in pixels.
--- @param radius number Radius in pixels.
--- @param color string|nil Hexadecimal color.
--- @param linewidth number|nil Stroke width in pixels.
function Draw:Circle(cr, cx, cy, radius, color, linewidth)
    if linewidth == nil or linewidth <= 0 or radius == nil or radius <= 0 then
        return
    end

    self:Color(cr, color)
    cairo_arc(cr, cx, cy, radius, 0, 2 * math.pi)
    cairo_set_line_width(cr, linewidth)
    cairo_stroke(cr)
end

--- Draws a counterclockwise circular arc.
--- @param cr cairo_t Cairo drawing context.
--- @param cx number Horizontal coordinate in pixels.
--- @param cy number Vertical coordinate in pixels.
--- @param r number Radius in pixels.
--- @param color string|nil Hexadecimal color.
--- @param linewidth number|nil Stroke width in pixels.
--- @param a_start number Arc angle in radians.
--- @param a_end number Arc angle in radians.
function Draw:Arc(cr, cx, cy, r, color, linewidth, a_start, a_end)
    if linewidth == nil or linewidth <= 0 or r == nil or r <= 0 then
        return
    end

    self:Color(cr, color)
    cairo_arc_negative(cr, cx, cy, r, a_start, a_end)
    cairo_set_line_width(cr, linewidth)
    cairo_stroke(cr)
end

--- Measures the maximum horizontal text advance in a collection.
--- @param cr cairo_t Cairo drawing context.
--- @param texts string|string[] Text or array of text strings to measure.
--- @param font FontStyle|nil Font to use
--- @return number width
function TextWidth(cr, texts, font)
    local prev_font = nil
    if font then
        prev_font = Draw:Font(cr, font)
    end

    if type(texts) ~= "table" then
        texts = { texts }
    end

    local width = 0
    for _, t in ipairs(texts) do
        local extents = cairo_text_extents_t:create()
        cairo_text_extents(cr, t, extents)
        if width < extents.x_advance then
            width = extents.x_advance
        end
    end

    if prev_font then
        Draw:Font(cr, prev_font)
    end

    return width
end

--- Returns the height of the current Cairo font.
--- @param cr cairo_t Cairo drawing context.
--- @param font FontStyle|nil Font to use
--- @return number height
function GetFontHeight(cr, font)
    local prev_font = nil
    if font then
        prev_font = Draw:Font(cr, font)
    end

    local font_extents = cairo_font_extents_t:create()
    cairo_font_extents(cr, font_extents)

    if prev_font then
        Draw:Font(cr, prev_font)
    end

    return font_extents.height
end

--- Shortens text to the available Cairo width and adds an ellipsis.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|nil Text to display.
--- @param maxWidth number Maximum text advance in pixels.
--- @param suffix? string Text added when shortening.
--- @param font? FontStyle Font to use.
--- @param trimStart? boolean Shorten text at the beginning instead of the end.
--- @return string text
function TrimTextToWidth(cr, text, maxWidth, suffix, font, trimStart)
    if not cr or type(text) ~= "string" or text == "" or not maxWidth or maxWidth <= 0 then
        return ""
    end

    suffix = suffix or "…"

    local extents = cairo_text_extents_t:create()

    --- Measures text advance using the current Cairo font.
    --- @param value string Text to measure.
    --- @return number width
    local function getWidth(value)
        local prevFont = nil

        if font then
            prevFont = Draw:Font(cr, font)
        end

        cairo_text_extents(cr, value, extents)

        if prevFont then
            Draw:Font(cr, prevFont)
        end

        return extents.x_advance
    end

    -- Check if the original text fits.
    if getWidth(text) <= maxWidth then
        return text
    end

    -- Check if the suffix itself fits.
    if getWidth(suffix) > maxWidth then
        return ""
    end

    -- Remove one UTF-8 character at a time until the text fits.
    while #text > 0 do
        local shortenedText

        if trimStart then
            text = text:sub(utf8.offset(text, 2) or (#text + 1))
            shortenedText = suffix .. text
        else
            text = text:sub(1, utf8.offset(text, -1) - 1)
            shortenedText = text .. suffix
        end

        if getWidth(shortenedText) <= maxWidth then
            return shortenedText
        end
    end

    return suffix
end

--- Returns the maximum number of characters that can be displayed in the given width.
--- @param cr cairo_t Cairo drawing context.
--- @param width number Width in pixels.
--- @param font FontStyle|nil Font to check the width of
--- @return number maxCharacters
function GetMaxCharacters(cr, width, font)
    local prev_font = nil
    if font then
        prev_font = Draw:Font(cr, font)
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, "M", extents)

    if prev_font then
        Draw:Font(cr, prev_font)
    end

    return math.floor(width / extents.x_advance)
end

--- returns the current font
--- @return FontStyle|nil
function Draw:CurrentFont()
    return self._currentFont
end
