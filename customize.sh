# Magisk install hook
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
set_perm "$MODPATH/www/cgi-bin/api" 0 0 0755
mkdir -p /data/adb/v50_simmode
[ -f /data/adb/v50_simmode/sim ] || echo psim > /data/adb/v50_simmode/sim
ui_print "- Panel: http://192.168.0.1:8899  (after reboot)"
ui_print "- Default SIM mode: physical SIM only"
