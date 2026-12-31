#!/bin/bash
set -euo pipefail
cd /data
inifile +inifile /data/virtuoso.ini +section HTTPServer +key ServerPort +value "${PORT}"
exec virtuoso-t +configfile /data/virtuoso.ini -f
