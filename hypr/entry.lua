-- Hyprland starts here; "koyuki install" put this file in ~/.config/hypr.
-- It only loads Koyuki Shell's config. If that is broken or gone, the keys below still
-- open a terminal, so it can be mended. Your own changes go in ~/.config/koyuki.
local config = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local ok, fault = pcall(dofile, config .. "/quickshell/koyuki/hypr/hyprland.lua")

if not ok then
    local say = "Koyuki's Hyprland config has a fault. SUPER+T terminal, SUPER+Q close, SUPER+SHIFT+E log out."
    local log = os.getenv("XDG_RUNTIME_DIR") .. "/koyuki-fault"
    local file = io.open(log, "w")
    if file then
        file:write(say, "\n\n", tostring(fault), "\n\nBack to the config from before: koyuki uninstall\n")
        file:close()
    end
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
    hl.config({ misc = { disable_hyprland_logo = true, allow_session_lock_restore = true } })
    local terminal = "foot || kitty || alacritty || xterm"
    -- Unbound first: some of them may have been made before the fault.
    for key, action in pairs({
        ["SUPER + T"] = hl.dsp.exec_cmd(terminal),
        ["SUPER + Return"] = hl.dsp.exec_cmd(terminal),
        ["SUPER + Q"] = hl.dsp.window.close(),
        ["SUPER + SHIFT + E"] = hl.dsp.exit(),
        ["CTRL + SUPER + ALT + R"] = hl.dsp.exec_cmd("qs kill -c koyuki; KOYUKI_DESKTOP=1 KOYUKI_OWN=1 qs -c koyuki"),
    }) do
        hl.unbind(key)
        hl.bind(key, action, { locked = key:find("CTRL") ~= nil })
    end
    hl.exec_cmd("sleep 1; hyprctl notify 3 20000 'rgb(ecc3ca)' \"" .. say .. "\"")
    hl.on("hyprland.start", function()
        hl.exec_cmd("foot sh -c 'cat " .. log .. "; read -r _; exec ${SHELL:-sh}' || xterm")
    end)
end
