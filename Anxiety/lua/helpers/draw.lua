-- https://www.cairographics.org/manual/
-- https://github.com/lutherush/conky/blob/master/conky/pie-ring-text/text.lua

--- Provides shared Cairo drawing and text layout operations.
--- @class Draw
--- @field _backgroundImage cairo_surface_t|nil Cached PNG surface.
--- @field _currentFont FontStyle|nil Cached font name.
--- @field _headerFadeStartX number|nil the x-coordinate of the beginning of the header fade out effect of the horizonal line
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
            _headerFadeStartX = nil,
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

--- Draws text using consistent font metrics and preserves whitespace.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|Drawable|number|nil Text or value converted to text.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @return BoundingBox box The logical bounding box of the text.
function Draw:Text(cr, text, x, y)
    if type(text) == "table" then
        if type(text.Draw) == "function" then
            return text:Draw(cr, x, y)
        else
            return BoundingBox:new(x, y, 0, 0)
        end
    end

    local fontExtents = cairo_font_extents_t:create()
    cairo_font_extents(cr, fontExtents)

    local height = fontExtents.ascent + fontExtents.descent

    text = tostring(text or "")

    if text == "" then
        return BoundingBox:new(x, y, 0, height)
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)

    cairo_save(cr)
    cairo_move_to(cr, x, y + fontExtents.ascent)
    cairo_show_text(cr, text)
    cairo_restore(cr)

    return BoundingBox:new(x, y, extents.x_advance, height)
end

--- Draws text at the configured left margin.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|number|Drawable|nil Text or value converted to text.
--- @param y number Vertical coordinate in pixels.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:LeftText(cr, text, y)
    if type(text) == "table" then
        if type(text.LeftDraw) == "function" then
            return text:LeftDraw(cr, y)
        else
            return BoundingBox:new(0, y, 0, 0)
        end
    end

    text = tostring(text or "")
    if text == "" then
        return BoundingBox:new(Theme.MarginX, y, 0, GetTextHeight(cr))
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
    if type(text) == "table" then
        if type(text.CenterDraw) == "function" then
            return text:CenterDraw(cr, y, offset_x)
        else
            return BoundingBox:new(0, y, 0, 0)
        end
    end

    if not offset_x then
        offset_x = 0
    end
    text = tostring(text or "")

    if text == "" then
        return BoundingBox:new((conky_window.width / 2) + offset_x, y, 0, GetTextHeight(cr))
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)
    local x = (conky_window.width / 2) - (extents.x_advance / 2) + offset_x
    return self:Text(cr, text, x, y)
end

--- Aligns text to the given right edge or window margin.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|number|Drawable|nil Text to display.
--- @param y number Vertical coordinate in pixels.
--- @param right_x number|nil Optional horizontal positioning coordinate in pixels.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:RightText(cr, text, y, right_x)
    if type(text) == "table" then
        if type(text.RightDraw) == "function" then
            return text:RightDraw(cr, y, right_x)
        else
            return BoundingBox:new(right_x, y, 0, GetTextHeight(cr))
        end
    end

    if not right_x then
        right_x = conky_window.width - Theme.MarginX
    end

    text = tostring(text or "")
    if text == "" then
        return BoundingBox:new(right_x, y, 0, GetTextHeight(cr))
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)

    local x = right_x - extents.x_advance
    return self:Text(cr, text, x, y)
end

--- Centers text around a given point.
--- @param cr cairo_t Cairo drawing context.
--- @param text string|number|Drawable|nil Text or value converted to text.
--- @param cx number Horizontal coordinate in pixels.
--- @param cy number Vertical coordinate in pixels.
--- @return BoundingBox box The bounding box of the drawn text.
function Draw:PointText(cr, text, cx, cy)
    if type(text) == "table" then
        if type(text.PointDraw) == "function" then
            return text:PointDraw(cr, cx, cy)
        else
            return BoundingBox:new(cx, cy, 0, 0)
        end
    end

    local fontHeight = GetTextHeight(cr)
    text = tostring(text or "")
    if text == "" then
        return BoundingBox:new(cx, cy - fontHeight, 0, fontHeight)
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text, extents)
    local x = cx - extents.x_advance / 2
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
        local fontHeight = GetTextHeight(cr)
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
--- @param text_left string|Drawable|nil Text to display.
--- @param font_left FontStyle|nil Font style; nil leaves the current font unchanged.
--- @param text_center string|Drawable|nil Text to display.
--- @param font_center FontStyle|nil Font style; nil leaves the current font unchanged.
--- @param text_right string|Drawable|nil Text to display.
--- @param font_right FontStyle|nil Font style; nil leaves the current font unchanged.
--- @return BoundingBox box Bounding box of the drawn text.
function Draw:Row(cr, y, text_left, font_left, text_center, font_center, text_right, font_right)
    local bbLeft, bbCenter, bbRight = nil, nil, nil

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

    return BoundingBox:Empty():Merge(bbLeft, bbCenter, bbRight)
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
--- @return BoundingBox bb Bounding box of the drawn text.
function Draw:Header(cr, text, y)
    if not Theme.Header or not Theme.Header.Text then
        return BoundingBox:new(Theme.MarginX, y, 0, 0)
    end

    local padding = Theme.Padding or 0
    local left = Theme.MarginX
    local right = conky_window.width - Theme.MarginX
    cairo_save(cr)

    self:Font(cr, Theme.Header.Text)
    local line = Theme.Header.Line
    local showLine = line and line.Color and line.Width and line.Width > 0
    local bbText = self:Text(cr, tostring(text or ""), left + (showLine and 9 or 0), y + padding)
    local bbReturn = bbText:Copy() or BoundingBox:new(left, y, 0, 0)
    local lineStartX = bbText:GetRight() + 10  -- 10 is the horizontal gap between text and line
    if showLine and (right - lineStartX) > 5 then
        local bbVertLine = BoundingBox:new(left, bbText:GetTop(), 3, bbText.Height)
        self:RectGradient(cr, bbVertLine, { { color = line.Color, offsetStart = 0, offsetEnd = 0.4 } }, 90)
        bbReturn = bbReturn:Merge(bbVertLine)

        -- thin, fading out line to the right of the header label
        local bbHorLine = BoundingBox:new(lineStartX, bbText:GetBottom() - line.Width - 5, right - lineStartX, line.Width)
        if not self._headerFadeStartX then
            -- Get the width of all active widget headers.
            local headers = {
                System = Locale.SystemWidget,
                CPU = Locale.CPUWidget,
                RAM = Locale.RAMWidget,
                GPU = Locale.GPUWidget,
                Disk = Locale.DiskWidget,
                Network = Locale.NetworkWidget,
                Processes = Locale.ProcessesWidget,
            }

            local texts = {}
            local widgetLoader = require("loader.widget_loader"):new()
            for _, name in pairs(widgetLoader:AllWidgets()) do
                if headers[name] then
                    texts[#texts+1] = headers[name]
                end
            end

            local maxTextWidth = #texts > 0 and GetTextWidth(cr, texts) or 0
            self._headerFadeStartX = bbText:GetLeft() + maxTextWidth
        end
        local offsetEnd = Clamp((self._headerFadeStartX - bbHorLine.X) / bbHorLine.Width, 0, 1)
        local bbRect = self:RectGradient(cr, bbHorLine, { { color = line.Color, offsetStart = 0, offsetEnd = offsetEnd } }, 0)
        bbReturn = bbReturn:Merge(bbRect)
    end
    cairo_restore(cr)

    bbReturn.Height = bbReturn.Height + padding
    return bbReturn
end

--- Draws an outlined rectangle with the border inside its bounding box.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Width in pixels.
--- @param height number Height in pixels.
--- @param lineWidth? number Border width in pixels. Defaults to 1.
--- @param color? string Hexadecimal border color.
--- @param borderRadius? number Outer corner radius in pixels. Defaults to 0.
--- @return BoundingBox bb The bounding box of the rectangle.
function Draw:Rect(cr, x, y, width, height, lineWidth, color, borderRadius)
    if width < 0 then
        width = conky_window.width - x - Theme.MarginX
    end

    lineWidth = lineWidth or 1

    if width <= 0 or height <= 0 or lineWidth <= 0 then
        return BoundingBox:Empty(x, y)
    end

    lineWidth = math.min(lineWidth, width, height)
    borderRadius = math.max(0, math.min(borderRadius or 0, width / 2, height / 2))

    local halfLine = lineWidth / 2
    local innerRadius = math.max(0, borderRadius - halfLine)

    cairo_save(cr)

    self:Color(cr, color)
    cairo_set_line_width(cr, lineWidth)
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_MITER)

    self:_roundedRectPath(cr, x + halfLine, y + halfLine, width - lineWidth, height - lineWidth, innerRadius)

    cairo_stroke(cr)
    cairo_restore(cr)

    return BoundingBox:new(x, y, width, height)
end

--- Draws a filled rectangle with optionally rounded corners.
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Width in pixels.
--- @param height number Height in pixels.
--- @param color? string Hexadecimal fill color.
--- @param borderRadius? number Corner radius in pixels. Defaults to 0.
--- @return BoundingBox bb The bounding box of the rectangle.
function Draw:FillRect(cr, x, y, width, height, color, borderRadius)
    if width < 0 then
        width = conky_window.width - x - Theme.MarginX
    end

    if width <= 0 or height <= 0 then
        return BoundingBox:Empty(x, y)
    end

    cairo_save(cr)

    self:Color(cr, color)
    self:_roundedRectPath(cr, x, y, width, height, borderRadius)

    cairo_fill(cr)
    cairo_restore(cr)

    return BoundingBox:new(x, y, width, height)
end

--- Draws a filled rectangle with a directional linear gradient.
--- Missing start or end offsets create a transition from or to transparency.
--- Colors must be supplied in ascending offset order without overlapping ranges.
--- At least one offset must be specified for each gradient color.
--- @param cr cairo_t Cairo drawing context.
--- @param bb BoundingBox The bounding box of the rectangle.
--- @param gradients GradientColor[] The gradient colors and their offsets.
--- @param angle? number Gradient direction in degrees, clockwise. Defaults to 0.
--- @param borderRadius? number Corner radius in pixels. Defaults to 0.
--- @return BoundingBox The bounding box of the drawn rectangle.
function Draw:RectGradient(cr, bb, gradients, angle, borderRadius)
    local bbEmpty = BoundingBox:Empty(bb and bb.X, bb and bb.Y)
    if not cr or not bb or not bb:Valid(false) or not gradients or #gradients == 0 then
        return bbEmpty
    end

    local validGradients = {}
    local previousOffset = 0

    for _, gradient in ipairs(gradients) do
        local offsetStart = gradient.offsetStart or gradient.offsetEnd
        local offsetEnd = gradient.offsetEnd or gradient.offsetStart

        if IsHexColor(gradient.color) and type(offsetStart) == "number" and type(offsetEnd) == "number" then
            offsetStart = math.max(previousOffset, Clamp(offsetStart, 0, 1))
            offsetEnd = Clamp(offsetEnd, 0, 1)

            if offsetEnd >= offsetStart then
                validGradients[#validGradients+1] = {
                    color = gradient.color,
                    offsetStart = gradient.offsetStart ~= nil and offsetStart or nil,
                    offsetEnd = gradient.offsetEnd ~= nil and offsetEnd or nil,
                }

                previousOffset = offsetEnd
            end
        end
    end

    if #validGradients == 0 then
        return bbEmpty
    end

    gradients = validGradients

    -- Calculate the gradient direction.
    angle = math.rad((angle or 0) % 360)

    local dx = math.cos(angle)
    local dy = math.sin(angle)

    -- Calculate the center of the rectangle.
    local cx = bb.X + bb.Width / 2
    local cy = bb.Y + bb.Height / 2

    -- Calculate the projected gradient length.
    local halfLength = (math.abs(dx) * bb.Width + math.abs(dy) * bb.Height) / 2

    local pattern = cairo_pattern_create_linear(cx - dx * halfLength, cy - dy * halfLength, cx + dx * halfLength, cy + dy * halfLength)

    for i, gradient in ipairs(gradients) do
        local r, g, b, a = SplitHexColor(gradient.color)
        --- @cast r number
        --- @cast g number
        --- @cast b number
        --- @cast a number

        local offsetStart = gradient.offsetStart or gradient.offsetEnd
        local offsetEnd = gradient.offsetEnd or gradient.offsetStart
        --- @cast offsetStart number
        --- @cast offsetEnd number

        -- Fade in from transparency.
        if i == 1 and offsetStart > 0 then
            cairo_pattern_add_color_stop_rgba(pattern, 0, r, g, b, 0)
        elseif i > 1 and gradient.offsetStart == nil then
            local previous = gradients[i - 1]
            local previousEnd = previous.offsetEnd or previous.offsetStart

            --- @cast previousEnd number

            local fadeStart = (previousEnd + offsetStart) / 2

            cairo_pattern_add_color_stop_rgba(pattern, fadeStart, r, g, b, 0)
        end

        -- Add the gradient color.
        cairo_pattern_add_color_stop_rgba(pattern, offsetStart, r, g, b, a)

        -- Keep the color constant within the specified range.
        if offsetEnd > offsetStart then
            cairo_pattern_add_color_stop_rgba(pattern, offsetEnd, r, g, b, a)
        end

        -- Fade out to transparency.
        if i == #gradients and offsetEnd < 1 then
            cairo_pattern_add_color_stop_rgba(pattern, 1, r, g, b, 0)
        elseif i < #gradients and gradient.offsetEnd == nil then
            local nextGradient = gradients[i + 1]
            local nextStart = nextGradient.offsetStart or nextGradient.offsetEnd

            --- @cast nextStart number

            local fadeEnd = (offsetEnd + nextStart) / 2

            cairo_pattern_add_color_stop_rgba(pattern, fadeEnd, r, g, b, 0)
        end
    end

    -- Draw the gradient rectangle.
    -- Draw the gradient rectangle.
    cairo_save(cr)

    cairo_set_source(cr, pattern)
    self:_roundedRectPath(cr, bb.X, bb.Y, bb.Width, bb.Height, borderRadius)

    cairo_fill(cr)
    cairo_restore(cr)

    cairo_pattern_destroy(pattern)

    return bb
end

--- Creates a rectangular path with optionally rounded corners.
--- The radius is automatically limited to half the smallest dimension.
--- @private
--- @param cr cairo_t Cairo drawing context.
--- @param x number Horizontal coordinate in pixels.
--- @param y number Vertical coordinate in pixels.
--- @param width number Rectangle width in pixels.
--- @param height number Rectangle height in pixels.
--- @param borderRadius? number Corner radius in pixels. Defaults to 0.
function Draw:_roundedRectPath(cr, x, y, width, height, borderRadius)
    borderRadius = math.max(0, math.min(borderRadius or 0, width / 2, height / 2))

    cairo_new_path(cr)

    if borderRadius == 0 then
        cairo_rectangle(cr, x, y, width, height)
        return
    end

    local right = x + width
    local bottom = y + height

    cairo_arc(cr, right - borderRadius, y + borderRadius, borderRadius, -math.pi / 2, 0)
    cairo_arc(cr, right - borderRadius, bottom - borderRadius, borderRadius, 0, math.pi / 2)
    cairo_arc(cr, x + borderRadius, bottom - borderRadius, borderRadius, math.pi / 2, math.pi)
    cairo_arc(cr, x + borderRadius, y + borderRadius, borderRadius, math.pi, math.pi * 1.5)

    cairo_close_path(cr)
end

--- Measures the maximum horizontal text advance in a collection.
--- @param cr cairo_t Cairo drawing context.
--- @param texts string|string[] Text or array of text strings to measure.
--- @param font FontStyle|nil Font to use
--- @return number width
function GetTextWidth(cr, texts, font)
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

--- Returns the visible height of the supplied reference text.
--- @param cr cairo_t Cairo drawing context.
--- @param font? FontStyle Font to use.
--- @param text? string Reference text.
--- @return number height
function GetTextHeight(cr, font, text)
    cairo_save(cr)

    if font then
        Draw:Font(cr, font)
    end

    local extents = cairo_text_extents_t:create()
    cairo_text_extents(cr, text or "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789ÄÖÜäöüß", extents)
    cairo_restore(cr)

    return extents.height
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

--- Wraps text into multiple lines without exceeding the specified width.
--- Prefers whitespace boundaries and splits oversized words at UTF-8 character boundaries.
--- Existing line breaks are preserved.
--- @param cr cairo_t Cairo drawing context.
--- @param text string The text to wrap.
--- @param maxWidth number Maximum line width in pixels.
--- @param font? FontStyle Optional font used for measuring.
--- @return string[] lines The wrapped text lines.
function WrapTextToWidth(cr, text, maxWidth, font)
    if not cr or type(text) ~= "string" or maxWidth <= 0 then
        return {}
    end

    local lines = {}
    local extents = cairo_text_extents_t:create()

    cairo_save(cr)

    local previousFont = Draw:CurrentFont()

    if font then
        Draw:Font(cr, font)
    end

    --- Measures the width of a string.
    --- @param value string
    --- @return number
    local function getWidth(value)
        cairo_text_extents(cr, value, extents)
        return extents.width
    end

    text = text:gsub("\r\n", "\n"):gsub("\r", "\n")

    for paragraph in (text .. "\n"):gmatch("(.-)\n") do
        local currentLine = ""

        for word in paragraph:gmatch("%S+") do
            local candidate = currentLine == "" and word or currentLine .. " " .. word

            if getWidth(candidate) <= maxWidth then
                currentLine = candidate
            else
                if currentLine ~= "" then
                    lines[#lines+1] = currentLine
                    currentLine = ""
                end

                if getWidth(word) <= maxWidth then
                    currentLine = word
                else
                    -- Split oversized words at UTF-8 character boundaries.
                    for _, codepoint in utf8.codes(word) do
                        local character = utf8.char(codepoint)
                        candidate = currentLine .. character

                        if currentLine ~= "" and getWidth(candidate) > maxWidth then
                            lines[#lines+1] = currentLine
                            currentLine = character
                        else
                            currentLine = candidate
                        end
                    end
                end
            end
        end

        lines[#lines+1] = currentLine
    end

    if font then
        Draw:Font(cr, previousFont)
    end

    cairo_restore(cr)

    return lines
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

Draw = Draw:new()
