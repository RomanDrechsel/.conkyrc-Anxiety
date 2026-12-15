--- Built-in Nebula theme styles and temperature color profiles.

--- Defines the built-in Nebula theme's configuration structure.
--- @class DefaultTheme
--- @field WindowBackgroundImage? string Optional background image path.
--- @field WindowBackgroundColor? string Window background color.
--- @field WindowBorder? WindowBorder Optional window border edges.
--- @field MarginX number Horizontal window margin.
--- @field MarginY number Vertical window margin.
--- @field Padding number Spacing between elements.
--- @field Clock FontStyle Clock font style.
--- @field Date FontStyle Date font style.
--- @field Header { Text: FontStyle, Line: { Color: string, Width: number } } Section header style.
--- @field Text { Label: FontStyle, Info: FontStyle, Special: FontStyle, Large: FontStyle } General text styles.
--- @field Colors { Cyan: string, Blue: string, Violet: string, Text: string, Muted: string, GridLine: string } Shared palette.
--- @field LineGraph LineGraphTheme Line graph defaults.
--- @field PieGraph PieGraphTheme Pie graph defaults.
--- @field BarGraph BarGraphTheme Bar graph defaults.
--- @field GPU GPUTheme GPU-specific styles.
--- @field Processes ProcessesTheme Top-processes specific styles
--- @field NetworkLineGraph { Download: NetworkGraph, Upload: NetworkGraph } Network graph styles.
--- @field Temperature { Disk: TemperatureProfile, CPU: TemperatureProfile, GPU: TemperatureProfile } Temperature color profiles.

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
--- @field HistoryCount number Number of retained samples.
--- @field DefaultHeight number Default graph height.
--- @field Background string Graph background color.
--- @field Radius number Corner radius.
--- @field Gradient boolean Whether to use a gradient.
--- @field ShowLastPoint boolean Whether to show the last point.
--- @field Graph LineStyle
--- @field Border GraphBorder
--- @field Grid GraphGrid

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
--- @field ShowValue boolean Whether to display the value.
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

--- @class GPUTheme
--- @field LineGraph { Utilization: LineStyle, Memory: LineStyle }
--- @field UtilizationFont FontStyle
--- @field MemoryFont FontStyle

--- @class ProcessesTheme
--- @field ColumnsGap number gap between columns in processes list

--- @class NetworkGraph
--- @field LineColor string Line color.
--- @field LineWidth number Line stroke width.
--- @field Background string Area fill color.
--- @field Text FontStyle Text style.

--- @class TemperatureRange
--- @field Min? number Lower normalized threshold.
--- @field Max? number Upper normalized threshold.
--- @field Color string Range color.

--- @class TemperatureProfile
--- @field DefaultColor string Default temperature color.
--- @field InvalidColor string Color for invalid readings.
--- @field Colors TemperatureRange[] Ordered normalized temperature ranges.

-- Shared palette used by the built-in theme.
local colors = {
    Cyan = "#55E6FF",
    Blue = "#559CF5",
    Violet = "#C1ABFF",
    Text = "#F0F6FF",
    Muted = "#8FA6BC",
    GridLine = "#3D5874",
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
    Padding = 3,

    -- Clock and date typography.
    Clock = _ENV.font("EP Boxi", 40, "#F5D6A0", false),
    Date = _ENV.font("Space Mono", 20, "#D8A8B8", true),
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

    -- Historical line graph defaults.
    LineGraph = {
        HistoryCount = 90,
        DefaultHeight = 100,
        Background = "#14243ACC",
        Radius = 6,
        Gradient = true,
        ShowLastPoint = true,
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
            ShowValue = false,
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

    -- Normalized temperature color thresholds.
    Temperature = {
        Disk = {
            DefaultColor = colors.Text,
            InvalidColor = "FFFF3957",
            Colors = {
                {
                    Max = 0.70,
                    Color = colors.Text,
                },
                {
                    Min = 0.70,
                    Max = 0.85,
                    Color = "#FFE08A",
                },
                {
                    Min = 0.85,
                    Max = 0.95,
                    Color = "#FFAC55",
                },
                {
                    Min = 0.95,
                    Color = "#FF647C",
                },
            },
        },
        CPU = {
            DefaultColor = colors.Muted,
            InvalidColor = "FFFF3957",
            Colors = {
                {
                    Max = 0.70,
                    Color = colors.Text,
                },
                {
                    Min = 0.70,
                    Max = 0.85,
                    Color = "#FFE08A",
                },
                {
                    Min = 0.85,
                    Max = 0.95,
                    Color = "#FFAC55",
                },
                {
                    Min = 0.95,
                    Color = "#FF647C",
                },
            },
        },
        GPU = {
            DefaultColor = colors.Text,
            InvalidColor = "FFFF3957",
            Colors = {
                {
                    Max = 0.70,
                    Color = colors.Text,
                },
                {
                    Min = 0.70,
                    Max = 0.85,
                    Color = "#FFE08A",
                },
                {
                    Min = 0.85,
                    Max = 0.95,
                    Color = "#FFAC55",
                },
                {
                    Min = 0.95,
                    Color = "#FF647C",
                },
            },
        },
    },
}
