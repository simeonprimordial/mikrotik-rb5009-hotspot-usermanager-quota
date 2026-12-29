# Operations

## Checking usage

1. Open **User Manager → Users**. The list shows each user's total download and upload.
2. Open **User Manager → Sessions** for individual sessions, including active sessions and the reason a session ended.
3. Open **IP → Hotspot → Active** to see who is currently logged in.
4. Open **Log** for authentication failures.

```routeros
/user-manager/user/monitor [find where name="crew01"] once
/user-manager/session/print where user="crew01"
/user-manager/session/print where active
/ip/hotspot/active/print
```

The user monitor shows totals across the user's sessions. For a specific user, also inspect recent sessions if you need to know why access stopped. If login failures are not appearing in the log, enable User Manager logging:

```routeros
/system/logging/add topics=manager action=memory
/log/print where topics~"manager"
```

A user who reaches the limit must wait until the weekly or monthly counters reset. To move a user to a different plan before then, remove or replace the user's existing assignment carefully: a user can have several profile assignments.

To disconnect a user manually:

```routeros
/ip/hotspot/active/remove [find where user="crew01"]
```

## Adding users

1. Open **User Manager → Users → +**.
2. Enter a unique username and a unique, randomly generated password.
3. Set **Shared Users** to `1` for normal staff or `2` for a VIP user.
4. Open **User Manager → User Profiles → +**, select the user and choose the profile.

```routeros
/user-manager/user/add name=crew27 password="<UNIQUE_USER_PASSWORD>" shared-users=1
/user-manager/user-profile/add user=crew27 profile=staff-2.5gb-weekly
```

Always assign a profile. With **Use Profiles** enabled, a user without a profile cannot log in.

To suspend or remove a user:

```routeros
/user-manager/user/disable [find where name="crew27"]
/ip/hotspot/active/remove [find where user="crew27"]
```

Disabling keeps the account for later use. Save a User Manager backup before deleting users.

## Changing shared users

**Shared Users** is the number of devices that can be logged in with one account at the same time. All of those devices draw from the same data quota.

```routeros
/user-manager/user/set [find where name="crew01"] shared-users=2
```

In WinBox, open **User Manager → Users**, double-click the user and change **Shared Users**.

Check the total capacity before raising this value. License Level 5 allows **50 active User Manager sessions**. The original 28 accounts allow up to 30 sessions (26 × 1 + 2 × 2). Giving all 26 staff users a second device would allow up to 56 sessions and could exceed the license. Avoid `unlimited`.

## Viewing and resetting Hotspot passwords

For an administrator who needs to recover a staff member's Hotspot password:

- In WinBox, open **User Manager → Users** and double-click the user. If passwords are hidden, check WinBox's hide-passwords setting.
- In **New Terminal**:
  ```routeros
  /user-manager/user/print proplist=name,password
  /user-manager/user/print detail where name="crew01"
  ```

Set a new password for the user if needed:

```routeros
/user-manager/user/set [find where name="crew01"] password="<NEW_UNIQUE_PASSWORD>"
```

Send passwords privately and do not post terminal output. Router administrator passwords under **System → Users** cannot be viewed; they can only be changed.

## Adding IP bindings

1. Find the device's current MAC address in **IP → Hotspot → Hosts** or **IP → DHCP Server → Leases**.
2. Open **IP → Hotspot → IP Bindings → +**.
3. Enter the MAC address, set **Type** to `bypassed`, leave **Address** and **To Address** blank, and add a comment.
4. Reconnect the device.

```routeros
/ip/hotspot/ip-binding/add mac-address=AA:BB:CC:DD:EE:04 type=bypassed comment="Additional office PC"
/ip/hotspot/ip-binding/print
```

A binding covers one network adapter. Add a separate binding for another adapter on the same computer. Bypassed devices skip login and quotas, and the same applies to every device behind a bypassed router.

To restore normal login for a device, remove or disable its binding and reconnect the device:

```routeros
/ip/hotspot/ip-binding/remove [find where mac-address=AA:BB:CC:DD:EE:04]
```

## Backups and restore

### Create a backup

Use [scripts/06-backup.rsc](../scripts/06-backup.rsc), or run:

```routeros
/system/backup/save name=office-backup-handover password="<BACKUP_PASSWORD>"
/export file=office-backup-handover
/user-manager/database/save name=office-backup-handover-usermanager
```

| File | Purpose |
| --- | --- |
| `office-backup-handover.backup` | Encrypted binary backup for restoring the same router |
| `office-backup-handover.rsc` | Readable configuration export; sensitive values are hidden by default |
| `office-backup-handover-usermanager.umb` | User Manager users, profiles, routers, sessions and usage data |

Neither the system backup nor the export contains the User Manager database. Save all three after major changes, before updates, and on a regular schedule.

Open **WinBox → Files** and drag the files to a secure folder on your computer. Store the backup password separately in a password manager. Delete old copies from the router if storage is low, after confirming the downloaded copies exist.

### Restore the same router

1. If possible, install the same RouterOS version and matching User Manager package used when the backup was made.
2. Upload the files through **WinBox → Files**.
3. Restore the binary backup. The router reboots.
   ```routeros
   /system/backup/load name=office-backup-handover password="<BACKUP_PASSWORD>"
   ```
4. Reconnect and restore the User Manager database. This replaces the current database.
   ```routeros
   /user-manager/database/load name=office-backup-handover-usermanager
   ```
5. Confirm User Manager is enabled with profiles, check the device mode, and test a login.

### Restore onto a replacement router

Install the same RouterOS version and the matching User Manager package. Prefer the text export when moving to different hardware: review it, fill in any hidden secrets, and import it onto a clean router. Router user accounts are not included in an export, so recreate them separately. Then enable User Manager and load its database. Check device mode as well, because Hotspot must be allowed on the replacement router.

```routeros
/user-manager/set enabled=yes use-profiles=yes
/user-manager/database/load name=office-backup-handover-usermanager
/user-manager/user/print count-only
```
