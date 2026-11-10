#!/bin/bash

# Print the first IPv4 address found on tun0, falling back to wg0.
# Prints nothing when neither interface has an address.

for iface in tun0 wg0; do
    ip=$(ip -4 addr show "$iface" 2>/dev/null \
        | grep -oP '(?<=inet\s)\d+(\.\d+){3}' \
        | head -n 1)
    if [ -n "$ip" ]; then
        echo "$ip"
        exit 0
    fi
done
