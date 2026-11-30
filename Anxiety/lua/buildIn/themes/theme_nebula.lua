local colors = {
    Cyan = "#55E6FF",
    Blue = "#559CF5",
    Violet = "#C1ABFF",
    Text = "#E1EFFA",
    Muted = "#BCCBD9",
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

    Clock = _ENV.font("EP Boxi", 40, colors.Cyan, false),
    Date = _ENV.font(headerFont, 16, colors.Muted, false),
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
            ShowLine = false
        },
        Border = {
            Color = "#34516B90",
            LineWidth = 0.7
        },
        Grid = {
            Color = "#92AEC425",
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
            Label = _ENV.font(dataFont, 14, colors.Muted, false),
            ValueFont = _ENV.font(dataFont, 16, colors.Text, true)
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
            EndColor = colors.Cyan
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

    NetworkGraph = {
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
        CPU = {
            DefaultColor = "#E1EFFA",
            InvalidColor = "#BCCBD9",
            Colors = {
                { Min = 0.00, Max = 0.20, Color = "#55E6FF" },
                { Min = 0.20, Max = 0.40, Color = "#65DDB4" },
                { Min = 0.40, Max = 0.70, Color = "#E1EFFA" },
                { Min = 0.70, Max = 0.85, Color = "#FFE08A" },
                { Min = 0.85, Max = 0.95, Color = "#FFAC55" },
                { Min = 0.95, Max = 1.00, Color = "#FF647C" }
            }
        }
    },
}
