noctalia_actions = {}

function noctalia_actions.clipboard(key)
    return function()
        local window = hl.get_active_window()
        if not window then return end
        local mods = (key == "c" or key == "v") and window.class == "kitty" and "CTRL SHIFT" or "CTRL"
        hl.dispatch(hl.dsp.send_shortcut({ mods = mods, key = key }))
    end
end

function noctalia_actions.close_windows()
    for _, window in ipairs(hl.get_windows()) do
        hl.dispatch(hl.dsp.window.close({ window = window }))
    end
    hl.dispatch(hl.dsp.focus({ workspace = "1" }))
end

function noctalia_actions.pop_window()
    local window = hl.get_active_window()
    if not window then return end
    if window.pinned then
        hl.dispatch(hl.dsp.window.pin())
        if window.floating then
            hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
        end
    else
        if not window.floating then
            hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
        end
        hl.dispatch(hl.dsp.window.center())
        hl.dispatch(hl.dsp.window.pin())
    end
end

function noctalia_actions.tiled_fullscreen()
    local window = hl.get_active_window()
    if not window then return end
    local client = window.fullscreen_client == 2 and 0 or 2
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = client }))
end

function noctalia_actions.cycle_windows(forward)
    return function()
        if not forward then
            hl.dispatch(hl.dsp.window.alter_zorder({ mode = "bottom" }))
        end
        hl.dispatch(hl.dsp.window.cycle_next({ next = forward }))
        if forward then
            hl.dispatch(hl.dsp.window.bring_to_top())
        end
    end
end

function noctalia_actions.cycle_layout()
    local workspace = hl.get_active_workspace()
    if not workspace or workspace.special then return end
    local layout = workspace.tiled_layout == "scrolling" and "dwindle" or "scrolling"
    hl.workspace_rule({ workspace = tostring(workspace.id), layout = layout })
    hl.notification.create({ text = ("Workspace %d: %s layout"):format(workspace.id, layout), timeout = 2000 })
end

function noctalia_actions.change_monitor_scale(up)
    return function()
        local monitor = hl.get_active_monitor()
        if not monitor then return end
        local selected
        for _, scale in ipairs({ 1, 1.25, 1.6, 2, 3, 4 }) do
            if monitor.width / scale % 1 == 0 and monitor.height / scale % 1 == 0 then
                if up and scale > monitor.scale then
                    selected = scale
                    break
                elseif not up and scale < monitor.scale then
                    selected = scale
                end
            end
        end
        if not selected then return end
        hl.monitor({
            output = monitor.name,
            mode = ("%dx%d@%s"):format(monitor.width, monitor.height, monitor.refresh_rate),
            position = ("%dx%d"):format(monitor.x, monitor.y),
            scale = selected,
        })
    end
end
