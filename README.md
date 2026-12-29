# MikroTik RB5009 Hotspot with User Manager Data Quotas

A field deployment completed on December 27–29, 2026 for the client, a 28-user maritime office. A MikroTik RB5009UG+S+IN on RouterOS 7.24.5 shares a Starlink connection through a captive portal. MikroTik User Manager, running on the same router, authenticates staff over RADIUS and enforces weekly or monthly data limits.

The job was originally scoped for 27 users at 10 GB per month. The client changed the plan on site to **26 staff users at 2.5 GiB per week** and **2 VIP users at 15 GiB per month**. Two office PCs and an additional router bypass the portal.

> This is an anonymized record. Usernames, MAC addresses and all values in angle brackets are placeholders.

## Architecture

```mermaid
---
config:
  flowchart:
    wrappingWidth: 320
    htmlLabels: true
    nodeSpacing: 35
    rankSpacing: 45
---
flowchart TB
    Internet(["Internet"])
    Starlink["Starlink router<br/>Upstream network 192.168.1.0/24"]

    subgraph RB["MikroTik RB5009UG+S+IN"]
        direction TB
        WAN["ether1 - WAN<br/>DHCP client from Starlink"]
        NAT["NAT masquerade and firewall<br/>FastTrack disabled"]
        HS["Hotspot server on bridge<br/>Profile hsprof1, cookie and HTTP-CHAP<br/>Accounting every 1 minute"]
        RAD["RADIUS client<br/>Server address 127.0.0.1"]
        UM["User Manager - local RADIUS 127.0.0.1<br/>Weekly and monthly quotas<br/>Up to 50 active sessions"]
        DHCP["DHCP server and DNS<br/>192.168.8.10 - 192.168.8.199"]
        BIND["Hotspot IP bindings by MAC<br/>type=bypassed"]
        BR["bridge - LAN 192.168.8.1/24<br/>ether2 - ether8 and sfp-sfpplus1"]

        WAN --- NAT
        NAT --- HS
        HS <-->|Login and accounting| RAD
        RAD <-->|"UDP 1812 authentication<br/>UDP 1813 accounting"| UM
        UM -.->|CoA Disconnect UDP 3799| HS
        HS --- BR
        DHCP --- BR
        BIND -.-> BR
    end

    SW["Office switches and wireless access points"]
    Staff["Staff devices - Hotspot login, data capped<br/>crew01 - crew26: 2.5 GiB weekly, 1 device<br/>vip01 - vip02: 15 GiB monthly, 2 devices"]
    PC1["Office PC 1<br/>Bypassed: no login, uncapped"]
    PC2["Office PC 2<br/>Bypassed: no login, uncapped"]
    NG["Netgear FVS318N router<br/>Bypassed by IP binding"]
    Behind["Devices behind the Netgear<br/>Uncapped"]
    FS["Windows 7 file server PC<br/>Manual IP 192.168.8.203<br/>SMB share COMMON"]

    Internet --> Starlink
    Starlink --> WAN
    BR === SW
    SW --- Staff
    SW --- PC1
    SW --- PC2
    SW --- NG
    NG --- Behind
    SW --- FS
    Staff <-.->|Local SMB, not metered by Hotspot| FS

    linkStyle default stroke:#555,stroke-width:1.5px
```

IPv4 clients on the LAN talk to each other directly through the bridge and office switch. Those local file transfers do not pass through the Hotspot, so they do not require a portal login and do not consume internet quota.

### Login and quota enforcement

```mermaid
sequenceDiagram
    autonumber
    actor Device as Staff device
    participant Portal as Captive portal
    participant HS as Hotspot (RB5009)
    participant UM as User Manager (127.0.0.1)

    Device->>HS: Connect to LAN and get DHCP address
    Device->>HS: Open a web page
    HS->>Portal: Redirect to login page
    Portal-->>Device: Show login form
    Device->>Portal: Enter username and password (HTTP-CHAP)
    Portal->>HS: Submit login
    HS->>UM: RADIUS Access-Request (UDP 1812)
    UM->>UM: Check credentials, assigned profile,<br/>limitation, remaining data and shared-users
    alt Login refused
        UM-->>HS: Access-Reject
        HS-->>Device: Login failed
    else Login allowed
        UM-->>HS: Access-Accept with limits
        HS-->>Device: Internet access granted
        HS->>UM: Accounting Start (UDP 1813)
        loop Every 1 minute
            HS->>UM: Accounting interim update (download and upload)
            UM->>UM: Add usage and compare with transfer-limit
            UM-->>HS: Accounting response
        end
        UM->>UM: Quota reached
        UM->>HS: CoA Disconnect (UDP 3799)
        HS-->>UM: Disconnect acknowledged
        HS-->>Device: Session disconnected
        Device->>HS: Try to log in again
        HS->>UM: RADIUS Access-Request
        UM-->>HS: Access-Reject (transfer limit reached)
        HS-->>Device: Still blocked
        Note over UM,Device: Blocked until the weekly or monthly counter reset
        UM->>UM: Reset usage counters (weekly or monthly)
        Device->>HS: Log in again with a fresh allowance
    end
```

### Addressing and plans

| Item | Deployed value |
| --- | --- |
| WAN | `ether1`, DHCP client from the Starlink router (`192.168.1.0/24`) |
| LAN | `bridge`: `ether2`–`ether8` and `sfp-sfpplus1` |
| LAN address | `192.168.8.1/24` (initially the default `192.168.88.1/24`) |
| DHCP pool | `192.168.8.10`–`192.168.8.199`, recommended lease time 12 hours to 1 day |
| Manual addresses | `192.168.8.200` and above reserved for legacy static devices; file server PC at `192.168.8.203` |
| Portal name | A dotted name such as `office.wifi` (use your own `<client>.wifi`); avoid a bare single word or a `.local` name |
| Time | `Africa/Lagos` (UTC+1), NTP from `0.africa.pool.ntp.org` and `1.africa.pool.ntp.org` |

| Profile | Users | Transfer limit (download + upload) | Reset | Simultaneous devices |
| --- | --- | --- | --- | --- |
| `staff-2.5gb-weekly` | `crew01`–`crew26` | 2.5 GiB = 2684354560 bytes | Weekly | 1 |
| `vip-15gb-monthly` | `vip01`, `vip02` | 15 GiB = 16106127360 bytes | Monthly, starting 2027-01-01 00:00:00 | 2 |
| `test-50mb` (removed after testing) | `testuser` | 50 MiB = 52428800 bytes | None | 1 |

## Requirements

- MikroTik RB5009UG+S+IN or another MikroTik router with a suitable license. This deployment used **RouterOS 7.24.5, arm64**.
- The free **user-manager** extra package for the same architecture and **exactly the same RouterOS version**.
- A laptop with WinBox and an Ethernet cable.
- An upstream internet connection; here, Starlink.
- A record of existing static IP addresses and of the MAC addresses of devices that need to bypass the portal.

## License limits

The RB5009 ships with a factory License Level 5.

| License level | Hotspot active users | User Manager active sessions |
| --- | --- | --- |
| Level 4 | 200 | 20 |
| **Level 5 (used here)** | **500** | **50** |
| Level 6 | Unlimited | Unlimited |

Because authentication goes through User Manager, its 50-session limit is the one that matters. Each connected device counts as one session. With the deployed settings, 26 staff users × 1 + 2 VIP users × 2 = **30 sessions**, leaving room under the ceiling. See the [official license table](https://manual.mikrotik.com/docs/getting-started/routeros-licensing/mikrotik-hardware/).

## Quick start

Follow the full [setup guide](docs/setup-guide.md) for WinBox steps. In short:

1. Connect to the router by MAC address, create your own admin account, and set the clock and NTP.
2. Install the matching User Manager package and reboot.
3. Confirm `ether1` is the only WAN DHCP client and `bridge` contains the LAN ports. Check NAT.
4. Enable Hotspot in device mode if required, then run **IP → Hotspot → Hotspot Setup** on `bridge`.
5. Replace the placeholders in a private copy of each script, upload it through **Files**, and import it:
   ```routeros
   /import file-name=01-usermanager-quotas.rsc dry-run verbose=yes
   /import file-name=01-usermanager-quotas.rsc
   ```
6. Import `02-create-users.rsc` and `03-ip-bindings.rsc`.
7. Test with the 50 MB user. If the office uses a different LAN subnet, run `04-change-lan-subnet.rsc`.
8. Run `05-hardening.rsc`, verify the new admin login, disable `admin`, and finish with `06-backup.rsc`.
9. Download the backups and delete edited scripts from the router, because they contain passwords.

The scripts are written for a fresh deployment and assume the default interface and pool names. Review them before use; most are not meant to be run twice.

## Repository map

| Path | Contents |
| --- | --- |
| [README.md](README.md) | Overview, architecture, requirements and licensing |
| [docs/setup-guide.md](docs/setup-guide.md) | Numbered WinBox setup steps in deployment order |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Issues encountered and fixes |
| [docs/security-hardening.md](docs/security-hardening.md) | Router security, cleanup and updates |
| [docs/operations.md](docs/operations.md) | Day-to-day user management, bypasses and backups |
| [docs/handoff-for-github-bot.md](docs/handoff-for-github-bot.md) | Repository publishing details |
| [scripts/01-usermanager-quotas.rsc](scripts/01-usermanager-quotas.rsc) | User Manager, RADIUS, limitations, profiles and test user |
| [scripts/02-create-users.rsc](scripts/02-create-users.rsc) | Bulk creation of staff and VIP users with random passwords |
| [scripts/03-ip-bindings.rsc](scripts/03-ip-bindings.rsc) | MAC-based Hotspot bypasses |
| [scripts/04-change-lan-subnet.rsc](scripts/04-change-lan-subnet.rsc) | Change the LAN to `192.168.8.1/24` |
| [scripts/05-hardening.rsc](scripts/05-hardening.rsc) | Admin accounts, disabled services and test cleanup |
| [scripts/06-backup.rsc](scripts/06-backup.rsc) | Binary backup, text export and User Manager database backup |
| [LICENSE](LICENSE) | MIT License |

## Skills demonstrated

- RouterOS addressing, bridging, DHCP, DNS and NAT
- Captive portal deployment with local RADIUS authentication and accounting
- User Manager profiles, recurring data quotas and license capacity planning
- Migrating an office from an old router while preserving static devices and Windows file sharing
- Router hardening, backup and recovery planning
- Structured on-site troubleshooting

## Author

**SimeonOnTheCloud** ([@simeonprimordial](https://github.com/simeonprimordial)) — network security engineer, Nigeria.
