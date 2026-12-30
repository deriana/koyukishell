-- What can be changed without touching the shell's files. Put the ones that differ in
-- ~/.config/koyuki/settings.lua: return { terminal = "kitty", layout = "us" }

-- The first of these that is installed.
local function first(names)
    for _, name in ipairs(names) do
        for _, folder in ipairs({ "/usr/bin/", os.getenv("HOME") .. "/.local/bin/" }) do
            local file = io.open(folder .. name)
            if file then
                file:close()
                return name
            end
        end
    end
    return names[1]
end

return {
    -- Apps
    terminal = first({ "foot", "kitty", "alacritty" }), -- until one is picked in the shell's settings
    browser = first({ "firefox", "zen-browser", "chromium", "google-chrome-stable" }),
    editor = first({ "codium", "code", "zeditor" }),
    files = first({ "thunar", "nautilus", "dolphin" }),
    mixer = first({ "pwvucontrol", "pavucontrol" }),
    sleep = "systemctl suspend-then-hibernate",

    -- Keyboard and touchpad
    layout = "us",
    variant = "",
    options = "",
    scroll = 0.3, -- how far two fingers go
    natural = true,

    -- Looks
    gaps_in = 5,
    gaps_out = 10,
    gaps_alone = 20, -- around a window that is by itself
    opacity = 0.95, -- of windows, except terminals, pictures and video
    cursor = "", -- a cursor theme, or as the system has it
    cursor_size = 24,

    -- Workspaces that lie over the others, each with a key: what starts there when it
    -- is not running, and the windows that belong to it.
    drawers = {
        sysmon = { key = "CTRL + SHIFT + Escape", windows = { "btop" }, start = "foot -a btop -T btop btop" },
        music = { key = "SUPER + M", windows = { "Spotify", "feishin", "Supersonic", "Cider", "com.github.th-ch.youtube-music" }, start = "spotify" },
        communication = { key = "SUPER + D", windows = { "discord", "vesktop", "equibop", "whatsapp" }, start = "discord" },
        todo = { key = "SUPER + R", windows = { "todoist" }, start = "todoist" },
    },
}
