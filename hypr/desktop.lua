-- The shell's own part of the Hyprland config. hyprland.lua loads it, and "koyuki on"
-- lays it over another config, which is not changed: `hyprctl reload` takes it away.
-- Keys for windows, workspaces and apps stay as that config has them. Only the
-- ones that talk to its shell are taken over. Loaded by bin/koyuki, and by the
-- shell again whenever Hyprland reads its config anew.

local koyuki = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/quickshell/koyuki/bin/koyuki"

local function shell(name)
    return hl.dsp.global("quickshell:" .. name)
end

-- Every key first loses what it did.
local freed = {}
local function bind(keys, action, flags)
    for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
        local id = key:gsub("%s+", ""):lower()
        if not freed[id] then
            hl.unbind(key)
            freed[id] = true
        end
        hl.bind(key, action, flags)
    end
end

local locked = { locked = true }
local held = { locked = true, repeating = true }

---- Keys

-- SUPER alone opens the launcher. A key or click with it does not.
bind("SUPER_L", shell("launcherPress"), { non_consuming = true, ignore_mods = true })
bind("SUPER + SUPER_L", shell("launcherTap"), { release = true, non_consuming = true, ignore_mods = true })
for _, button in ipairs({ "mouse:272", "mouse:273", "mouse:274" }) do
    -- These also move and resize windows, so nothing is unbound.
    hl.bind("SUPER + " .. button, shell("launcherInterrupt"), { non_consuming = true })
end

bind("SUPER + TAB", shell("overview"))
bind("ALT + TAB", shell("switcherNext"))
bind("SHIFT + ALT + TAB", shell("switcherPrevious"))
hl.bind("ALT + ALT_L", shell("switcherDone"), { release = true, transparent = true, non_consuming = true, ignore_mods = true })

bind("SUPER + N", shell("notifications"))
bind("CTRL + ALT + C", shell("notificationsClear"), locked)
bind("SUPER + K", shell("quick"))
bind("SUPER + A", shell("reminders"))
bind("CTRL + ALT + Delete", shell("power"))
bind("SUPER + L", shell("lock"))

bind({ "SUPER + V", "SUPER + ALT + V" }, shell("clipboard"))
bind("SUPER + Period", shell("emoji"))
bind({ "Print", "SUPER + SHIFT + S", "SUPER + SHIFT + ALT + S" }, shell("screenshot"))
bind({ "CTRL + ALT + R", "SUPER + ALT + R", "SUPER + SHIFT + ALT + R" }, shell("record"))
bind("SUPER + SHIFT + C", shell("colourPicker"))
bind("SUPER + SHIFT + W", shell("wallpaper"))

bind("XF86AudioRaiseVolume", shell("volumeUp"), held)
bind("XF86AudioLowerVolume", shell("volumeDown"), held)
bind({ "XF86AudioMute", "SUPER + SHIFT + M" }, shell("mute"), locked)
bind("XF86AudioMicMute", shell("micMute"), locked)
bind("XF86MonBrightnessUp", shell("brightnessUp"), held)
bind("XF86MonBrightnessDown", shell("brightnessDown"), held)
bind({ "XF86AudioPlay", "XF86AudioPause", "CTRL + SUPER + Space" }, shell("mediaToggle"), locked)
bind({ "XF86AudioNext", "CTRL + SUPER + Equal" }, shell("mediaNext"), locked)
bind({ "XF86AudioPrev", "CTRL + SUPER + Minus" }, shell("mediaPrevious"), locked)
bind({ "XF86AudioStop", "CTRL + SUPER + Backspace" }, shell("mediaStop"), locked)

-- Restart the shell; a locked screen stays locked. And back to the everyday one.
bind({ "CTRL + SUPER + ALT + R", "SUPER + ALT + L" }, hl.dsp.exec_cmd(koyuki .. " restart"), locked)
if not koyuki_own then
    bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd(koyuki .. " off"))
end

-- For what to do when the lid closes, if that is not to sleep, and for the
-- laptop's screen while another one is on.
hl.bind("switch:on:Lid Switch", shell("lidClosed"), locked)
hl.bind("switch:off:Lid Switch", shell("lidOpened"), locked)
bind("SUPER + I", shell("settings"))

---- Touchpad

-- Four fingers up shows all workspaces. Down leaves them again, and otherwise
-- locks the screen. The rest is as the everyday config has it.
hl.gesture({ fingers = 4, direction = "up", action = function() hl.dispatch(shell("overviewOpen")) end })
if not koyuki_own then
    hl.gesture({ fingers = 4, direction = "down", action = "unset" }) -- the everyday one
end
hl.gesture({ fingers = 4, direction = "down", action = function() hl.dispatch(shell("swipeDown")) end })

---- Looks. The shell adds the border colours, the movements and what was changed
---- in its settings.

hl.config({
    general = { gaps_in = 5, gaps_out = 10, border_size = 2 },
    decoration = { rounding = 22, rounding_power = 2, shadow = { enabled = false } },
})
-- Its settings are a window like any other, so it floats, and comes along to other workspaces.
hl.window_rule({ match = { class = "org.quickshell", title = "Settings" }, float = true, pin = true, center = true, size = "880 720" })
-- The shell turns blur on, and this off when its settings want it for panels only.
koyuki_plain = hl.window_rule({ name = "koyuki-plain", match = { class = ".*" }, no_blur = true })
-- The shell's own surfaces already move by themselves.
hl.layer_rule({ match = { namespace = "koyuki-.*" }, no_anim = true })
