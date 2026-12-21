--- @meta

--- Represents a label used by PieGraph component.
--- @alias GraphLabel string|number|Temperature

--- Represents a list of graph labels.
--- @alias GraphLabels GraphLabel[]

--- Supported temperature units
--- @alias SupportedTemperatureUnit "C"|"F"|"K"

--- State of a temperature value
--- @alias TemperatureState "nil"|"normal"|"warning"|"high"|"critical"|"invalid"

--- Represents an object that can draw itself.
--- @class Drawable
--- @field LeftDraw fun(self: Drawable, cr: cairo_t, y: number): number, number
--- @field CenterDraw fun(self: Drawable, cr: cairo_t, y: number, offset_x: number|nil): number, number
--- @field RightDraw fun(self: Drawable, cr: cairo_t, y: number, right_x: number|nil): number, number
--- @field PointDraw fun(self: Drawable, cr: cairo_t, cx: number, cy: number): number, number
--- @field Draw fun(self: Drawable, cr: cairo_t, x: number, y: number): number, number

--- Combines clock settings with the clock font style.
--- @class MergedClockConfig : FontStyle,ClockConfig

--- Combines GPU settings with GPU-specific theme styles.
--- @class MergedGPUConfig : GPUTheme, GPUConfig

--- Combines Processes settings with Process-specific theme styles
--- @class MergedProcessesConfig : ProcessesTheme, ProcessesConfig

--- Combines Disk settings with Disk-specific theme styles.
--- @class MergedDiskConfig: DiskTheme, DiskConfig

--- Combines application settings and theme styles.
--- @class MergedConfig : DefaultConfig, DefaultTheme
--- @field GPU MergedGPUConfig
--- @field Disk MergedDiskConfig
--- @field Processes MergedProcessesConfig
--- @field Clock MergedClockConfig

--- Explicitly removes an inherited optional configuration or theme field.
--- Available only in customization file environments.
--- @type table
UNSET = {}
