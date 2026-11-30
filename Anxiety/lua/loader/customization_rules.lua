local Rules = {}

local edges = { "Top", "Right", "Bottom", "Left" }

local function isHexColor(value)
    if type(value) ~= "string" then
        return false
    end

    value = value:gsub("^#", "")
    return (#value == 6 or #value == 8) and value:match("^%x+$") ~= nil
end

local optional = {
    ["Theme.WindowBackgroundImage"] = true,
    ["Theme.WindowBackgroundColor"] = true,
    ["Theme.WindowBorder"] = true
}

-- Expand the optional paths for the existing schema validator.
for _, edge in ipairs(edges) do
    local path = "Theme.WindowBorder." .. edge
    optional[path] = true
    optional[path .. ".Width"] = true
    optional[path .. ".Color"] = true
end

local function validateTheme(theme)
    if type(theme) ~= "table" then
        return false, "Theme must be a table"
    end

    if theme.WindowBackgroundImage ~= nil
        and type(theme.WindowBackgroundImage) ~= "string" then
        return false, "Theme.WindowBackgroundImage must be a string"
    end

    if theme.WindowBackgroundColor ~= nil
        and not isHexColor(theme.WindowBackgroundColor) then
        return false, "Theme.WindowBackgroundColor must be a valid hex color"
    end

    local borders = theme.WindowBorder
    if borders == nil then
        return true
    end

    if type(borders) ~= "table" then
        return false, "Theme.WindowBorder must be a table"
    end

    for _, edge in ipairs(edges) do
        local border = borders[edge]
        local path = "Theme.WindowBorder." .. edge

        if border ~= nil then
            if type(border) ~= "table" then
                return false, path .. " must be a table"
            end

            local width = border.Width
            if width ~= nil and (type(width) ~= "number"
                    or width ~= width or width == math.huge
                    or width == -math.huge or width < 0) then
                return false, path .. ".Width must be a finite non-negative number"
            end

            -- A color is mandatory only for an enabled border.
            if width ~= nil and width > 0 and not isHexColor(border.Color) then
                return false, path .. ".Color must be a valid hex color when Width > 0"
            end
        end
    end

    return true
end

Rules.theme = {
    optional = optional,
    validate = validateTheme
}

return Rules
