#!/system/bin/sh
# Runs at late_start: applies the saved SIM mode, starts the web panel, then the saved network mode.
MODDIR=${0%/*}
. "$MODDIR/common.sh"

[ -f "$DATA/sim" ] || echo psim > "$DATA/sim"   # default: physical SIM only

# The SIM mode the radio stack was started with on this boot (the panel compares against it).
getprop persist.radio.multisim.config > "$RUN/active"

# Web panel (LAN only, see httpd.conf). httpd runs in the background by itself.
$BB httpd -p "$PORT" -h "$MODDIR/www" -c "$MODDIR/httpd.conf"

until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 2; done

# SIM mode: the radio stack reads it at start, so a change needs one reboot.
want=$(sim_prop "$(sim_mode)")
if [ "$(getprop persist.radio.multisim.config)" != "$want" ]; then
    setprop persist.radio.multisim.config "$want"
    # one automatic reboot at most per mode, so a prop that does not stick cannot loop
    if [ ! -f "$DATA/.rebooted_$want" ]; then
        touch "$DATA/.rebooted_$want"
        sleep 5
        reboot
        exit 0
    fi
fi
rm -f "$DATA"/.rebooted_* 2>/dev/null

# Background keeper, every 5 s:
# - Stock web UI fix: in single-SIM mode gsm.sim.state has one entry, but ZTE's web server
#   (com.zte.web, ElfNetworkManager.isPhysicalCardAbsent) expects two and returns null, which makes
#   its status request fail with HTTP 500 and leaves the 192.168.0.1 UI stuck on the login page.
#   The disabled second slot is reported as ABSENT.
# - Restarts the panel's httpd if it has stopped.
single=false; [ "$(getprop persist.radio.multisim.config)" = ssss ] && single=true
(
    while :; do
        if $single; then
            s=$(getprop gsm.sim.state)
            case $s in *,*) ;; *) setprop gsm.sim.state "${s:-ABSENT},ABSENT" ;; esac
        fi
        $BB netstat -ltn 2>/dev/null | grep -q ":$PORT " || $BB httpd -p "$PORT" -h "$MODDIR/www" -c "$MODDIR/httpd.conf"
        sleep 5
    done
) &

# Network mode: only touched when it is not the stock automatic mode.
m=$(net_mode)
if [ "$m" != auto ]; then
    sleep 30
    apply_net "$m"
fi
