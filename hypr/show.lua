-- Brings a workspace to the screen in use: koyuki_show(4), or koyuki_show("+1") from the one there.
-- If another screen shows it, the two swap. An empty one is not worth that: then what is here would
-- jump over to the other screen for nothing, so that one gets another empty workspace instead.
local function focus(id)
    hl.dispatch(hl.dsp.focus({ workspace = id, on_current_monitor = true }))
end

-- The screen that shows it, if that is not the one in use.
function koyuki_elsewhere(id)
    local here = hl.get_active_monitor()
    for _, screen in ipairs(hl.get_monitors() or {}) do
        local shown = screen.active_workspace
        if here and screen.id ~= here.id and shown and shown.id == id then
            return shown
        end
    end
end

function koyuki_show(wanted)
    local now = hl.get_active_workspace()
    if type(wanted) == "string" then
        if not now or not now.id or now.id < 1 then
            return focus(wanted)
        end
        local step = tonumber(wanted)
        wanted = math.max(1, now.id + step)
        -- One after another, past what the other screen shows, as four fingers do.
        while math.abs(step) == 1 and koyuki_elsewhere(wanted) do
            wanted = wanted + step
        end
        if wanted < 1 then
            return
        end
    end
    local there = koyuki_elsewhere(wanted)
    if there and there.windows == 0 and now and now.windows > 0 then
        local taken = {}
        for _, space in ipairs(hl.get_workspaces() or {}) do
            if space.id and (space.windows > 0 or space.visible) then
                taken[space.id] = true
            end
        end
        local free = 1
        while taken[free] do
            free = free + 1
        end
        focus(free) -- for a moment here, so that this is what the other screen gets
    end
    focus(wanted)
end

-- Four fingers sideways only find the workspaces that belong to the screen in use. So those that no
-- screen shows come along to it, once the pointer has stayed there for a moment.
local waiting = false
hl.on("monitor.focused", function()
    if waiting then
        return
    end
    waiting = true
    hl.timer(function()
        waiting = false
        local here = hl.get_active_monitor()
        for _, space in ipairs(here and hl.get_workspaces() or {}) do
            if space.id and space.id > 0 and not space.visible and space.monitor and space.monitor.id ~= here.id then
                hl.dispatch(hl.dsp.workspace.move({ workspace = space.id, monitor = here.name }))
            end
        end
    end, { timeout = 250, type = "oneshot" })
end)
