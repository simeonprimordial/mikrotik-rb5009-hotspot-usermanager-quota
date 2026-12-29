# 06 - Backup router configuration and User Manager database (RouterOS v7)
# Replace <BACKUP_PASSWORD> with a strong password.
# Change backupPrefix each time to keep older backups.
# The router system backup and export do NOT contain the User Manager database,
# so all three files are needed.

{
:local backupPrefix "office-backup-handover"
:local backupPassword "<BACKUP_PASSWORD>"

:if ($backupPassword = "<BACKUP_PASSWORD>") do={
    :error "Set a backup encryption password before running this script."
}
:if ([:len [/file/find where name=($backupPrefix . ".backup")]] > 0) do={
    :error "A backup with this prefix already exists. Choose a new backupPrefix."
}

# 1. Encrypted binary backup, best for restoring the same router.
/system/backup/save name=$backupPrefix password=$backupPassword

# 2. Readable text export. Sensitive values are hidden by default,
#    so re-enter secrets if you rebuild from this export.
/export file=$backupPrefix

# 3. User Manager users, profiles, usage counters and sessions (.umb file).
/user-manager/database/save name=($backupPrefix . "-usermanager")

:delay 3s
/file/print where name~$backupPrefix
:put "Download all backup files from WinBox > Files to a secure location off the router."
}

# Then delete the uploaded copy of this edited script and remove unneeded
# backup copies from the router. Never commit backup files to Git.
