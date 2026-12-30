-- How windows move. The shell loads this, with koyuki_pace as its settings have it:
-- above 1 is slower.
local pace = koyuki_pace or 1

hl.curve("koyukiIn", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("koyukiOut", { type = "bezier", points = { { 0.3, 0 }, { 0.8, 0.15 } } })
hl.curve("koyukiMove", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.6 * pace, bezier = "koyukiIn", style = "popin 94%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.6 * pace, bezier = "koyukiOut", style = "popin 96%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.6 * pace, bezier = "koyukiMove" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.6 * pace, bezier = "koyukiMove", style = "slide" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.4 * pace, bezier = "koyukiMove" })
hl.animation({ leaf = "border", enabled = true, speed = 2.6 * pace, bezier = "koyukiMove" })
