#!/system/bin/sh
# Magisk "Action" button: show the current modes and the panel address.
MODDIR=${0%/*}
. "$MODDIR/common.sh"
echo "Panel: http://192.168.0.1:$PORT"
echo "SIM mode: $(sim_mode) (radio started as $(cat "$RUN/active" 2>/dev/null))"
echo "Network mode: $(net_mode)"
echo "SIM: $(getprop gsm.sim.state)  Operator: $(getprop gsm.operator.alpha)  RAT: $(getprop gsm.network.type)"
