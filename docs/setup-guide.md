# Setup guide

These are the WinBox steps in the order the office was deployed. The router started from its factory default configuration. Menu names can differ slightly between WinBox 3 and WinBox 4.

The steps below offer a script alternative where one exists. Use either the WinBox steps or the matching script, not both.

## 1. Connect and record the existing network

1. Record the old office network: subnet, gateway, static IP devices and file shares. Here the old subnet was `192.168.8.0/24`.
2. Connect the Starlink router to `ether1`. Connect the office switch and access points to any of `ether2`–`ether8` or `sfp-sfpplus1`.
3. Connect a laptop to a LAN port. In WinBox, open **Neighbors** and connect by clicking the router's **MAC address**.
4. Check **System → Resources** for the RouterOS version and architecture, and **System → License** for the license level. This router ran 7.24.5 arm64 with License Level 5.
5. If the router already had a configuration, save a backup before changing it (see [operations](operations.md#backups-and-restore)).

## 2. Create an administrator account

1. Open **System → Users → +**.
2. Create your own administrator, for example `site-admin`, in the **full** group with a strong, unique password.
3. Open a second WinBox session with that account to confirm it works.
4. Disable the default `admin` account now or at final handover ([security hardening](security-hardening.md)).

## 3. Check WAN, bridge, NAT and DNS

1. Open **IP → DHCP Client**. There should be one client, on `ether1`, with status **bound** and an address from the Starlink network `192.168.1.0/24`. If missing, add one with interface `ether1`, **Add Default Route** set to `yes`, and **Use Peer DNS** enabled.
2. Remove any DHCP client on `bridge`. Only the WAN should receive an address from upstream.
3. Open **Bridge → Ports**. Confirm `ether2`–`ether8` and `sfp-sfpplus1` belong to `bridge`, and that `ether1` does not.
4. Open **IP → Addresses**. The LAN began at the factory address `192.168.88.1/24` on `bridge`.
5. Open **IP → Firewall → NAT**. Confirm there is a `srcnat` rule with action **masquerade** for `ether1` or the WAN interface list. Add one if it is missing.
6. Open **IP → DNS** and confirm **Allow Remote Requests** is enabled so LAN clients can use the router for DNS. Keep the default firewall so the WAN cannot use the router as an open resolver.
7. In **New Terminal**, check connectivity:
   ```routeros
   /ping 1.1.1.1 count=3
   /ping mikrotik.com count=3
   ```

## 4. Set the clock and NTP

Scheduled quota resets depend on the router having the correct time.

1. Open **System → Clock**. Disable automatic time zone detection if it is overriding the setting, and set **Time Zone Name** to `Africa/Lagos`.
2. Open **System → NTP Client**. Enable it, set **Mode** to `unicast`, and add `0.africa.pool.ntp.org` and `1.africa.pool.ntp.org`.
3. Confirm the client status becomes **synchronized** and the clock shows local time (UTC+1).

```routeros
/system/clock/set time-zone-autodetect=no time-zone-name=Africa/Lagos
/system/ntp/client/set enabled=yes mode=unicast servers=0.africa.pool.ntp.org,1.africa.pool.ntp.org
/system/ntp/client/print
/system/clock/print
```

## 5. Install User Manager

1. From MikroTik's download page, download the **Extra packages** archive for the exact RouterOS version and architecture. Extract `user-manager-7.24.5.npk` for this deployment.
2. Drag the `.npk` file into **WinBox → Files**.
3. Reboot from **System → Reboot** and reconnect.
4. Open **System → Packages** and confirm `user-manager` is installed with the same version as `routeros`. The **User Manager** menu should now appear.

An extra package whose version differs is skipped. See [troubleshooting](troubleshooting.md#package-version-mismatch).

## 6. Allow and create the Hotspot

1. Run `/system/device-mode/print`. If `hotspot` is `no`, enable it:
   ```routeros
   /system/device-mode/update hotspot=yes
   ```
   Confirm within the time allowed by unplugging and restoring power (or pressing the device's reset/mode button briefly). A normal software reboot does not confirm this change.
2. Open **IP → Hotspot → Servers** and click **Hotspot Setup**.
3. Step through the wizard:
   - **HotSpot Interface:** `bridge`
   - **Local Address of Network:** keep the current LAN address
   - **Address Pool:** use the LAN DHCP range
   - **Certificate:** none, unless you have a valid certificate
   - **SMTP Server:** leave unset
   - **DNS Servers:** keep working DNS servers
   - **DNS Name:** a dotted name such as `office.wifi`. Avoid a bare single word and avoid `.local`, which devices use for multicast DNS.
   - **Local user:** if the wizard requires one, create a temporary user with a unique password and remove it after testing. Production users are stored in User Manager.
4. Open **IP → Hotspot → Servers** and confirm the server has no **I** (invalid) flag.
5. Open **IP → DHCP Server**. Confirm there is only one DHCP server on `bridge`. The wizard can create an additional pool, such as `hs-pool-1`; note which pool the DHCP server and the Hotspot use.
6. Open **IP → DHCP Server → DHCP**, edit the server and set **Lease Time** to `12:00:00` or `1d 00:00:00`.

## 7. Disable FastTrack

1. Open **IP → Firewall → Filter Rules**.
2. Select `defconf: fasttrack-connection` (action **fasttrack-connection**) and click **Disable**.
3. Leave the adjacent rule that accepts established and related connections enabled.

## 8. Connect the Hotspot to User Manager

Script alternative for steps 8–10: [scripts/01-usermanager-quotas.rsc](../scripts/01-usermanager-quotas.rsc).

1. Open **User Manager**, open its settings, enable **Enabled** and **Use Profiles**, and apply.
2. Open **User Manager → Routers → +**:
   - **Name:** `rb5009-local`
   - **Address:** `127.0.0.1`
   - **Shared Secret:** `<RADIUS_SECRET>` (a long random secret)
   - **CoA Port:** `3799`
3. Open **RADIUS → +**:
   - **Service:** `hotspot` only
   - **Address:** `127.0.0.1`
   - **Secret:** the same `<RADIUS_SECRET>`
4. In the **RADIUS** window, click **Incoming**. Enable **Accept** and set **Port** to `3799`. This lets User Manager disconnect users who reach their limit.
5. Open **IP → Firewall → Filter Rules → +** and add an input rule: chain `input`, protocol `udp`, destination port `3799`, source address `127.0.0.1`, action `accept`. Move it above the input drop rules.
6. Open **IP → Hotspot → Server Profiles → hsprof1**:
   - **General:** Hotspot Address = the LAN address; DNS Name = your portal name.
   - **Login:** select only **Cookie** and **HTTP CHAP**.
   - **RADIUS:** enable **Use RADIUS** and **Accounting**, and set **Interim Update** to `00:01:00`.

## 9. Create limitations and profiles

1. Open **User Manager → Limitations → +** and create:

   | Name | Transfer Limit | Reset Counters Interval | Reset Counters Start Time |
   | --- | --- | --- | --- |
   | `limit-2.5gb-weekly` | `2684354560` | weekly | Optional; sets the day and time of the weekly reset |
   | `limit-15gb-monthly` | `16106127360` | monthly | `2027-01-01 00:00:00` |
   | `limit-test-50mb` | `52428800` | disabled | — |

   The transfer limit adds download and upload together. Leave download, upload and rate limits unset for this design.

2. Open **User Manager → Profiles → +** and create `staff-2.5gb-weekly`, `vip-15gb-monthly` and `test-50mb`. Set **Validity** to `unlimited` and **Starts When** to `assigned` for each.
3. Open **User Manager → Profile Limitations → +** and link each profile to its limitation:
   - `staff-2.5gb-weekly` → `limit-2.5gb-weekly`
   - `vip-15gb-monthly` → `limit-15gb-monthly`
   - `test-50mb` → `limit-test-50mb`

   Keep the default days and times so the link covers the whole week. A profile without an active limitation link does not give users the intended quota.

## 10. Test with a small quota

1. Open **User Manager → Users → +**. Create `testuser` with a unique password and **Shared Users** = 1.
2. Open **User Manager → User Profiles → +**. Assign `test-50mb` to `testuser`.
3. Connect a phone or laptop to the LAN and open a plain HTTP page. The portal should appear.
4. Log in as `testuser`. Check **IP → Hotspot → Active** and **User Manager → Sessions**.
5. Download data until the 50 MB limit is reached. Confirm the session disconnects and a new login is refused.

## 11. Create the staff and VIP users

Script alternative: [scripts/02-create-users.rsc](../scripts/02-create-users.rsc).

1. For each user, open **User Manager → Users → +**.
2. Enter the username (`crew01`–`crew26`, `vip01`, `vip02`) and a unique password.
3. Set **Shared Users** to **1** for staff and **2** for VIP users.
4. In **User Manager → User Profiles → +**, assign `staff-2.5gb-weekly` or `vip-15gb-monthly`.
5. Check that all 28 users have a profile.

Each device uses one User Manager session. This plan allows at most 30 simultaneous sessions, under the Level 5 limit of 50. If an administrator raises shared-user values broadly, the 50-session ceiling can be reached even though the Hotspot itself allows 500 users.

## 12. Add bypass bindings

Script alternative: [scripts/03-ip-bindings.rsc](../scripts/03-ip-bindings.rsc).

1. Read each device's MAC address from **IP → Hotspot → Hosts** or **IP → DHCP Server → Leases**.
2. Open **IP → Hotspot → IP Bindings → +**.
3. Enter the **MAC Address**, set **Type** to `bypassed`, and leave **Address** and **To Address** blank.
4. Add a descriptive comment. This site has two office PCs and a Netgear FVS318N router.
5. Reconnect each device and confirm it reaches the internet without logging in.

For the Netgear, use the MAC of the interface that faces the RB5009: the WAN MAC if cabled through its WAN port, or the LAN MAC if cabled through a LAN port.

## 13. Move the LAN to the existing office subnet

The LAN was initially `192.168.88.1/24`. It was later changed to `192.168.8.1/24` so existing PCs with manual addresses and the shared files would work again.

Script alternative: [scripts/04-change-lan-subnet.rsc](../scripts/04-change-lan-subnet.rsc).

1. Save and download a backup.
2. Disconnect the old router if it uses `192.168.8.1`.
3. Connect in WinBox by **MAC address**. If **Safe Mode** is on, remember that losing the session rolls back the changes made in that session.
4. Open **IP → Addresses** and change the bridge address to `192.168.8.1/24`, network `192.168.8.0`.
5. Open **IP → Pool** and change `default-dhcp`, plus any pool used by the Hotspot or DHCP server, to `192.168.8.10-192.168.8.199`.
6. Open **IP → DHCP Server → Networks** and change the network to `192.168.8.0/24`, with gateway and DNS server `192.168.8.1`.
7. Open **IP → Hotspot → Server Profiles → hsprof1** and set **Hotspot Address** to `192.168.8.1`.
8. Update any static DHCP leases that still point to the old subnet.
9. Reconnect client devices so they renew their leases.
10. Verify:
    ```routeros
    /ip/address/print
    /ip/pool/print
    /ip/dhcp-server/network/print
    /ip/hotspot/print
    /ip/hotspot/profile/print
    ```
11. Test a staff login, a bypassed PC and the shared folder at `\\192.168.8.203\COMMON`.

## 14. Secure the router and hand over

1. Complete [security hardening](security-hardening.md), including removing the test user, profile and limitation.
2. Create a final backup with all three files: binary backup, text export and User Manager database.
3. Download the files from **WinBox → Files** and store them securely.
4. Give each staff member their own login details privately.
