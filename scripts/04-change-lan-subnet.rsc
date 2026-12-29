# 04 - Move the LAN from 192.168.88.1/24 to the legacy office subnet 192.168.8.1/24
# Before running:
#   1. Take a backup with 06-backup.rsc.
#   2. Disconnect any old router that uses 192.168.8.1.
#   3. Connect to WinBox by MAC address from the LAN.
#   4. Check /ip/pool/print, /ip/dhcp-server/print and /ip/hotspot/print.
#      The Hotspot wizard may have created an extra pool (for example hs-pool-1).

{
:local lanAddr [/ip/address/find where interface=bridge address="192.168.88.1/24"]
:local lanPool [/ip/pool/find where name="default-dhcp"]
:local dhcpNet [/ip/dhcp-server/network/find where address="192.168.88.0/24"]
:local hsProfile [/ip/hotspot/profile/find where name="hsprof1"]

:if (([:len $lanAddr] != 1) or ([:len $lanPool] != 1) or ([:len $dhcpNet] != 1) or ([:len $hsProfile] != 1)) do={
    :error "Expected default LAN settings were not found. Check the names and addresses before running again."
}
:if ([:len [/ip/dhcp-client/find where interface=bridge]] > 0) do={
    :error "A DHCP client is running on the LAN bridge. Remove it first; only ether1 should have a DHCP client."
}

# Find which pools the DHCP server and the Hotspot actually use.
:local dhcpServers [/ip/dhcp-server/find where interface=bridge]
:local hsServers [/ip/hotspot/find where interface=bridge]
:if (([:len $dhcpServers] != 1) or ([:len $hsServers] != 1)) do={
    :error "Expected one DHCP server and one Hotspot server on bridge."
}
:local dhcpPool [/ip/dhcp-server/get [:pick $dhcpServers 0] address-pool]
:local hsPool [/ip/hotspot/get [:pick $hsServers 0] address-pool]

/ip/address/set $lanAddr address=192.168.8.1/24 network=192.168.8.0

# .10-.199 is 190 addresses. .200 and above remain available for manual IPs,
# such as the Windows file server PC at 192.168.8.203.
/ip/pool/set $lanPool ranges=192.168.8.10-192.168.8.199
/ip/pool/set [find where name=$dhcpPool] ranges=192.168.8.10-192.168.8.199
/ip/pool/set [find where name=$hsPool] ranges=192.168.8.10-192.168.8.199
/ip/dhcp-server/network/set $dhcpNet address=192.168.8.0/24 gateway=192.168.8.1 dns-server=192.168.8.1

# 12 hours to 1 day suits an office.
/ip/dhcp-server/set [find interface=bridge] lease-time=1d

/ip/hotspot/profile/set $hsProfile hotspot-address=192.168.8.1

:put "LAN moved to 192.168.8.1/24. Check static DHCP leases and reconnect clients."
}

# After the change:
# - Update any static leases in /ip/dhcp-server/lease that still use 192.168.88.x.
# - Old dynamic 192.168.88.x leases can be removed in IP > DHCP Server > Leases
#   after the clients reconnect.
# - Renew DHCP on each client (unplug/replug Ethernet or toggle Wi-Fi).
# - Take a new backup.
