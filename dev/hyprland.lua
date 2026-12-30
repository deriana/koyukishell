-- Hyprland config for the nested test session only (see dev/nested.sh).
-- The real session config in ~/.config/hypr is never read or changed.
-- Mod key is ALT here, because the outer session already takes SUPER.
local mod    = "ALT"
local accent = "#b3bee2"
local edge   = "#596880"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    input = { kb_layout = "us", kb_variant = "dvorak" },
    general = {
        gaps_in = 5,
        gaps_out = 10,
        border_size = 2,
        layout = "dwindle",
        col = { active_border = accent, inactive_border = edge },
    },
    decoration = {
        rounding = 22,
        shadow = { enabled = false },
        blur = { enabled = false },
    },
    binds = { scroll_event_delay = 500 }, -- one step for one swipe
    misc = {
        disable_hyprland_logo = true,
        allow_session_lock_restore = true, -- lets a restarted shell show the lock screen again
        force_default_wallpaper = 0,
        disable_watchdog_warning = true,
    },
})

hl.curve("pop", { type = "bezier", points = { { 0, 0 }, { 0.58, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 1.8, bezier = "pop", style = "popin 97%" })

hl.window_rule({ match = { class = "org.quickshell", title = "Settings" }, float = true, center = true, size = "880 720" })

-- This writes to the everyday clipboard history. When a copied-from app closes,
-- cliphist drops the newest item, which here could be one from the real desktop,
-- so that event is left out. Set CLIPHIST_DB_PATH to use a separate history.
local store = [[sh -c '[ "$CLIPBOARD_STATE" = clear ] || exec cliphist store']]

-- Tells the shell to leave notifications to the real desktop.
hl.env("KOYUKI_NESTED", "1")

hl.on("hyprland.start", function()
    hl.exec_cmd("wl-paste --type text --watch " .. store)
    hl.exec_cmd("wl-paste --type image --watch " .. store)
    hl.exec_cmd("qs -c koyuki")
end)

-- Leaving this window can hide a key release from it, so it goes on believing
-- that Super, Shift or Caps Lock is down. Those must not block the keys below.
local function bind(key, action)
    for _, held in ipairs({ "", "SHIFT + ", "CAPS + ", "SHIFT + CAPS + " }) do
        hl.bind(held .. mod .. " + " .. key, action)
        hl.bind("SUPER + " .. held .. mod .. " + " .. key, action)
    end
end

bind("T", hl.dsp.exec_cmd("foot"))
-- Start the shell again, for when a live reload did not take.
-- After a crash Quickshell brings a copy back, so it stops until none is left.
bind("R", hl.dsp.exec_cmd("while qs kill -c koyuki; do sleep 0.4; done; qs -c koyuki"))
hl.bind("CTRL + SPACE", hl.dsp.global("quickshell:launcher"))
bind("SPACE", hl.dsp.global("quickshell:launcher"))
-- ALT alone opens it too, like SUPER in the outer session. A key pressed with it cancels that.
hl.bind("ALT_L", hl.dsp.global("quickshell:launcherPress"), { non_consuming = true, ignore_mods = true })
hl.bind(mod .. " + ALT_L", hl.dsp.global("quickshell:launcherTap"), { release = true, non_consuming = true, ignore_mods = true })
for _, button in ipairs({ "mouse:272", "mouse:273", "mouse:274" }) do
    hl.bind(mod .. " + " .. button, hl.dsp.global("quickshell:launcherInterrupt"), { non_consuming = true })
end
-- Hold ALT to move a window with the left button and size it with the right one.
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
bind("G", hl.dsp.window.float())
bind("V", hl.dsp.global("quickshell:clipboard"))
bind("W", hl.dsp.global("quickshell:wallpaper"))
bind("S", hl.dsp.global("quickshell:screenshot"))
hl.bind("Print", hl.dsp.global("quickshell:screenshot"))
-- Not ALT + TAB: the outer session keeps that for itself.
hl.bind("SUPER + TAB", hl.dsp.global("quickshell:overview"))
-- Between windows: ALT + N, as the outer session has ALT + TAB. Letting go of ALT picks.
for _, held in ipairs({ "", "CAPS + ", "SUPER + ", "SUPER + CAPS + " }) do
    hl.bind(held .. mod .. " + N", hl.dsp.global("quickshell:switcherNext"))
    hl.bind(held .. mod .. " + SHIFT + N", hl.dsp.global("quickshell:switcherPrevious"))
end
hl.bind(mod .. " + ALT_L", hl.dsp.global("quickshell:switcherDone"), { release = true, transparent = true, non_consuming = true, ignore_mods = true })
-- M for messages: the list, and with SHIFT a trial one.
for _, held in ipairs({ "", "CAPS + ", "SUPER + ", "SUPER + CAPS + " }) do
    hl.bind(held .. mod .. " + M", hl.dsp.global("quickshell:notifications"))
    hl.bind(held .. mod .. " + SHIFT + M", hl.dsp.global("quickshell:notificationsTest"))
end
-- Volume, and with SHIFT brightness. The laptop's own keys go to the real desktop,
-- which changes the same volume and brightness, so those show here too.
for _, held in ipairs({ "", "CAPS + ", "SUPER + ", "SUPER + CAPS + " }) do
    for key, way in pairs({ Up = "Up", Down = "Down" }) do
        hl.bind(held .. mod .. " + " .. key, hl.dsp.global("quickshell:volume" .. way), { repeating = true })
        hl.bind(held .. mod .. " + SHIFT + " .. key, hl.dsp.global("quickshell:brightness" .. way), { repeating = true })
    end
end
bind("U", hl.dsp.global("quickshell:mute"))
bind("L", hl.dsp.global("quickshell:lock"))
bind("I", hl.dsp.global("quickshell:settings"))
bind("O", hl.dsp.global("quickshell:overview"))
bind("Q", hl.dsp.window.close())
bind("F", hl.dsp.window.fullscreen({ action = "toggle" }))
-- Swipes with three or four fingers never reach a nested session, so here it is
-- two fingers with ALT held: up and down for all workspaces, sideways to switch.
bind("mouse_down", hl.dsp.global("quickshell:overviewOpen"))
bind("mouse_up", hl.dsp.global("quickshell:overviewClose"))
bind("mouse_right", hl.dsp.focus({ workspace = "+1" }))
bind("mouse_left", hl.dsp.focus({ workspace = "-1" }))
for i = 1, 10 do
    bind(i % 10, hl.dsp.focus({ workspace = i }))
end
