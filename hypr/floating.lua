-- Windows that open floating, or side by side again. The shell loads this, with
-- koyuki_floating as its settings have it.
local on = koyuki_floating == true
local before = koyuki_was_floating
koyuki_was_floating = on

koyuki_float_rule = koyuki_float_rule or hl.window_rule({ name = "koyuki-floating", match = { class = ".*" }, float = true })
koyuki_float_rule:set_enabled(on)

-- Without tiles, windows are sized with the pointer, so their edges can be held.
if on or before then
    hl.config({ general = { resize_on_border = on } })
end

-- What floated already is left alone, both ways.
koyuki_loose = koyuki_loose or {}
local function stays(win)
    if win.class == "org.quickshell" or win.pinned or koyuki_loose[win.address] then
        return true
    end
    for _, tag in ipairs(win.tags or {}) do
        if ({ loose = 1, dialog = 1, large = 1, small = 1, menu = 1 })[tag:gsub("%*$", "")] then
            return true
        end
    end
    return false
end

-- The part of the screen that windows can use, below the bar.
local function room(win)
    local screen = win.monitor or hl.get_active_monitor()
    return screen.x, screen.y + 50, screen.width / screen.scale, screen.height / screen.scale - 60
end

if before ~= nil and before ~= on then
    local windows = hl.get_windows() or {}
    local active = hl.get_active_window()
    if on then
        koyuki_loose = {}
        local step = 0
        for _, win in ipairs(windows) do
            if win.floating then
                koyuki_loose[win.address] = true
            else
                local x, y, w, h = room(win)
                hl.dispatch(hl.dsp.window.float({ action = "on", window = win }))
                hl.dispatch(hl.dsp.window.resize({ x = math.floor(w * 0.55), y = math.floor(h * 0.6), window = win }))
                hl.dispatch(hl.dsp.window.move({ x = math.floor(x + w * 0.1 + step * 40), y = math.floor(y + h * 0.08 + step * 40), relative = false, window = win }))
                step = (step + 1) % 6
            end
        end
    else
        for _, win in ipairs(windows) do
            if win.floating and not stays(win) then
                hl.dispatch(hl.dsp.window.float({ action = "off", window = win }))
            end
        end
    end
    -- The one in use, often the settings, stays in front.
    if active then
        local still = hl.get_config("cursor.no_warps")
        hl.config({ cursor = { no_warps = true } }) -- the pointer is on a button
        hl.dispatch(hl.dsp.focus({ window = active }))
        hl.config({ cursor = { no_warps = still } })
        hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = active }))
    end
end

-- A new window goes a little beside one that is in the very same place.
if not koyuki_beside then
    koyuki_beside = true
    hl.on("window.open", function(new)
        if not koyuki_was_floating or not new.floating or stays(new) then
            return
        end
        local x, y = new.at.x, new.at.y
        for _ = 1, 8 do
            local taken = false
            for _, win in ipairs(hl.get_windows() or {}) do
                if win.address ~= new.address and win.workspace and new.workspace and win.workspace.id == new.workspace.id
                    and math.abs(win.at.x - x) < 20 and math.abs(win.at.y - y) < 20 then
                    taken = true
                end
            end
            if not taken then
                break
            end
            x, y = x + 40, y + 40
        end
        if x ~= new.at.x then
            hl.dispatch(hl.dsp.window.move({ x = math.floor(x), y = math.floor(y), relative = false, window = new }))
        end
    end)
end
