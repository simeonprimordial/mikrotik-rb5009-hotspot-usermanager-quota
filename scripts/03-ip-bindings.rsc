# 03 - Hotspot IP bindings for devices that need access without login (RouterOS v7)
# Replace every placeholder MAC with the MAC address shown by the router in
# IP > Hotspot > Hosts or IP > DHCP Server > Leases.
# Address and To Address are intentionally omitted (left blank).
#
# Bypass is per network adapter: a second adapter (for example Wi-Fi, a USB
# adapter, or a replaced network card) needs its own binding.
# Bypassed devices have no login and no data cap. Everything behind a bypassed
# router is also uncapped.

# Office PC 1
/ip/hotspot/ip-binding/add mac-address=AA:BB:CC:DD:EE:01 type=bypassed server=all comment="Office PC 1"

# Office PC 2
/ip/hotspot/ip-binding/add mac-address=AA:BB:CC:DD:EE:02 type=bypassed server=all comment="Office PC 2"

# Netgear FVS318N router.
# Use its WAN MAC if the cable from the RB5009 goes into the Netgear WAN port.
# Use its LAN MAC if the cable goes into a Netgear LAN port.
/ip/hotspot/ip-binding/add mac-address=AA:BB:CC:DD:EE:03 type=bypassed server=all comment="Netgear FVS318N"

# Example for an additional adapter on an existing PC (uncomment if needed):
# /ip/hotspot/ip-binding/add mac-address=AA:BB:CC:DD:EE:04 type=bypassed server=all comment="Office PC 1 second adapter"

# Verify the bindings. Reconnect the devices if an old Hotspot host entry remains.
/ip/hotspot/ip-binding/print
