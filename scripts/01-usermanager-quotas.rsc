# 01 - User Manager, local RADIUS and quota profiles (RouterOS v7)
# Prerequisites: user-manager package installed (same version as RouterOS),
# clock and NTP set, and Hotspot created with the WinBox wizard (profile hsprof1).
# Run once on a fresh setup. Replace <RADIUS_SECRET> and <TEST_USER_PASSWORD> first.
# Delete any edited copy containing secrets from the router after importing it.

{
:local radiusSecret "<RADIUS_SECRET>"
:local testPassword "<TEST_USER_PASSWORD>"

:if (($radiusSecret = "<RADIUS_SECRET>") or ($testPassword = "<TEST_USER_PASSWORD>")) do={
    :error "Set a unique RADIUS secret and test user password before running this script."
}

# User Manager must use profiles, otherwise quotas are not enforced.
/user-manager/set enabled=yes use-profiles=yes

# User Manager accepts requests from this same router.
/user-manager/router/add name=rb5009-local address=127.0.0.1 shared-secret=$radiusSecret coa-port=3799

# The router sends Hotspot authentication and accounting to local User Manager.
/radius/add address=127.0.0.1 service=hotspot secret=$radiusSecret
/radius/incoming/set accept=yes port=3799

# Allow disconnect (CoA) messages only from the local User Manager.
# Put the rule above any existing input drop rules.
/ip/firewall/filter/add chain=input action=accept protocol=udp dst-port=3799 src-address=127.0.0.1 comment="RADIUS CoA from local User Manager"
:local dropRules [/ip/firewall/filter/find where chain=input action=drop]
:if ([:len $dropRules] > 0) do={
    /ip/firewall/filter/move [/ip/firewall/filter/find where comment="RADIUS CoA from local User Manager"] [:pick $dropRules 0]
}

/ip/hotspot/profile/set [find name=hsprof1] login-by=cookie,http-chap use-radius=yes radius-accounting=yes radius-interim-update=1m

# FastTrack lets connections skip some processing and under-count usage.
/ip/firewall/filter/disable [find action=fasttrack-connection]

# Limitations: transfer-limit counts download and upload together, in bytes.
# Weekly resets repeat every seven days. To fix the day, add
# reset-counters-start-time="YYYY-MM-DD HH:MM:SS" to the weekly limitation.
/user-manager/limitation/add name=limit-2.5gb-weekly transfer-limit=2684354560 reset-counters-interval=weekly
/user-manager/limitation/add name=limit-15gb-monthly transfer-limit=16106127360 reset-counters-interval=monthly reset-counters-start-time="2027-01-01 00:00:00"
/user-manager/limitation/add name=limit-test-50mb transfer-limit=52428800 reset-counters-interval=disabled

# Profiles do not expire; only the usage counters reset.
/user-manager/profile/add name=staff-2.5gb-weekly validity=unlimited starts-when=assigned
/user-manager/profile/add name=vip-15gb-monthly validity=unlimited starts-when=assigned
/user-manager/profile/add name=test-50mb validity=unlimited starts-when=assigned

# Link each profile to its limitation (all days and all hours by default).
/user-manager/profile-limitation/add profile=staff-2.5gb-weekly limitation=limit-2.5gb-weekly
/user-manager/profile-limitation/add profile=vip-15gb-monthly limitation=limit-15gb-monthly
/user-manager/profile-limitation/add profile=test-50mb limitation=limit-test-50mb

# Temporary test user. Remove it after testing (see 05-hardening.rsc).
/user-manager/user/add name=testuser password=$testPassword shared-users=1
/user-manager/user-profile/add user=testuser profile=test-50mb
}
