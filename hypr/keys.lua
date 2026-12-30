-- Keys for windows, workspaces and apps. Those that talk to the shell are in desktop.lua.
local set = koyuki_config
local again = { repeating = true }

local function bind(keys, action, flags)
    for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
        -- A wheel repeats by itself.
        hl.bind(key, action, not (flags == again and key:find("mouse")) and flags or nil)
    end
end
local function run(command)
    return hl.dsp.exec_cmd(command)
end

---- Apps

bind({ "SUPER + T" }, run(set.terminal))
bind("SUPER + W", run(set.browser))
bind("SUPER + C", run(set.editor))
bind("SUPER + E", run(set.files))
bind("CTRL + ALT + V", run(set.mixer))
bind("SUPER + SHIFT + L", run(set.sleep), { locked = true })
-- Types what was copied last, for places that do not paste.
bind("CTRL + SHIFT + ALT + V", run([[sleep 0.5; ydotool type -d 1 "$(cliphist list | head -1 | cliphist decode)"]]), { locked = true })
bind("SUPER + ALT + F12", run("notify-send -a Koyuki 'A trial notification' 'It works.' -A one='Good' -A two='Fine'"))

---- Workspaces. They come in tens: with the second ten in view, 1 is number 11.
---- One that is asked for comes to the screen in use, see show.lua.

local function show(workspace)
    return function()
        koyuki_show(workspace)
    end
end
local function take(workspace)
    return function()
        local now = hl.get_active_workspace()
        if type(workspace) == "string" and now and now.id and now.id > 0 then
            workspace = math.max(1, now.id + tonumber(workspace))
        end
        hl.dispatch(hl.dsp.window.move({ workspace = workspace, follow = false }))
        if koyuki_elsewhere(workspace) then
            hl.dispatch(hl.dsp.focus({ workspace = workspace })) -- along to that screen
        else
            koyuki_show(workspace)
        end
    end
end

local function to(kind, number)
    return function()
        local now = hl.get_active_workspace()
        local id = now and type(now.id) == "number" and now.id > 0 and now.id or 1
        local ten, place = math.floor((id - 1) / 10), (id - 1) % 10 + 1
        local wanted = kind:find("ten") and (number - 1) * 10 + place or ten * 10 + number
        if kind:find("take") then
            take(wanted)()
        elseif kind == "send" then
            hl.dispatch(hl.dsp.window.move({ workspace = wanted, follow = false }))
        else
            koyuki_show(wanted)
        end
    end
end
for i = 1, 10 do
    local key = " + " .. i % 10
    bind("SUPER" .. key, to("go", i))
    bind("SUPER + ALT" .. key, to("take", i))
    bind("SUPER + SHIFT" .. key, to("send", i))
    bind("CTRL + SUPER" .. key, to("go ten", i))
    bind("CTRL + SUPER + ALT" .. key, to("take ten", i))
end

bind({ "SUPER + mouse_down", "CTRL + SUPER + Right", "SUPER + Page_Down" }, show("+1"), again)
bind({ "SUPER + mouse_up", "CTRL + SUPER + Left", "SUPER + Page_Up" }, show("-1"), again)
bind("CTRL + SUPER + mouse_down", show("+10"))
bind("CTRL + SUPER + mouse_up", show("-10"))
bind({ "SUPER + ALT + mouse_down", "SUPER + ALT + Page_Down", "CTRL + SUPER + SHIFT + Right" }, take("+1"), again)
bind({ "SUPER + ALT + mouse_up", "SUPER + ALT + Page_Up", "CTRL + SUPER + SHIFT + Left" }, take("-1"), again)
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })

---- Apps with a key of their own, some in a workspace over the others

local function drawer(name, what)
    if what.over == false then
        return function()
            for _, win in ipairs(hl.get_windows() or {}) do
                for _, class in ipairs(what.windows) do
                    if win.class == class or win.initial_title == class then
                        hl.dispatch(hl.dsp.focus({ window = win }))
                        return
                    end
                end
            end
            hl.dispatch(run(what.start))
        end
    end
    return function()
        local open = hl.get_active_special_workspace()
        hl.dispatch(hl.dsp.workspace.toggle_special(name))
        if open and open.name == "special:" .. name then
            return
        end
        local there = false
        for _, win in ipairs(hl.get_windows() or {}) do
            for _, class in ipairs(what.windows) do
                if win.class == class or win.initial_title == class then
                    there = true
                    if not win.workspace or win.workspace.name ~= "special:" .. name then
                        hl.dispatch(hl.dsp.window.move({ window = win, workspace = "special:" .. name, follow = false }))
                    end
                end
            end
        end
        if not there and what.start then
            hl.dispatch(hl.dsp.exec_cmd(what.start, { workspace = "special:" .. name }))
        end
    end
end
for name, what in pairs(set.drawers) do
    bind(what.key, drawer(name, what))
end

---- Windows

for _, way in ipairs({ "left", "right", "up", "down" }) do
    bind("SUPER + " .. way, hl.dsp.focus({ direction = way }))
    bind("SUPER + SHIFT + " .. way, hl.dsp.window.move({ direction = way }))
    hl.gesture({ fingers = 3, direction = way, action = function() hl.dispatch(hl.dsp.window.move({ direction = way })) end })
end

-- By a tenth of its size.
local function grow(x, y)
    return function()
        local win = hl.get_active_window()
        if win and win.size then
            hl.dispatch(hl.dsp.window.resize({ x = win.size.x * x / 10, y = win.size.y * y / 10, relative = true }))
        end
    end
end
bind({ "SUPER + Minus", "SUPER + ALT + Left" }, grow(-1, 0), again)
bind({ "SUPER + Equal", "SUPER + ALT + Right" }, grow(1, 0), again)
bind({ "SUPER + SHIFT + Minus", "SUPER + ALT + Up" }, grow(0, -1), again)
bind({ "SUPER + SHIFT + Equal", "SUPER + ALT + Down" }, grow(0, 1), again)

bind({ "SUPER + Z", "SUPER + mouse:272" }, hl.dsp.window.drag(), { mouse = true })
bind({ "SUPER + X", "SUPER + mouse:273" }, hl.dsp.window.resize(), { mouse = true })
bind("SUPER + Q", hl.dsp.window.close())
bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + ALT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
bind("SUPER + P", hl.dsp.window.pin())
bind("CTRL + SUPER + Backslash", hl.dsp.window.center())

-- The size of the screen as windows count it, which is what is left after its scale.
local function room(win)
    local screen = win and win.monitor or hl.get_active_monitor()
    return screen, screen.width / screen.scale, screen.height / screen.scale
end
-- One that filled the screen gets smaller when it floats, so that there are edges to pull at.
bind("SUPER + ALT + Space", function()
    hl.dispatch(hl.dsp.window.float())
    local win = hl.get_active_window()
    if win and win.floating then
        local _, w, h = room(win)
        if win.size.x > w * 0.8 or win.size.y > h * 0.8 then
            hl.dispatch(hl.dsp.window.resize({ x = math.floor(math.min(win.size.x, w * 0.6)), y = math.floor(math.min(win.size.y, h * 0.65)) }))
            hl.dispatch(hl.dsp.window.center())
        end
    end
end)
bind("CTRL + SUPER + ALT + Backslash", function()
    local _, w, h = room(hl.get_active_window())
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(w * 0.55), y = math.floor(h * 0.7) }))
    hl.dispatch(hl.dsp.window.center())
end)
-- Into the corner, small and over everything.
bind("SUPER + ALT + Backslash", function()
    local win = hl.get_active_window()
    if not win then
        return
    end
    local screen, w, h = room(win)
    local size = h / 4 / win.size.y
    local x, y = math.floor(math.max(200, win.size.x * size)), math.floor(math.max(150, win.size.y * size))
    local edge = math.min(w, h) * 0.03
    hl.dispatch(hl.dsp.window.float({ action = "on", window = win }))
    hl.dispatch(hl.dsp.window.resize({ x = x, y = y, window = win }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(screen.x + w - x - edge), y = math.floor(screen.y + h - y - edge), relative = false, window = win }))
    hl.dispatch(hl.dsp.window.pin({ action = "on", window = win }))
end)

---- Windows that share a place, with tabs

bind("SUPER + Comma", hl.dsp.group.toggle())
bind("SUPER + SHIFT + Comma", hl.dsp.group.lock())
bind("SUPER + U", hl.dsp.window.move({ out_of_group = true }))
bind("CTRL + ALT + TAB", hl.dsp.group.next(), again)
bind("CTRL + SHIFT + ALT + TAB", hl.dsp.group.prev(), again)
hl.config({
    group = {
        groupbar = {
            font_family = "JetBrainsMono Nerd Font",
            font_size = 15,
            height = 25,
            indicator_height = 0,
            gradients = true,
            gradient_round_only_edges = false,
            gradient_rounding = 8,
            gaps_in = 3,
            gaps_out = 3,
        },
    },
})
