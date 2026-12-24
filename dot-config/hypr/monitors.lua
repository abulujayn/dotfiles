local KOGAN = "desc:KOGAN AUSTRALIA PTY LTD KAMN32RT1SA 0000000000000"
local DELL = "desc:Dell Inc. DELL C2422HE 5W1XYG3"
local RTK = "desc:Invalid Vendor Codename - RTK 0x0000 0x01010101"
local LAPTOP = "eDP-1"
local last_topology
local restore_pending = false
local hotplug_pending = false
local rtk_sleeping = false

local function monitor_name(selector)
    local monitor = hl.get_monitor(selector)
    return monitor and monitor.name or ""
end

local function configure_rtk()
    hl.monitor({
        output = RTK,
        disabled = false,
        mode = "2560x1600@144.00Hz",
        position = Display_profile == "home-office" and "4096x1190" or "0x-960",
        scale = 1.67,
        cm = "srgb",
    })
end

local function other_displays_asleep()
    local asleep = false
    for _, monitor in ipairs(hl.get_monitors()) do
        if monitor.enabled and "desc:" .. monitor.description ~= RTK then
            if monitor.dpms_status then
                return false
            end
            asleep = true
        end
    end
    return asleep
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

        configure_rtk()

        hl.monitor({
            output = KOGAN,
            position = "3456x-250",
            scale = 1,
            cm = "srgb",
        })
    elseif Display_profile == "dual-monitor" then
        configure_rtk()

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
local timer
local function process_hotplug()
    -- Wait for the other screens to wake before rebuilding the layout.
    if rtk_sleeping then
        if not restore_pending and other_displays_asleep() then
            return
        end
        rtk_sleeping = false
        configure_rtk()
        -- Give Hyprland a turn to enable the output before resolving workspaces.
        restore_pending = true
        return
    end
    timer:set_enabled(false)
    local hotplug = hotplug_pending
    hotplug_pending = false
    setup_monitors()
    if hotplug then
        select_defaults_on_empty_screens()
    end
end

local function schedule_setup()
    -- Create on first use. Hyprland's offline verifier has no running event loop.
    if not timer then
        timer = hl.timer(process_hotplug, { type = "repeat", timeout = 450 })
    else
        timer:set_enabled(false)
        timer:set_enabled(true)
    end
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
hl.on("monitor.removed", function(monitor)
    -- The RTK disconnects on DPMS off. Reapplying DPMS to the new output
    -- triggers another disconnect, so keep it disabled across the reconnect.
    if not rtk_sleeping and "desc:" .. monitor.description == RTK and other_displays_asleep() then
        rtk_sleeping = true
        hl.monitor({ output = RTK, disabled = true })
    end
    schedule_hotplug()
end)
