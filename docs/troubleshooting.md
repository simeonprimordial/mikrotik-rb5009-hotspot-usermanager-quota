# Troubleshooting

## Issues encountered and fixes

### 1. Hotspot server showed as invalid

**Symptom:** In **IP → Hotspot**, the server had the **I** (invalid) flag. The terminal reported that Hotspot was inactivated because it was not allowed by device mode.

**Cause:** RouterOS 7 device mode had Hotspot disabled.

**Fix:**

```routeros
/system/device-mode/print
/system/device-mode/update hotspot=yes
```

Confirm the change by power-cycling the router before the confirmation timeout expires. Unplug and reconnect the power; a regular reboot cancels the request. After the router starts, check that `hotspot` is `yes` and that the Hotspot server no longer shows **I**.

### 2. Stray DHCP client on the LAN bridge

**Symptom:** The router had an extra dynamic IP address and an extra default route.

**Cause:** A DHCP client was enabled on `bridge`, the LAN interface, in addition to the WAN client on `ether1`.

**Fix:** Open **IP → DHCP Client**, identify the client whose interface is `bridge`, and remove it. Leave the `ether1` client in place. Then check **IP → Addresses** and **IP → Routes** to confirm the extra address and default route are gone.

```routeros
/ip/dhcp-client/print
/ip/dhcp-client/remove [find where interface=bridge]
/ip/route/print where dst-address=0.0.0.0/0
```

### 3. FastTrack could skip Hotspot accounting

**Symptom:** The default firewall rule `defconf: fasttrack-connection` was enabled.

**Cause:** FastTrack sends established connections through a faster forwarding path, which can bypass Hotspot accounting and make quotas inaccurate.

**Fix:** Disable the rule and confirm usage increases during a test download.

```routeros
/ip/firewall/filter/disable [find where comment="defconf: fasttrack-connection"]
/ip/firewall/filter/print where action=fasttrack-connection
```

Clear existing tracked connections or reconnect clients if older fast-tracked connections remain.

### 4. Users on ether2–ether8 were not prompted to log in

**Symptom:** Devices connected through the LAN ports did not see the Hotspot login page.

**Cause:** The Hotspot was inactive because of device mode (issue 1).

**Fix:** Enabling Hotspot in device mode and power-cycling the router fixed this as well. If a device still does not show the portal, check that it is not in the bypass list, and open `http://office.wifi` (replace with your portal name) or any plain HTTP page.

### 5. Bypassed PC had an address from the old subnet

**Symptom:** A PC with a bypass binding could not reach the internet. It had a manual address in `192.168.8.x` from the previous router, while the new router was on `192.168.88.1/24`.

**Fix:** First, the PC was changed to obtain its address automatically by DHCP. Later, the RB5009 LAN was moved to `192.168.8.1/24` to match the office's legacy subnet, so other static devices and the file share kept working. The DHCP pool was set to `192.168.8.10-192.168.8.199`, leaving addresses from `.200` upward for manual configuration. See [step 13 of the setup guide](setup-guide.md#13-move-the-lan-to-the-existing-office-subnet).

A bypass binding does not correct a wrong IP address. If a bypassed device still has no internet, run `ipconfig /all` on Windows and check its address, subnet mask, gateway and DNS.

### 6. Windows shared folder was unreachable

**Symptom:** After the network change, other computers could not open the shared folder on the Windows 7 file server PC. That PC uses the manual address `192.168.8.203`, which is outside the DHCP pool and therefore cannot conflict with a DHCP lease.

**Cause:** Windows treated the changed network as new and marked it **Public**, which blocks discovery and file sharing. In addition, newer Windows 11 versions block guest (passwordless) SMB access.

**Fix on the Windows 7 file server PC:**

1. Open **Control Panel → Network and Sharing Center**, click the network type and change **Public network** to **Work network**.
2. Open **Change advanced sharing settings**. Under **Home or Work**, turn on **Network discovery** and **File and printer sharing**.
3. Open **Windows Firewall → Allow a program or feature through Windows Firewall** and allow **File and Printer Sharing** for the private profile. Check any third-party antivirus firewall as well.
4. Confirm the folder is shared under **Properties → Sharing**. Prefer granting the share and **Security** permissions to a dedicated account rather than to Everyone.
5. Create a dedicated standard local user for the share and give it a password: **Control Panel → User Accounts → Manage another account → Create a new account**. Keep **Password protected sharing** turned on.

**Fix on Windows 11 and other client PCs:**

1. Open **Settings → Network & internet → Ethernet** (or Wi-Fi) and set **Network profile type** to **Private**.
2. Under **Advanced network settings → Advanced sharing settings**, enable network discovery for private networks.
3. Test with `ping 192.168.8.203`, then open `\\192.168.8.203\COMMON` in File Explorer.
4. Disconnect the old mapped drive. Right-click **This PC → Map network drive**, choose `Z:` and enter `\\192.168.8.203\COMMON`.
5. Select **Reconnect at sign-in** and **Connect using different credentials**. Sign in as `FILESERVER\shareuser`, using the actual computer name and share account, and save the credentials.

Use the same manual address for the file server so mapped drives keep working. Accessing the share by IP also avoids problems with Windows name discovery. Do not enable SMB1 or guest access just to restore the share. Windows 7 no longer receives security updates, so plan to move the shared files to a supported system.

### 7. Checking users who reached their data limit

1. Open **User Manager → Users** and look at the total download and upload for the user.
2. Open **User Manager → Sessions** to see individual sessions. A session ended because of a quota shows terminate cause `um-limits-reached`.
3. Open **Log** to see why a login was refused, for example a reached transfer limit or a wrong password.
4. If a user forgot their password, an administrator can open the user in **User Manager → Users**, or run:
   ```routeros
   /user-manager/user/print proplist=name,password
   ```
   Share the password only with that user. See [operations](operations.md) for more commands.

## Additional checks

### Package version mismatch

User Manager must match RouterOS exactly. During this job, a **7.24.8** package uploaded to a router running **7.24.2** was skipped. Check the installed version, download the matching ARM64 extra package, upload it and reboot.

```routeros
/system/package/print
/file/print
/log/print where topics~"system"
```

### Bypassed PC still asks for a login

Bindings apply to one network adapter's MAC address. If the computer switches to another adapter, or a phone uses a private randomized Wi-Fi address, find the MAC currently shown in **IP → Hotspot → Hosts** and add a separate binding if the device should still bypass the portal. Remove the device's existing entry from **Hosts** or reconnect it to apply a new binding.

### Quota resets happen at the wrong time

Check `/system/clock/print` and `/system/ntp/client/print`. The time zone should be `Africa/Lagos` and NTP should be synchronized. Then check `reset-counters-interval` and `reset-counters-start-time` on the limitation.
