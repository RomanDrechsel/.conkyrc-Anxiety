--- Checks semantic theme validation against valid and invalid examples.

package.path = "../lua/?.lua;" .. package.path
local rules = require("loader.customization_rules").theme
local cases = {
    { {},                                                             true },
    { { WindowBorder = {} },                                          true },
    { { WindowBorder = false },                                       false },
    { { WindowBorder = { Left = false } },                            false },
    { { WindowBorder = { Left = {} } },                               true },
    { { WindowBorder = { Left = { Width = 0 } } },                    true },
    { { WindowBorder = { Left = { Width = 0, Color = "invalid" } } }, true },
    { { WindowBorder = { Left = { Width = 2 } } },                    false },
    { { WindowBorder = { Left = { Width = -2 } } },                   false },
    { { WindowBorder = { Left = { Width = "2" } } },                  false },
    { { WindowBorder = { Left = { Width = math.huge } } },            false },
    { { WindowBackgroundColor = "#GGGGGG" },                          false },
    { { WindowBackgroundImage = 12 },                                 false },
}
for _, edge in ipairs({ "Top", "Right", "Bottom", "Left" }) do
    for _, color in ipairs({ "#FFFFFF", "FFFFFF", "#101D2E7F", "101d2e7f" }) do
        cases[#cases + 1] = { { WindowBorder = { [edge] = { Width = 2, Color = color } } }, true }
    end
    for _, color in ipairs({ "#FFF", "##FFFFFF", "#GGGGGG", "1234567", false }) do
        cases[#cases + 1] = { { WindowBorder = { [edge] = { Width = 2, Color = color } } }, false }
    end
    for _, suffix in ipairs({ "", ".Width", ".Color" }) do
        assert(rules.optional["Theme.WindowBorder." .. edge .. suffix])
    end
end
for index, case in ipairs(cases) do
    local ok, err = rules.validate(case[1])
    assert(ok == case[2], "Case " .. index .. ": " .. tostring(err))
end
print("Passed " .. #cases .. " validation cases")
