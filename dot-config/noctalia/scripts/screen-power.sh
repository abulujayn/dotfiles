#!/usr/bin/env bash
set -u

# A quick wake must wait for any in-flight sleep command to finish.
exec 9>"${XDG_RUNTIME_DIR}/noctalia-screen-power.lock"
flock 9 || exit 1

rtk_power() {
    local connector id bus
    # Match the RTK's EDID vendor, product and serial. The I2C bus can change.
    for connector in /sys/class/drm/card*-DP-*; do
        [[ -L "$connector/ddc" && $(<"$connector/status") == connected ]] || continue
        id=$(od -An -tx1 -j8 -N8 "$connector/edid")
        [[ ${id// /} == 4a8b000001010101 ]] || continue
        bus=$(readlink "$connector/ddc")
        timeout 4s ddcutil --bus "${bus##*i2c-}" --noverify setvcp D6 "$1"
        return
    done
}

# Losing video while awake makes the RTK cycle its DisplayPort connection.
# Put the panel in standby first, and restore video before waking it.
case ${1:-} in
    off)
        rtk_power x04
        hyprctl dispatch 'hl.dsp.dpms({action="off"})'
        ;;
    on)
        hyprctl dispatch 'hl.dsp.dpms({action="on"})'
        rtk_power x01
        ;;
    *) exit 2 ;;
esac
