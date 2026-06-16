#!/bin/bash
# Keryx miner entrypoint. ENV:
#   WALLET    (req)  keryx:... address
#   NODE_IP   (req)  keryxd IP
#   NODE_PORT (def 22110)
#   TIER      (def --light)         model tier (--light/--high/--very-high)
#   EXTRA     (def --cpu-inference)  extra flags
#   PUBLIC_KEY (opt) ssh pubkey buat manage
set -u

# ── SSH (manage pod) ──
mkdir -p ~/.ssh; chmod 700 ~/.ssh
[ -n "${PUBLIC_KEY:-}" ] && echo "$PUBLIC_KEY" >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
ssh-keygen -A 2>/dev/null
grep -q "^PermitRootLogin yes" /etc/ssh/sshd_config 2>/dev/null || echo "PermitRootLogin yes" >> /etc/ssh/sshd_config
/usr/sbin/sshd 2>/dev/null || service ssh start 2>/dev/null

# ── validate ──
if [ -z "${WALLET:-}" ] || [ -z "${NODE_IP:-}" ]; then
  echo "FATAL: WALLET + NODE_IP wajib di-set (env)."; sleep 30; exit 1
fi
NODE_PORT="${NODE_PORT:-22110}"; TIER="${TIER:---light}"; EXTRA="${EXTRA:---cpu-inference}"

# ── mine (restart-loop biar crash = balik sendiri, gak perlu re-rent) ──
cd /root
while true; do
  echo "[entrypoint] keryx-miner start: $WALLET tier=$TIER extra=$EXTRA node=$NODE_IP:$NODE_PORT"
  /opt/keryx-miner -a "$WALLET" $TIER $EXTRA -s "$NODE_IP" -p "$NODE_PORT" >>/root/km.log 2>&1
  echo "[entrypoint] keryx-miner exited (rc=$?), restart 10s..." | tee -a /root/km.log
  sleep 10
done
