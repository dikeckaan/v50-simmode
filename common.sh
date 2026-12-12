#!/system/bin/sh
# Shared helpers for service.sh, action.sh and the web API.
BB=/data/adb/magisk/busybox
DATA=/data/adb/v50_simmode          # saved choices survive module updates
RUN=/dev/v50_simmode                # tmpfs: cleared on every boot
AT_TTY=/dev/stty_nr10               # a modem AT channel the Android RIL does not use
PORT=8899

mkdir -p "$DATA" "$RUN" 2>/dev/null

# saved SIM mode: psim (physical SIM only, default) or dual (physical + built-in cards)
sim_mode() { m=$(cat "$DATA/sim" 2>/dev/null); case $m in dual) echo dual ;; *) echo psim ;; esac; }
sim_prop() { case $1 in dual) echo dsds ;; *) echo ssss ;; esac; }

# saved network mode: auto, nsa, lte or sa
net_mode() { m=$(cat "$DATA/net" 2>/dev/null); case $m in nsa|lte|sa) echo "$m" ;; *) echo auto ;; esac; }
net_code() { case $1 in nsa) echo 131 ;; lte) echo 3 ;; sa) echo 128 ;; *) echo 134 ;; esac; }

# at CMD [SECONDS]: one AT command on the modem, reply lines without CR/blank lines. One caller at a time.
at() {
    (
        $BB flock 9 || exit 1
        $BB stty -F "$AT_TTY" raw -echo 2>/dev/null
        ( $BB sleep 0.2; printf '%s\r' "$1" ) > "$AT_TTY" &
        # read until the final result code (OK / ERROR), at most SECONDS
        $BB timeout "${2:-3}" sh -c '
            cr=$(printf "\r")
            while IFS= read -r l; do
                l=${l%"$cr"}; [ -n "$l" ] || continue
                echo "$l"
                case $l in OK|ERROR|"+CME ERROR"*|"+CMS ERROR"*) exit 0 ;; esac
            done' < "$AT_TTY"
    ) 9>"$RUN/at.lock" 2>/dev/null
}

# Android's allowed network types for the SIM (binary NetworkTypeBitMask).
MASK_ALL=11011101001110000111       # 2G/3G/4G/LTE-CA/NR: Android's normal setting
MASK_LTE=1000001000000000000        # LTE + LTE-CA

# apply_net MODE: the network mode, live. The Android RIL pushes its own mode when the radio comes on, so the
# modem's mode is set while the radio is off; 4G only is also set in Android, which then keeps NR off by itself.
apply_net() {
    case $1 in lte) mask=$MASK_LTE ;; *) mask=$MASK_ALL ;; esac
    cmd phone set-allowed-network-types-for-users -s 0 "$mask" >/dev/null 2>&1
    $BB sleep 2
    at "AT+CFUN=4" 4 >/dev/null
    $BB sleep 2
    at "AT+SPTESTMODE=$(net_code "$1"),134,0" >/dev/null
    at "AT+CFUN=1" 4 >/dev/null
}
