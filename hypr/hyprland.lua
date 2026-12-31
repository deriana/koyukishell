-- The whole Hyprland config of Koyuki Shell. ~/.config/hypr/hyprland.lua loads it, see
-- "koyuki install". Order: settings, looks, windows, keys, the shell's part, yours.
local config = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local here = config .. "/quickshell/koyuki/hypr/"
local mine = config .. "/koyuki/"

koyuki_own = true -- the shell need not lay desktop.lua over this one
koyuki_config = dofile(here .. "settings.lua")
local set = koyuki_config

-- Yours may have a mistake; the rest goes on without it, and says so.
local function yours(name)
    local file = io.open(mine .. name)
    if not file then
        return nil
    end
    file:close()
    local ok, result = pcall(dofile, mine .. name)
    if ok then
        return result
    end
    local text = tostring(result):gsub("['\"\\`$]", " ")
    hl.exec_cmd("sleep 2; hyprctl notify 3 15000 'rgb(ecc3ca)' '" .. text .. "'")
end

for name, value in pairs(yours("settings.lua") or {}) do
    if name == "drawers" then
        for drawer, what in pairs(value) do
            set.drawers[drawer] = what or nil
        end
    else
        set[name] = value
    end
end

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 }) -- the shell sets the real one

for name, value in pairs({
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1",
    QT_AUTO_SCREEN_SCALE_FACTOR = "1",
    QT_QPA_PLATFORM = "wayland;xcb",
    GDK_BACKEND = "wayland,x11",
    SDL_VIDEODRIVER = "wayland,x11,windows",
    CLUTTER_BACKEND = "wayland",
    ELECTRON_OZONE_PLATFORM_HINT = "auto",
    XDG_CURRENT_DESKTOP = "Hyprland",
    XDG_SESSION_TYPE = "wayland",
    XDG_SESSION_DESKTOP = "Hyprland",
    KOYUKI_OWN = "1", -- the shell colours other apps too
    _JAVA_AWT_WM_NONREPARENTING = "1",
    XCURSOR_SIZE = tostring(set.cursor_size),
    XCURSOR_THEME = set.cursor ~= "" and set.cursor or nil,
}) do
    hl.env(name, value)
end
-- What lets open GTK 4 programs follow the colours, see colours/gtk-live.c. Built by colours/apply.sh.
local gtk = (os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/koyuki/gtk"
local gtk_before = os.getenv("GTK_PATH") or ""
if not gtk_before:find(gtk, 1, true) then
    hl.env("GTK_PATH", gtk .. (gtk_before ~= "" and ":" .. gtk_before or ""))
end
-- Qt apps take their colours from here, if it is installed.
local qtengine = io.open("/usr/share/licenses/qtengine/LICENSE") or io.open("/etc/qtengine/config.json")
if qtengine then
    qtengine:close()
    hl.env("QT_QPA_PLATFORMTHEME", "qtengine")
end

hl.config({
    general = { layout = "dwindle", gaps_workspaces = 20, gaps_in = set.gaps_in, gaps_out = set.gaps_out, border_size = 2, resize_on_border = true },
    dwindle = { preserve_split = true, smart_resizing = true },
    scrolling = {
        fullscreen_on_one_column = true,
        focus_fit_method = 1,
        column_width = 0.5,
        follow_min_visible = 0.0,
        explicit_column_widths = "0.35, 0.5, 0.65, 1.0",
    },
    input = {
        kb_layout = set.layout,
        kb_variant = set.variant,
        kb_options = set.options,
        repeat_delay = 250,
        repeat_rate = 35,
        focus_on_close = 1,
        touchpad = { natural_scroll = set.natural, disable_while_typing = true, scroll_factor = set.scroll },
    },
    binds = { scroll_event_delay = 0 },
    cursor = { hotspot_padding = 1 },
    gestures = {
        workspace_swipe_distance = 700,
        workspace_swipe_cancel_ratio = 0.15,
        workspace_swipe_min_speed_to_force = 5,
        workspace_swipe_create_new = true,
    },
    xwayland = { force_zero_scaling = true }, -- sharp at any scale
    decoration = { blur = { enabled = false, popups = true, input_methods = true } }, -- the shell turns it on for itself
    misc = {
        disable_hyprland_logo = true,
        force_default_wallpaper = 0,
        animate_manual_resizes = false,
        animate_mouse_windowdragging = false,
        on_focus_under_fullscreen = 2,
        focus_on_activate = true,
        middle_click_paste = false,
        allow_session_lock_restore = true, -- a restarted shell can show the lock screen again
        session_lock_xray = true,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
        background_color = "rgb(263746)",
    },
    debug = { error_position = 1, disable_scale_checks = true },
})

dofile(here .. "windows.lua")
dofile(here .. "show.lua")
dofile(here .. "keys.lua")
dofile(here .. "desktop.lua")

hl.on("hyprland.start", function()
    if os.getenv("KOYUKI_TRIAL") then -- in a window, next to a real session
        return
    end
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
    -- Asks for the password when a program needs more rights: the first that is there.
    hl.exec_cmd([[for a in /usr/lib/hyprpolkitagent/hyprpolkitagent /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 /usr/lib/polkit-kde-authentication-agent-1; do [ -x $a ] && exec $a; done]])
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("mpris-proxy") -- buttons on Bluetooth headsets
    hl.exec_cmd("trash-empty -f 30") -- what was thrown away a month ago
    if set.cursor ~= "" then
        hl.exec_cmd("hyprctl setcursor '" .. set.cursor .. "' " .. set.cursor_size)
        hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme '" .. set.cursor .. "'")
        hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size " .. set.cursor_size)
    end
    hl.exec_cmd("'" .. here .. "../bin/koyuki' begin")
end)

yours("hyprland.lua")
