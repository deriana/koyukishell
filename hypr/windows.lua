-- How windows open. Rules that only set a tag come first, what the tags mean after them.
local set = koyuki_config

local function tag(name, field, patterns)
    for _, pattern in ipairs(patterns) do
        hl.window_rule({ match = { [field] = pattern }, tag = "+" .. name })
    end
end
local function means(name, rule)
    rule.match = { tag = name }
    hl.window_rule(rule)
end
-- What an app keeps while its title changes must not hang on a tag: those are taken off and
-- put back each time, and the window would blink.
local function always(classes, rule)
    for _, class in ipairs(classes) do
        local one = { match = { class = class } }
        for key, value in pairs(rule) do
            one[key] = value
        end
        hl.window_rule(one)
    end
end
local function share(w, h)
    return { float = true, center = true, size = ("(monitor_w*%s) (monitor_h*%s)"):format(w, h) }
end

-- The shell puts its own number here, from its settings. The last is for full screen.
-- Terminals are see-through by themselves, and their text is not.
koyuki_terminals = "foot|kitty|Alacritty|com.mitchellh.ghostty|org.wezfurlong.wezterm|btop"
hl.window_rule({ name = "koyuki-sheer", match = { class = "negative:" .. koyuki_terminals }, opacity = "0.95 override 0.95 override 1 override" })
hl.window_rule({ match = { float = true, xwayland = false }, center = true })

always({ "org.quickshell", "feh|imv|swappy|mpv", "krita|gimp|inkscape|darktable", "resolve|kdenlive|shotcut", "blender|godot", "equibop" }, { opaque = true })
tag("loose", "class", { "yad|zenity|wev", "org.gnome.FileRoller|file-roller", "blueman-manager", "feh|imv|swappy", "org.quickshell", "guifetch" })
tag("loose", "title", { "File (Operation|Upload)( Progress)?", ".* Properties", 'Rename ".*"', "ATLauncher Console", "Minecraft Game Output" })
hl.window_rule({ match = { class = "steam", title = "Friends List" }, tag = "+loose" })
tag("dialog", "title", { "(Select|Open)( a)? (File|Folder)(s)?", "Save As", "Library" })
tag("dialog", "class", { "org.pulseaudio.pavucontrol|com.saivert.pwvucontrol", "yad-icon-browser" })
hl.window_rule({ match = { class = "gimp", title = "(Save|Export) Image" }, tag = "+dialog" })
hl.window_rule({ match = { class = "blender", title = "Blender File View" }, tag = "+dialog" })
tag("large", "class", { "org.gnome.Settings" })
tag("small", "class", { "nwg-look|system-config-printer" })
always({ "steam_app_[0-9]+|steam_app_default", "gamescope" }, { opaque = true, immediate = true, idle_inhibit = "always" })
-- Menus and tooltips of X11 apps are windows too.
hl.window_rule({ match = { xwayland = true, title = "win[0-9]+" }, tag = "+menu" })
hl.window_rule({ match = { xwayland = true, title = "", class = "", initial_title = "", initial_class = "" }, tag = "+menu" })
hl.window_rule({ match = { class = "steam", title = "" }, tag = "+menu" })

means("loose", { float = true })
means("dialog", share(0.6, 0.7))
means("large", share(0.7, 0.8))
means("small", share(0.5, 0.6))
means("menu", { no_dim = true, no_shadow = true, no_blur = true, opaque = true, rounding = 10 })
hl.window_rule({ match = { class = "ueberzugpp_.*" }, float = true, no_initial_focus = true })

for name, drawer in pairs(set.drawers) do
    if drawer.over ~= false then
        local class = table.concat(drawer.windows, "|")
        hl.window_rule({ match = { class = class }, workspace = "special:" .. name })
        hl.window_rule({ match = { initial_title = class }, workspace = "special:" .. name }) -- some have no class at first
    end
end

-- A video in a corner, over everything.
hl.window_rule({
    match = { title = "Picture(-| )in(-| )[Pp]icture" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
    move = "(monitor_w*0.98-window_w) (monitor_h*0.97-window_h)",
})

-- A window by itself gets more room around it.
hl.workspace_rule({ workspace = "w[tv1]s[false]", gaps_out = set.gaps_alone })
hl.workspace_rule({ workspace = "f[1]s[false]", gaps_out = set.gaps_alone })

for _, name in ipairs({ "hyprpicker", "selection" }) do
    hl.layer_rule({ match = { namespace = name }, animation = "fade" })
end

-- What browsers only name after it opened, which the rules above come too early for.
local later = {
    { find = "^Extension: %(Bitwarden", field = "title", w = 0.2, h = 0.54 },
    { find = "Bitwarden", field = "class", w = 0.2, h = 0.54 },
    { find = "nngceckbapebfimnlniiiahkandclblb", field = "class", w = 0.2, h = 0.54 },
}
local function look(win)
    for _, rule in ipairs(later) do
        if win and win.monitor and (win[rule.field] or ""):find(rule.find) then
            local screen = win.monitor
            hl.dispatch(hl.dsp.window.float({ action = "on", window = win }))
            hl.dispatch(hl.dsp.window.resize({
                x = math.floor(screen.width / screen.scale * rule.w),
                y = math.floor(screen.height / screen.scale * rule.h),
                window = win,
            }))
            hl.dispatch(hl.dsp.window.center({ window = win }))
            return
        end
    end
end
for _, event in ipairs({ "window.open", "window.title", "window.class" }) do
    hl.on(event, look)
end
