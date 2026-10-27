#!/bin/sh
# Retired: Unswitch now writes its hooks into Claude Code's settings
# (`unswitch connect`), which reach sessions already running. Sessions that
# still hold this plugin call this script until they restart; it does nothing,
# so their events are not recorded twice. Delete plugin/ once none is left.
exit 0
