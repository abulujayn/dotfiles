hl.env("XCURSOR_THEME", "Nordzy-cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_PATH", "$HOME/.local/share/icons:/usr/share/icons")
hl.env("GTK_CSD", "0")
hl.env("GNUPGHOME", "$HOME/.local/share/gnupg")

hl.config({
    general = {
        layout = "scrolling",

        border_size = 1,
        gaps_in = 0,
        gaps_out = 0,
        col = {
            active_border = "rgba(81a1c1ff)"
        },
    },
    scrolling = {
        column_width = 0.5,
        fullscreen_on_one_column = false,
        explicit_column_widths = "0.5, 1.0",
        follow_min_visible = 1.0,
        wrap_focus = false,
        focus_fit_method = true,
    },
    input = {
        touchpad = {
            natural_scroll = true
        }
    },
    animations = {
        enabled = false,
    },
    xwayland = {
      force_zero_scaling = true
    },
})

hl.device({
    name = "elan06b0:00-04f3:3327-touchpad",
    sensitivity = .35
})

require("windows")
require("workspaces")
require("monitors")
require("keybinds")

hl.on("hyprland.start", function()
    -- Leave the power key to Hyprland until the compositor exits.
    hl.exec_cmd([[systemd-inhibit --what=handle-power-key --who=Hyprland --why="Noctalia session menu" waitpid "$PPID"]])
    hl.exec_cmd("noctalia")
end)
