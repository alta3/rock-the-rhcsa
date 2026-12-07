#!/bin/bash
# bootloader_timeout_check.sh (RHCSA practice)
# The GRUB menu timeout must be 8 seconds, set in /etc/default/grub AND
# written into the generated /boot/grub2/grub.cfg (grub2-mkconfig).
# 8 is used because it differs from the image defaults (5 on stock RHEL,
# 25 on the Alta3 lab VMs), so an untouched system never passes.
# Read-only: changes nothing.

WANT=8
CFG=/boot/grub2/grub.cfg

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

# Read the value the way grub2-mkconfig does: by sourcing the file as shell.
# That handles quotes, spaces, comments and repeated lines (the last one wins).
setting=$(sudo bash -c '. /etc/default/grub >/dev/null 2>&1; printf %s "$GRUB_TIMEOUT"')
[ "$setting" = "$WANT" ] || fail "GRUB_TIMEOUT in /etc/default/grub is '${setting:-unset}', not $WANT."

sudo test -f "$CFG" || fail "$CFG not found."

# Only the 00_header section carries GRUB_TIMEOUT; later sections
# (menu auto-hide) have their own fixed timeouts.
header_timeouts=$(sudo awk '/BEGIN \/etc\/grub.d\/00_header/,/END \/etc\/grub.d\/00_header/' "$CFG" \
    | grep -oE 'set timeout=[0-9]+' | sort -u)
if [ "$header_timeouts" != "set timeout=$WANT" ]; then
    if echo "$header_timeouts" | grep -qx "set timeout=$WANT"; then
        fail "$CFG sets the timeout to $WANT and then overrides it ($(echo $header_timeouts | tr '\n' ' ')). Check GRUB_TIMEOUT_STYLE in /etc/default/grub: a hidden menu doesn't wait $WANT seconds."
    fi
    fail "/etc/default/grub is right, but $CFG doesn't match. Did you regenerate it with grub2-mkconfig?"
fi

pass
