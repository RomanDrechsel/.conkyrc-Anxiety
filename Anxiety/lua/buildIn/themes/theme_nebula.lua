--- Defines the built-in Nebula theme's configuration structure.
--- @class DefaultTheme
--- @field WindowBackgroundImage? string Optional background image path.
--- @field WindowBackgroundColor? string Window background color.
--- @field WindowBorder? WindowBorder Optional window border edges.
--- @field MarginX number Horizontal window margin.
--- @field MarginY number Vertical window margin.
--- @field Padding number Spacing between elements.
--- @field Header { Text: FontStyle, Line: { Color: string, Width: number } } Section header style.
--- @field Text { Label: FontStyle, Info: FontStyle, Special: FontStyle, Large: FontStyle } General text styles.
--- @field Colors { Cyan: string, Blue: string, Violet: string, Text: string, Muted: string, GridLine: string, Invalid: string } Shared palette.
--- @field Popup PopupTheme Popup theme defaults.
--- @field LineGraph LineGraphTheme Line graph defaults.
--- @field PieGraph PieGraphTheme Pie graph defaults.
--- @field BarGraph BarGraphTheme Bar graph defaults.
--- @field Clock ClockTheme Clock specific styles.
--- @field GPU GPUTheme GPU-specific styles.
--- @field Disk DiskTheme Disk-specific styles.
--- @field CPU CPUTheme CPU-specific styles.
--- @field Processes ProcessesTheme Top-processes specific styles
--- @field NetworkLineGraph { Download: NetworkGraph, Upload: NetworkGraph } Network graph styles.

--- @class BorderEdge
--- @field Width? number Border width.
--- @field Color? string Border color.

--- @class WindowBorder
--- @field Left? BorderEdge
--- @field Right? BorderEdge
--- @field Top? BorderEdge
--- @field Bottom? BorderEdge

--- @class GraphBorder
--- @field Color string Border color.
--- @field LineWidth number Border stroke width.

--- @class GraphGrid
--- @field Color string Grid color.
--- @field LineWidth number Grid stroke width.
--- @field PartsX number Horizontal divisions.
--- @field PartsY? number Vertical divisions.

--- @class GraphDot
--- @field Enabled boolean Whether to display the endpoint marker.
--- @field RadiusFactor number Marker radius, relative to the graph height. 0.5 means the dot is as high as the graph
--- @field Color? string Optional marker color override.

--- @class LineStyle
--- @field Scale number Graph scale.
--- @field LineColor string Line color.
--- @field LineWidth number Line stroke width.
--- @field Background string Area fill color.

--- @class LineGraphTheme
--- @field MaxSamples? integer Number of retained samples.
--- @field DefaultHeight number Default graph height.
--- @field Background string Graph background color.
--- @field Radius number Corner radius.
--- @field Gradient boolean Whether to use a gradient.
--- @field Graph LineStyle
--- @field Border GraphBorder
--- @field Grid GraphGrid

--- @class PopupTheme
--- @field Margin number Popup margin.
--- @field Padding number Popup padding.
--- @field Text FontStyle
--- @field Background string Popup background color.
--- @field Border GraphBorder
--- @field BorderRadius number Popup corner radius.

--- @class CPUCoresTheme
--- @field Background string color of the background of the piegraphs area
--- @field Gap number Gap between the small piegraphs for each core, default is Theme.Padding

--- @class BarStyle
--- @field Scale number Graph scale.
--- @field StartColor string Main graph color.
--- @field EndColor string? End color.
--- @field Dot GraphDot Endpoint marker settings.

--- @class PieStyle : BarStyle
--- @field EmptyColor string Color of the unfilled segment.
--- @field BarWidthPercent number Ring width percentage.
--- @field PaddingPercent number Padding percentage.
--- @field StartAngle number Starting angle in degrees.
--- @field ValueFont FontStyle Value font style.
--- @field Label FontStyle Label font style.

--- @class PieGraphTheme
--- @field DefaultSize number Default graph size.
--- @field Background string Graph background color.
--- @field PaddingPercent number Outer padding percentage.
--- @field Graph PieStyle
--- @field Border GraphBorder
--- @field Grid GraphGrid

--- @class BarGraphTheme
--- @field DefaultHeight number Default graph height.
--- @field Background string Graph background color.
--- @field Radius number Corner radius.
--- @field Graph BarStyle
--- @field Border GraphBorder
--- @field Grid GraphGrid

--- @class ClockTheme
--- @field TimeFont? FontStyle Time font style. If not set, no Time is displayed
--- @field DateFont? FontStyle Date font style. If not set, no date is displayed
--- @field Padding? number Padding between time and date, default is Theme.Padding
--- @field MarginTop? number Margin at the top of the Widget, default is Theme.Padding
--- @field MarginBottom? number Margin at the bottom of the Widget, default is Theme.Padding

--- @class GPUTheme
--- @field LineGraph { Utilization: LineStyle, Memory: LineStyle }
--- @field UtilizationFont FontStyle
--- @field MemoryFont FontStyle
--- @field TemperatureColors TemperatureColorsProfile

--- @class DiskTheme
--- @field TemperatureColors TemperatureColorsProfile

--- @class CPUTheme
--- @field Cores CPUCoresTheme
--- @field LineGraph { Utilization: LineStyle, Memory: LineStyle }
--- @field TemperatureColors TemperatureColorsProfile

--- @class ProcessesTheme
--- @field ColumnsGap number gap between columns in processes list

--- @class NetworkGraph
--- @field LineColor string Line color.
--- @field LineWidth number Line stroke width.
--- @field Background string Area fill color.
--- @field Text FontStyle Text style.

--- @class TemperatureColorsProfile
--- @field NilColor string Color for nil readings.
--- @field DefaultColor string Default temperature color.
--- @field InvalidColor string Color for invalid readings.
--- @field NormalColor string Color for normal readings.
--- @field WarningColor string Color for warning readings.
--- @field HighColor string Color for high readings.
--- @field CriticalColor string Color for critical readings.

-- Shared palette used by the built-in theme.
local colors = {
    Cyan = "#55E6FF",
    Blue = "#559CF5",
    Violet = "#C1ABFF",
    Text = "#F0F6FF",
    Muted = "#8FA6BC",
    GridLine = "#3D5874",
    Invalid = "#FF6B6B",
}
-- Default font families for headings and data.
local headerFont = "DejaVu Sans"
local dataFont = "DejaVu Sans Mono"

--- default dot for bar- and piegraph
local graphDot = {
    Enabled = true,
    RadiusFactor = 0.45,
    Color = "#E2B3FF",
}

--- @type DefaultTheme
Theme = {
    -- Window appearance and layout.
    WindowBackgroundImage = nil,
    WindowBackgroundColor = "#080F1CEB",
    WindowBorder = {
        Left = {
            Width = 2,
            Color = "#8EA9BE30",
        },
    },
    MarginX = 10,
    MarginY = 10,
    Padding = 5,

    -- Section headings and separator lines.
    Header = {
        Text = _ENV.font(headerFont, 20, colors.Cyan, true),
        Line = {
            Color = colors.Cyan,
            Width = 4,
        },
    },
    -- Common label and value styles.
    Text = {
        Label = _ENV.font(headerFont, 14, colors.Muted, false),
        Info = _ENV.font(dataFont, 14, colors.Text, false),
        Special = _ENV.font(dataFont, 15, colors.Violet, true),
        Large = _ENV.font(dataFont, 17, colors.Text, true),
    },
    Colors = colors,

    --- Popup window styling.
    Popup = {
        Margin = 4,
        Padding = 8,
        Text = _ENV.font(headerFont, 16, colors.Text, false),
        Background = "#101D2E",
        Border = {
            Color = "#55E6FF",
            LineWidth = 1,
        },
        BorderRadius = 8,
    },

    -- Historical line graph defaults.
    LineGraph = {
        MaxSamples = nil,
        DefaultHeight = 100,
        Background = "#14243ACC",
        Radius = 6,
        Gradient = true,
        Graph = {
            Scale = 100,
            LineColor = colors.Cyan,
            LineWidth = 2,
            Background = "#55E6FF30",
        },
        Border = {
            Color = colors.GridLine,
            LineWidth = 0.7,
        },
        Grid = {
            Color = colors.GridLine,
            LineWidth = 0.5,
            PartsX = 6,
            PartsY = 3,
        },
    },

    -- Circular graph defaults.
    PieGraph = {
        DefaultSize = 100,
        Background = "#101D2EAA",
        PaddingPercent = 5,
        Graph = {
            Scale = 100,
            StartColor = colors.Blue,
            EndColor = colors.Cyan,
            EmptyColor = "#2D435D",
            BarWidthPercent = 24,
            PaddingPercent = 5,
            StartAngle = -90,
            ValueFont = _ENV.font(dataFont, 12, colors.Text, false),
            Label = _ENV.font(dataFont, 14, colors.Text, false),
            Dot = graphDot,
        },
        Border = {
            Color = "#007000",
            LineWidth = 0,
        },
        Grid = {
            Color = "#CCCCCC30",
            LineWidth = 1,
            PartsX = 5,
        },
    },

    -- Horizontal bar graph defaults.
    BarGraph = {
        DefaultHeight = 15,
        Background = "#1C3048",
        Radius = 5,
        Graph = {
            Scale = 100,
            StartColor = colors.Blue,
            EndColor = colors.Cyan,
            Dot = graphDot,
        },
        Border = {
            Color = "#34516B",
            LineWidth = 0.6,
        },
        Grid = {
            Color = "#CCCCCC30",
            LineWidth = 0,
            PartsX = 5,
        },
    },

    -- Clock and date typography.
    Clock = {
        TimeFont = _ENV.font("EP Boxi", 40, "#F5D6A0", false),
        DateFont = _ENV.font("Space Mono", 20, "#D8A8B8", true),
        Padding = 10,
        MarginTop = 0,
        MarginBottom = 0,
    },

    CPU = {
        Cores = {
            Background = "#00000060",
            Gap = 5,
        },
        LineGraph = {
            Utilization = {
                Scale = 100,
                LineColor = colors.Cyan,
                LineWidth = 2,
                Background = "#55E6FF30",
            },
        },
        TemperatureColors = {
            NilColor = "#A8A8A8",
            DefaultColor = colors.Text,
            InvalidColor = colors.Invalid,
            NormalColor = colors.Text,
            WarningColor = "#FFE08A",
            HighColor = "#FFAC55",
            CriticalColor = "#FF647C",
        },
    },

    -- GPU utilization and memory visualization.
    GPU = {
        LineGraph = {
            Utilization = {
                Scale = 100,
                LineColor = colors.Cyan,
                LineWidth = 2,
                Background = "#55E6FF30",
            },
            Memory = {
                Scale = 100,
                LineColor = colors.Violet,
                LineWidth = 2,
                Background = "#B49AFF48",
            },
        },
        UtilizationFont = _ENV.font(dataFont, 14, colors.Cyan, false),
        MemoryFont = _ENV.font(dataFont, 14, colors.Violet, false),
        TemperatureColors = {
            NilColor = "#A8A8A8",
            DefaultColor = colors.Text,
            InvalidColor = colors.Invalid,
            NormalColor = colors.Text,
            WarningColor = "#FFE08A",
            HighColor = "#FFAC55",
            CriticalColor = "#FF647C",
        },
    },
    Disk = {
        TemperatureColors = {
            NilColor = "#A8A8A8",
            DefaultColor = colors.Text,
            InvalidColor = colors.Invalid,
            NormalColor = colors.Text,
            WarningColor = "#FFE08A",
            HighColor = "#FFAC55",
            CriticalColor = "#FF647C",
        },
    },

    -- top processes
    Processes = {
        ColumnsGap = 10,
    },

    -- Download and upload visualization.
    NetworkLineGraph = {
        Download = {
            LineColor = colors.Cyan,
            LineWidth = 2,
            Background = "#55E6FF48",
            Text = _ENV.font(dataFont, 15, colors.Cyan, false),
        },
        Upload = {
            LineColor = colors.Violet,
            LineWidth = 2,
            Background = "#B49AFF48",
            Text = _ENV.font(dataFont, 15, colors.Violet, false),
        },
    },
}
