#!/system/bin/sh
# Back to the stock dual-SIM setup and the automatic network mode.
setprop persist.radio.multisim.config dsds
rm -rf /data/adb/v50_simmode
