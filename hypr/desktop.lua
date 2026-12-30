-- Turns the running Hyprland session into Koyuki Shell's. This is laid over the
-- everyday config, which is not changed: `hyprctl reload` takes all of it away.
-- Keys for windows, workspaces and apps stay as that config has them. Only the
-- ones that talk to its shell are taken over. Loaded by bin/koyuki, and by the
-- shell again whenever Hyprland reads its config anew.

local koyuki = os.getenv("HOME") .. "/.config/quickshell/koyuki/bin/koyuki"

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
bind("CTRL + ALT + Delete", shell("power"))
bind("SUPER + L", shell("lock"))

bind({ "SUPER + V", "SUPER + ALT + V" }, shell("clipboard"))
bind("SUPER + Period", shell("emoji"))
bind({ "Print", "SUPER + SHIFT + S", "SUPER + SHIFT + ALT + S" }, shell("screenshot"))
bind({ "CTRL + ALT + R", "SUPER + ALT + R", "SUPER + SHIFT + ALT + R" }, shell("record"))
bind("SUPER + SHIFT + C", shell("colourPicker"))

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
bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd(koyuki .. " off"))

---- Touchpad

-- Four fingers up shows all workspaces. Down leaves them again, and otherwise
-- puts the computer to sleep. The rest is as the everyday config has it.
hl.gesture({ fingers = 4, direction = "up", action = function() hl.dispatch(shell("overviewOpen")) end })
hl.gesture({ fingers = 4, direction = "down", action = "unset" }) -- the everyday one
hl.gesture({ fingers = 4, direction = "down", action = function() hl.dispatch(shell("swipeDown")) end })

---- Looks. The shell sets the border colours, which follow its palette.

hl.config({
    general = { gaps_in = 5, gaps_out = 10, border_size = 2 },
    decoration = { rounding = 22, rounding_power = 2, shadow = { enabled = false } },
})
hl.curve("koyukiIn", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("koyukiOut", { type = "bezier", points = { { 0.3, 0 }, { 0.8, 0.15 } } })
hl.curve("koyukiMove", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.6, bezier = "koyukiIn", style = "popin 94%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.6, bezier = "koyukiOut", style = "popin 96%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.6, bezier = "koyukiMove" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.6, bezier = "koyukiMove", style = "slide" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.4, bezier = "koyukiMove" })
hl.animation({ leaf = "border", enabled = true, speed = 2.6, bezier = "koyukiMove" })
-- The shell turns blur on for its panels. Windows go without, unless the everyday
-- config had it on.
if not hl.get_config("decoration.blur.enabled") then
    hl.window_rule({ match = { class = ".*" }, no_blur = true })
end
-- The shell's own surfaces already move by themselves.
hl.layer_rule({ match = { namespace = "koyuki-.*" }, no_anim = true })
