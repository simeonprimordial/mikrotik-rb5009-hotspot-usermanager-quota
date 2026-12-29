# Security hardening

This page lists the handover security work and the recommended follow-up. Back up the router before making changes. [scripts/05-hardening.rsc](../scripts/05-hardening.rsc) covers most of these steps.

## Router accounts

These accounts log in to the router itself. They are separate from the Hotspot users in User Manager.

1. Open **System → Users → +**. Create a personal administrator account in the **full** group with a strong, unique password.
2. Log out and log back in with the new account to confirm it works.
3. Disable the default **admin** account:
   ```routeros
   /user/disable [find where name="admin"]
   ```
4. Create an account for the client in the **read** group, so the client can view status without changing settings. Limit it to the LAN if appropriate:
   ```routeros
   /user/add name=client-viewer group=read address=192.168.8.0/24 password="<CLIENT_VIEWER_PASSWORD>"
   ```

WinBox can display stored Hotspot user passwords to accounts allowed to read sensitive data. Check the **Groups** tab under **System → Users** to confirm which permissions the read group has before handing over the client account.

## Disable unused services

Open **IP → Services** and disable **telnet**, **ftp**, **api** and **api-ssl**.

```routeros
/ip/service/disable [find where name="telnet" or name="ftp" or name="api" or name="api-ssl"]
/ip/service/print
```

Recommended: keep WinBox and SSH available only from trusted LAN addresses. Keep the default firewall rules that drop unsolicited input from the WAN.

## RADIUS and firewall

- Use a long random RADIUS secret, identical in **RADIUS** and **User Manager → Routers**.
- Allow incoming CoA only from the local User Manager: UDP `3799`, source `127.0.0.1`. Do not forward RADIUS ports from the internet.
- Keep FastTrack disabled so all Hotspot traffic is counted.

## Remove test items

After confirming that the 50 MB test disconnects the test user, remove the test items:

```routeros
/ip/hotspot/active/remove [find where user="testuser"]
/user-manager/user-profile/remove [find where user="testuser"]
/user-manager/user/remove [find where name="testuser"]
/user-manager/profile-limitation/remove [find where profile="test-50mb"]
/user-manager/profile/remove [find where name="test-50mb"]
/user-manager/limitation/remove [find where name="limit-test-50mb"]
```

Also check **IP → Hotspot → Users** for any temporary local user created by the Hotspot wizard.

## Staff accounts and bypasses

- Give every staff member a different password. Disable a user's account when they leave.
- Review **IP → Hotspot → IP Bindings** regularly. A bypassed device has no login and no data cap.
- Bypass is tied to one adapter's MAC address. Because MAC addresses can be spoofed on a local network, bypass only devices that need it.
- All devices behind a bypassed router get uncapped access. Secure that router's own Wi-Fi and administration page, and avoid giving it internet access to untrusted devices. If it connects through one of its LAN ports, turn off its DHCP server and make sure its LAN address does not conflict with `192.168.8.1`.

## Backups

After hardening, create all three backup files and download them off the router:

- `/system/backup/save` for an encrypted binary backup
- `/export` for a readable configuration export
- `/user-manager/database/save` for the User Manager database

See [operations](operations.md#backups-and-restore). Never publish backups, exports or edited scripts containing secrets.

## Updates

Updating RouterOS is optional maintenance and should be done during a maintenance window.

1. Take and download a fresh set of backups.
2. Check **System → Packages → Check For Updates**. Use the built-in update, which also updates installed extra packages, or upload both the RouterOS package and the **user-manager** package of the same target version and architecture.
3. Reboot and confirm in **System → Packages** that both packages show the same version.
4. RouterBOARD firmware can then be upgraded under **System → RouterBOARD**, followed by another reboot.
5. Test a staff login and check that usage counters increase.
