--- @meta

--- Represents a label used by PieGraph component.
--- @alias GraphLabel string|number|Temperature

--- Represents a list of graph labels.
--- @alias GraphLabels GraphLabel[]

--- Combines clock settings with the clock font style.
--- @class MergedClockConfig : FontStyle,ClockConfig

--- Combines GPU settings with GPU-specific theme styles.
--- @class MergedGPUConfig : GPUTheme, GPUConfig

--- Combines Processes settings with Process-specific theme styles
--- @class MergedProcessesConfig : ProcessesTheme, ProcessesConfig

--- Combines application settings and theme styles.
--- @class MergedConfig : DefaultConfig, DefaultTheme
--- @field GPU MergedGPUConfig
--- @field Processes MergedProcessesConfig
--- @field Clock MergedClockConfig

--- Explicitly removes an inherited optional configuration or theme field.
--- Available only in customization file environments.
--- @type table
UNSET = {}
