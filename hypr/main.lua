-- The screen that new windows open on. The shell loads this, with koyuki_main as the name of its
-- output, or "" for the screen in use. What belongs to a window that is open stays with it: dialogs
-- and other floating ones, the shell's own settings, and a video in a corner.
local on = koyuki_main ~= nil and koyuki_main ~= ""

if on or koyuki_main_rule then
    koyuki_main_rule = hl.window_rule({
        name = "koyuki-main",
        match = {
            float = false,
            class = "negative:org.quickshell|xdg-desktop-portal.*",
            title = "negative:Picture(-| )in(-| )[Pp]icture",
        },
        monitor = on and koyuki_main or "current",
    })
    koyuki_main_rule:set_enabled(on)
end
