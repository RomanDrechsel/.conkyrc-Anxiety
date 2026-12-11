--- Built-in Nebula theme styles and temperature color profiles.

local colors = {
    Cyan     = "#55E6FF",
    Blue     = "#559CF5",
    Violet   = "#C1ABFF",
    Text     = "#F0F6FF",
    Muted    = "#8FA6BC",
    GridLine = "#3D5874",
}
local headerFont = "DejaVu Sans"
local dataFont = "DejaVu Sans Mono"

Theme = {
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

    Clock = _ENV.font("EP Boxi", 40, "#F5D6A0", false),
    Date = _ENV.font("Space Mono", 20, "#D8A8B8", true),
    Header = {
        Text = _ENV.font(headerFont, 20, colors.Cyan, true),
        Line = {
            Color = colors.Cyan,
            Width = 4,
        }
    },
    Text = {
        Label = _ENV.font(headerFont, 14, colors.Muted, false),
        Info = _ENV.font(dataFont, 14, colors.Text, false),
        Special = _ENV.font(dataFont, 15, colors.Violet, true),
        Large = _ENV.font(dataFont, 17, colors.Text, true)
    },
    Colors = colors,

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
            LineWidth = 0.7
        },
        Grid = {
            Color = colors.GridLine,
            LineWidth = 0.5,
            PartsX = 6,
            PartsY = 3
        }
    },

    PieGraph = {
        DefaultSize = 100,
        Background = "#101D2EAA",
        PaddingPercent = 5,
        Graph = {
            Scale = 100,
            Color = colors.Blue,
            EndColor = colors.Cyan,
            EmptyColor = "#2D435D",
            FillColor = "#4788F540",
            BarWidthPercent = 24,
            PaddingPercent = 5,
            StartAngle = -90,
            ShowValue = false,
            ValueFont = _ENV.font(dataFont, 12, colors.Text, false),
            Label = _ENV.font(dataFont, 14, colors.Text, false),
            Dot = {
                Enabled = true,
                Radius = 0,
                Color = nil
            }
        },
        Border = {
            Color = "#007000",
            LineWidth = 0
        },
        Grid = {
            Color = "#CCCCCC30",
            LineWidth = 1,
            PartsX = 5
        }
    },

    BarGraph = {
        DefaultHeight = 15,
        Background = "#1C3048",
        Radius = 5,
        Graph = {
            Scale = 100,
            Color = colors.Blue,
            FillColor = "#4788F540",
            EndColor = colors.Cyan,
            Dot = {
                Enabled = true,
                Radius = 0,
                Color = nil
            }
        },
        Border = {
            Color = "#34516B",
            LineWidth = 0.6
        },
        Grid = {
            Color = "#CCCCCC30",
            LineWidth = 0,
            PartsX = 5
        }
    },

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
            }
        },
        UtilizationFont = _ENV.font(dataFont, 14, colors.Cyan, false),
        MemoryFont = _ENV.font(dataFont, 14, colors.Violet, false),
    },

    NetworkLineGraph = {
        Download = {
            LineColor = colors.Cyan,
            LineWidth = 2,
            Background = "#55E6FF48",
            Text = _ENV.font(dataFont, 15, colors.Cyan, false)
        },
        Upload = {
            LineColor = colors.Violet,
            LineWidth = 2,
            Background = "#B49AFF48",
            Text = _ENV.font(dataFont, 15, colors.Violet, false)
        }
    },

    Temperature = {
        Disk = {
            DefaultColor = colors.Text,
            InvalidColor = "FFFF3957",
            Colors = {
                {
                     Max = 0.70,
                     Color = colors.Text
                    },
                {
                    Min = 0.70,
                    Max = 0.85,
                    Color = "#FFE08A"
                },
                {
                    Min = 0.85,
                    Max = 0.95,
                    Color = "#FFAC55"
                },
                {
                    Min = 0.95,
                    Color = "#FF647C"
                 },
            },
        },
        CPU = {
            DefaultColor = colors.Muted,
            InvalidColor = "FFFF3957",
            Colors = {
                {
                    Max = 0.70,
                    Color = colors.Text
                },
                {
                    Min = 0.70,
                    Max = 0.85,
                    Color = "#FFE08A"
                },
                {
                    Min = 0.85,
                    Max = 0.95,
                    Color = "#FFAC55"
                },
                {
                    Min = 0.95,
                    Color = "#FF647C"
                }
            }
        },
        GPU = {
            DefaultColor = colors.Text,
            InvalidColor = "FFFF3957",
            Colors = {
                {
                    Max = 0.70,
                    Color = colors.Text
                },
                {
                    Min = 0.70,
                    Max = 0.85,
                    Color = "#FFE08A"
                },
                {
                    Min = 0.85,
                    Max = 0.95,
                    Color = "#FFAC55"
                },
                {
                    Min = 0.95,
                    Color = "#FF647C"
                }
            }
        },
    },
}
