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
    cursor = "", -- a cursor theme, or as the system has it
    cursor_size = 24,

    -- Apps with a key, in a workspace that lies over the others: what starts there when it
    -- is not running, and the windows that belong to it. With over = false the key goes to
    -- the window wherever it is, and it opens like any other.
    drawers = {
        sysmon = { key = "CTRL + SHIFT + Escape", windows = { "btop" }, start = "foot -a btop -T btop btop" },
        music = { key = "SUPER + M", windows = { "Spotify", "feishin", "Supersonic", "Cider", "com.github.th-ch.youtube-music" }, start = "spotify", over = false },
        communication = { key = "SUPER + D", windows = { "discord", "vesktop", "equibop", "whatsapp" }, start = "discord", over = false },
        todo = { key = "SUPER + R", windows = { "todoist" }, start = "todoist", over = false },
    },
}
