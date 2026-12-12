---@meta

---Represents a label used by PieGraph component.
---@alias GraphLabel string|number|Temperature

---Represents a list of graph labels.
---@alias GraphLabels GraphLabel[]

--- Combines clock settings with the clock font style.
---@class MergedClockConfig : FontStyle
---@field Enabled boolean Whether the clock widget is enabled.

--- Combines GPU settings with GPU-specific theme styles.
---@class MergedGPUConfig : GPUTheme
---@field Enabled boolean Whether the GPU widget is enabled.
---@field Driver string GPU driver.
---@field VideoCardName string|nil Optional GPU name override.

--- Combines application settings and theme styles.
---@class MergedConfig : DefaultConfig, DefaultTheme
---@field Clock MergedClockConfig Clock settings and styles.
---@field GPU MergedGPUConfig GPU settings and styles.


--- Explicitly removes an inherited optional configuration or theme field.
--- Available only in customization file environments.
---@type table
UNSET = {}
