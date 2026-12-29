# 02 - Create 26 weekly staff users and 2 monthly VIP users (RouterOS 7.24+)
# Run after 01-usermanager-quotas.rsc, once.
# Each user gets an independent 12-character random password.
# Ambiguous characters (0, O, 1, l, I) are left out to make passwords easier to type.
# To set passwords yourself, replace the :rndstr expression with a different
# unique password for each user. Never use one shared password or a fixed pattern.
# Read passwords afterwards with: /user-manager/user/print proplist=name,password

{
:local existing [/user-manager/user/find where name~"^crew" or name~"^vip"]
:if ([:len $existing] > 0) do={
    :error "One or more crew or VIP users already exist. No users were changed."
}

:local chars "23456789abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ"

# 26 staff users: 2.5 GiB per week, one device at a time.
:for idx from=1 to=26 do={
    :local suffix [:tostr $idx]
    :if ($idx < 10) do={
        :set suffix ("0" . $suffix)
    }
    :local uname ("crew" . $suffix)
    /user-manager/user/add name=$uname password=[:rndstr from=$chars length=12] shared-users=1 comment="Weekly staff user"
    /user-manager/user-profile/add user=$uname profile=staff-2.5gb-weekly
}

# 2 VIP users: 15 GiB per month, two devices at a time sharing the same quota.
# Level 5 license allows 50 active User Manager sessions in total.
:for idx from=1 to=2 do={
    :local uname ("vip0" . [:tostr $idx])
    /user-manager/user/add name=$uname password=[:rndstr from=$chars length=12] shared-users=2 comment="Monthly VIP user"
    /user-manager/user-profile/add user=$uname profile=vip-15gb-monthly
}

:put "Created crew01-crew26 and vip01-vip02."
}
