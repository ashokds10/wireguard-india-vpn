#!/usr/bin/env bash
#
# setup-wireguard.sh
# -----------------------------------------------------------------------------
# Provisions a WireGuard "exit node" on a fresh Ubuntu 24.04 server.
# Run as root (or with sudo) on the VPS — NOT on your laptop.
#
#   sudo ./setup-wireguard.sh
#
# What it does:
#   1. Installs WireGuard
#   2. Generates server keys
#   3. Enables IPv4 forwarding
#   4. Writes /etc/wireguard/wg0.conf with NAT rules
#   5. Enables and starts the tunnel on boot
#
# After running, use the "add a client" section at the bottom to create a peer.
# -----------------------------------------------------------------------------
set -euo pipefail

# --- Config you can tweak ----------------------------------------------------
WG_INTERFACE="wg0"
WG_PORT="51820"                 # UDP port WireGuard listens on
WG_SUBNET="10.66.66.1/24"       # private VPN subnet (server address)
# Detect the server's primary outbound network interface (e.g. eth0)
WAN_IF="$(ip route get 1.1.1.1 | awk '{print $5; exit}')"
# -----------------------------------------------------------------------------

echo "==> Updating system and installing WireGuard..."
apt-get update -y
apt-get install -y wireguard qrencode iptables

echo "==> Generating server keys..."
umask 077
mkdir -p /etc/wireguard/keys
wg genkey | tee /etc/wireguard/keys/server.key | wg pubkey > /etc/wireguard/keys/server.pub
SERVER_PRIV="$(cat /etc/wireguard/keys/server.key)"

echo "==> Enabling IPv4 forwarding..."
sysctl -w net.ipv4.ip_forward=1
grep -q "net.ipv4.ip_forward=1" /etc/sysctl.conf || echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf

echo "==> Writing /etc/wireguard/${WG_INTERFACE}.conf..."
cat > "/etc/wireguard/${WG_INTERFACE}.conf" <<EOF
[Interface]
Address    = ${WG_SUBNET}
ListenPort = ${WG_PORT}
PrivateKey = ${SERVER_PRIV}

# Turn on NAT so client traffic exits via the server's public IP
PostUp   = iptables -A FORWARD -i ${WG_INTERFACE} -j ACCEPT; iptables -t nat -A POSTROUTING -o ${WAN_IF} -j MASQUERADE
PostDown = iptables -D FORWARD -i ${WG_INTERFACE} -j ACCEPT; iptables -t nat -D POSTROUTING -o ${WAN_IF} -j MASQUERADE

# --- Client peers get appended below by the "add a client" step ---
EOF

echo "==> Enabling tunnel on boot and starting it..."
systemctl enable "wg-quick@${WG_INTERFACE}"
systemctl start  "wg-quick@${WG_INTERFACE}"

echo
echo "Done. Server public key:"
cat /etc/wireguard/keys/server.pub
echo
echo "Next: add a client peer (see the commented block at the end of this script)."

# -----------------------------------------------------------------------------
# ADD A CLIENT (run these manually for each device)
# -----------------------------------------------------------------------------
# 1. Generate client keys:
#       wg genkey | tee client.key | wg pubkey > client.pub
#
# 2. Append the peer to the server config (replace CLIENT_PUB):
#       cat >> /etc/wireguard/wg0.conf <<PEER
#       [Peer]
#       PublicKey  = CLIENT_PUB
#       AllowedIPs = 10.66.66.2/32
#       PEER
#       wg syncconf wg0 <(wg-quick strip wg0)
#
# 3. Build the client .conf (see wg-client.conf.example) using:
#       - the client's PrivateKey
#       - the SERVER public key + SERVER_PUBLIC_IP:51820
#
# 4. Transfer that .conf to your Mac and import it into the WireGuard app.
# -----------------------------------------------------------------------------
