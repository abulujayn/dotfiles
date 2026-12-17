local KOGAN = "desc:KOGAN AUSTRALIA PTY LTD KAMN32RT1SA 0000000000000"
local DELL = "desc:Dell Inc. DELL C2422HE 5W1XYG3"
local RTK = "desc:Invalid Vendor Codename - RTK 0x0000 0x01010101"
local LAPTOP = "eDP-1"
local last_topology
local restore_pending = false
local hotplug_pending = false

local function monitor_name(selector)
    local monitor = hl.get_monitor(selector)
    return monitor and monitor.name or ""
end

local function setup_monitors()
    local kogan, dell, rtk, laptop =
        monitor_name(KOGAN), monitor_name(DELL), monitor_name(RTK), monitor_name(LAPTOP)
    local topology = table.concat({ kogan, dell, rtk, laptop }, "|")

    -- A lock/unlock can leave the same outputs connected but with stale settings.
    if not restore_pending and topology == last_topology then
        return
    end
    restore_pending = false

    if kogan ~= "" then
        Display_profile = "home-office"
    elseif rtk ~= "" then
        Display_profile = "dual-monitor"
    else
        Display_profile = "laptop"
    end

    Reset_workspace_rules()
    if Display_profile == "home-office" then
        hl.monitor({
            output = LAPTOP,
            position = "6016x831",
            scale = 1.25,
            cm = "srgb",
        })

        hl.monitor({
            output = DELL,
            position = "1536x0",
            scale = 1,
            cm = "srgb",
        })

        hl.monitor({
            output = RTK,
            mode = "2560x1600@144.00Hz",
            position = "4096x1190",
            scale = 1.67,
            cm = "srgb",
        })

        hl.monitor({
            output = KOGAN,
            position = "3456x-250",
            scale = 1,
            cm = "srgb",
        })
    elseif Display_profile == "dual-monitor" then
        hl.monitor({
            output = RTK,
            mode = "2560x1600@144.00Hz",
            position = "0x-960",
            scale = 1.67,
            cm = "srgb",
        })

        hl.monitor({
            output = LAPTOP,
            position = "0x0",
            scale = 1.25,
            cm = "srgb",
        })
    else
        hl.monitor({
            output = LAPTOP,
            position = "0x0",
            scale = 1.25,
            cm = "srgb",
        })
    end

    if Display_profile == "home-office" then
        Apply_workspace_rules({ kogan, rtk, dell, laptop })
    elseif Display_profile == "dual-monitor" then
        Apply_workspace_rules({ rtk, laptop })
    end
    last_topology = topology
end

local function select_defaults_on_empty_screens()
    for name, target in pairs(Default_workspaces) do
        local monitor = hl.get_monitor(name)
        local active = monitor and monitor.active_workspace
        if active and active.windows == 0 and tostring(active.id) ~= target
            and not monitor.active_special_workspace then
            monitor:set_workspace(target)
        end
    end
end

setup_monitors()
-- A Hyprland one-shot is destroyed after firing and cannot be rearmed.
-- Keep this timer reusable, but stop it after each debounced event batch.
local timer
timer = hl.timer(function()
    timer:set_enabled(false)
    local hotplug = hotplug_pending
    hotplug_pending = false
    setup_monitors()
    if hotplug then
        select_defaults_on_empty_screens()
    end
end, {
    type = "repeat",
    timeout = 450,
})
timer:set_enabled(false)

local function schedule_setup()
    timer:set_enabled(false)
    timer:set_enabled(true)
end

-- Called by the Noctalia unlock hook; share the hotplug debounce timer.
function Schedule_monitor_restore()
    restore_pending = true
    schedule_setup()
end

local function schedule_hotplug()
    hotplug_pending = true
    schedule_setup()
end

hl.on("monitor.added", schedule_hotplug)
hl.on("monitor.removed", schedule_hotplug)
