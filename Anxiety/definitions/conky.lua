---@meta
-- Generated editor metadata. Never require this file at runtime.

---Architecture of the Conky build.
---@type string
conky_build_arch = ""

---Build information for this Conky instance.
---@type string
conky_build_info = ""

---Path to the active configuration.
---@type string
conky_config = ""

---Conky version string.
---@type string
conky_version = ""

---@class ConkyInfo
---@field update_interval number # Update interval in seconds.
---@type ConkyInfo
conky_info = { update_interval = 0 }

---@class ConkyPixelSize
---@field x integer
---@field y integer

---@class ConkyWindow
---@field width number # Window width.
---@field height number # Window height.
---@field border_inner_margin integer # Inner border margin.
---@field border_outer_margin integer # Outer border margin.
---@field border_width integer # Border width.
---@field text_start_x number # Text origin X.
---@field text_start_y number # Text origin Y.
---@field text_width number # Text region width.
---@field text_height number # Text region height.
---@field display userdata|nil # X11 display handle, when available.
---@field drawable userdata|nil # X11 drawable handle, when available.
---@field visual userdata|nil # X11 visual handle, when available.
---@field scale number # Device scaling factor.
---@field pixel_size ConkyPixelSize # Physical window dimensions.
---Window information; absent without an active GUI output.
---@type ConkyWindow|nil
conky_window = nil

---Evaluate a Conky text expression.
---@param expression string
---@return string
function conky_parse(expression) end

---Set the update interval in seconds.
---@param interval number
function conky_set_update_interval(interval) end

---Get the current drawing surface. Do not retain it across draw cycles.
---@return cairo_surface_t|nil
function conky_surface() end
