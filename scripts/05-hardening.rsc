# 05 - Security hardening after testing (RouterOS v7)
# Run only after the 50 MB test has confirmed that quotas disconnect users.
# Take a backup first if you may need to review the test configuration.
# Replace <ENGINEER_ADMIN_PASSWORD> and <CLIENT_VIEWER_PASSWORD> with two
# different, strong passwords.
#
# This script creates the new accounts but does NOT disable admin automatically.
# Log in with the new admin account first, then run the final command below.

{
:local adminPassword "<ENGINEER_ADMIN_PASSWORD>"
:local viewerPassword "<CLIENT_VIEWER_PASSWORD>"

:if (($adminPassword = "<ENGINEER_ADMIN_PASSWORD>") or ($viewerPassword = "<CLIENT_VIEWER_PASSWORD>")) do={
    :error "Set both router account passwords before running this script."
}
:if ($adminPassword = $viewerPassword) do={
    :error "The admin and client accounts must have different passwords."
}

# Personal full-admin account for the engineer.
:if ([:len [/user/find where name="site-admin"]] = 0) do={
    /user/add name=site-admin group=full password=$adminPassword comment="Engineer administrator"
}

# Read-only account for the client, limited to the office LAN.
:if ([:len [/user/find where name="client-viewer"]] = 0) do={
    /user/add name=client-viewer group=read address=192.168.8.0/24 password=$viewerPassword comment="Client read-only access"
}

# Disable management services that are not needed.
/ip/service/disable [find where name="telnet" or name="ftp" or name="api" or name="api-ssl"]

# Keep FastTrack disabled so Hotspot usage is counted accurately.
/ip/firewall/filter/disable [find action=fasttrack-connection]

# Remove the temporary test account, its assignment, and the test plan.
/ip/hotspot/active/remove [find where user="testuser"]
/user-manager/user-profile/remove [find where user="testuser"]
/user-manager/user/remove [find where name="testuser"]
/user-manager/profile-limitation/remove [find where profile="test-50mb"]
/user-manager/profile/remove [find where name="test-50mb"]
/user-manager/limitation/remove [find where name="limit-test-50mb"]
}

# FINAL STEP: after a successful login as site-admin in a separate WinBox window:
# /user/disable [find where name="admin"]
