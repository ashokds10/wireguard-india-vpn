# Self-Hosted WireGuard VPN — India Exit Node

A self-managed WireGuard VPN that routes client traffic through a cloud server
located in India, providing a dedicated Indian IP address for accessing
region-specific services from abroad.

> **Note on scope:** This is a personal infrastructure project documenting a
> real deployment. All keys, IP addresses, and credentials shown below are
> placeholders — no secrets are committed to this repository (see
> [`.gitignore`](.gitignore)).

---

## Overview

**Problem.** Several India-only services (banking portals, government sites,
regional media) are geo-restricted and unreachable from a UK connection.

**Solution.** Rather than rely on a third-party commercial VPN, I provisioned a
lightweight cloud server in an Indian region and configured WireGuard to use it
as a personal exit node. The result is a fast, private, single-tenant tunnel
with a dedicated Indian IP that I fully control.

**Why WireGuard.** Compared to OpenVPN/IPsec, WireGuard offers a far smaller
codebase, modern cryptography (Curve25519, ChaCha20-Poly1305), lower latency,
and a configuration that fits in a handful of lines.

---

## Architecture

```mermaid
flowchart LR
    A["macOS client<br/>(WireGuard app)"] -->|"Encrypted UDP<br/>tunnel :51820"| B(("Public<br/>Internet"))
    B --> C["VPS — India region<br/>Ubuntu 24.04 + WireGuard<br/>NAT / IP forwarding"]
    C -->|"Exit traffic<br/>(Indian IP)"| D["India-restricted<br/>websites & services"]
```

- The macOS client establishes an encrypted UDP tunnel to the server.
- The server performs NAT and forwards traffic out to the public internet.
- Destination sites see the server's **Indian IP**, not the client's UK IP.

---

## Tech Stack

| Layer            | Technology                                   |
| ---------------- | -------------------------------------------- |
| VPN protocol     | WireGuard                                    |
| Server OS        | Ubuntu 24.04 LTS                             |
| Cloud / infra    | Single vCPU VPS in an Indian region          |
| Networking       | Linux IP forwarding, `iptables` NAT (MASQUERADE) |
| Client           | Official WireGuard app (macOS)               |
| Access / tooling | SSH, `scp`, `wg`, `wg-quick`                 |

---

## Implementation

1. **Provision** a minimal VPS (1 vCPU / 1 GB RAM) in an Indian data-centre
   region and select Ubuntu 24.04.
2. **Harden & prepare** the host (system updates, SSH key auth, firewall for
   UDP `51820`).
3. **Run** [`scripts/setup-wireguard.sh`](scripts/setup-wireguard.sh) to:
   - install WireGuard,
   - generate server keys,
   - enable IPv4 forwarding,
   - write the server interface config with NAT rules,
   - bring the tunnel up and enable it on boot.
4. **Add a peer** for the client device and export its config.
5. **Import** the client config into the macOS WireGuard app and activate the
   tunnel.
6. **Verify** the public IP now resolves to an Indian location.

A sanitised client config template is provided in
[`wg-client.conf.example`](wg-client.conf.example).

---

## Security Considerations

This project deliberately follows least-exposure practices:

- **No secrets in version control.** Private keys, real server IPs, and the live
  `*.conf` files are git-ignored. Keys are regenerated rather than backed up.
- **Key-based SSH only**; password authentication disabled on the server.
- **Minimal attack surface** — only the WireGuard UDP port is exposed.
- **Single-tenant** — the exit IP is not shared with other users, unlike
  commercial VPN pools.

---

## Skills Demonstrated

- Linux server administration (Ubuntu, systemd services, `iptables`)
- Networking fundamentals: NAT, IP forwarding, UDP tunnelling, routing
- Applied cryptography concepts via WireGuard key management
- Cloud provisioning and remote server management over SSH
- Security hygiene: secret handling, firewalling, least-privilege access
- Technical documentation and reproducible setup scripting

---

## Possible Enhancements

- Automate end-to-end provisioning with **Terraform + Ansible**
- Add a client-side **kill switch** (block traffic if the tunnel drops)
- Support **multiple peers / devices** from one server
- Add **monitoring** (uptime, bandwidth) and automated key rotation
- Containerise the server config for one-command redeployment

---

## Repository Structure

```
wireguard-india-vpn/
├── README.md                 # This file
├── .gitignore                # Excludes live configs & keys
├── wg-client.conf.example    # Sanitised client config template
└── scripts/
    └── setup-wireguard.sh    # Commented server setup script
```

---

*Built as a personal infrastructure exercise. VPN use is legal in both the UK
and India; this project is intended for legitimate access to region-specific
services.*
