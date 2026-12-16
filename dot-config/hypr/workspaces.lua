Default_workspaces = {}
Workspace_rules = {}

function Unused_workspace()
    for workspaceNum = #Workspace_rules + 1, 10 do
        if not hl.get_workspace(tostring(workspaceNum)) then
            return tostring(workspaceNum)
        end
    end
end

function Reset_workspace_rules()
    for _, rule in ipairs(Workspace_rules) do
        rule:set_enabled(false)
    end
    Workspace_rules = {}
    Default_workspaces = {}
end

function Apply_workspace_rules(monitors)
    for _, monitor in ipairs(monitors) do
        if monitor ~= "" then
            local workspace = tostring(#Workspace_rules + 1)
            Default_workspaces[monitor] = workspace
            table.insert(Workspace_rules, hl.workspace_rule({
                workspace = workspace,
                monitor = monitor,
                default = true,
            }))

            -- Don't disturb an already-correct workspace, or create a new one.
            local existing = hl.get_workspace(workspace)
            local current_monitor = existing and existing.monitor
            if existing and (not current_monitor or current_monitor.name ~= monitor) then
                hl.dispatch(hl.dsp.workspace.move({ workspace = workspace, monitor = monitor }))
            end
        end
    end
end

function Move_to_workspace(workspace)
    local w = hl.get_active_window()

    if not w then
        return
    end

    if w.floating then
        hl.dispatch(hl.dsp.window.move({
            workspace = workspace
        }))
        return
    end

    local width = w.layout.column.width
    hl.dispatch(hl.dsp.window.move({
        workspace = workspace
    }))
    hl.dispatch(
        hl.dsp.layout("colresize " .. width)
    )
end
