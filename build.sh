#!/bin/sh
# Build the installable Magisk zip: ./build.sh  ->  dist/v50_simmode-<version>.zip
set -e
cd "$(dirname "$0")"
v=$(sed -n 's/^version=//p' module.prop)
mkdir -p dist
out="dist/v50_simmode-$v.zip"
rm -f "$out"
zip -qr "$out" META-INF module.prop customize.sh common.sh service.sh action.sh uninstall.sh httpd.conf www
echo "$out"
