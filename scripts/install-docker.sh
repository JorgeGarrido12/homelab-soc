#!/usr/bin/env bash
# Instala Docker desde su repositorio oficial y limita sus puertos a la LAN.
# Docker publica puertos sin pasar por las reglas de ufw: se filtran en DOCKER-USER.
# Uso: sudo bash install-docker.sh   (opcional: LAN_CIDR=... LAN_IF=...)
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo." >&2; exit 1; }

LAN_IF=${LAN_IF:-$(ip -4 route show default | awk '{for(i=1;i<NF;i++) if($i=="dev"){print $(i+1); exit}}')}
[[ -n "$LAN_IF" ]] || { echo "Sin ruta por defecto. Indica LAN_IF." >&2; exit 1; }
LAN_CIDR=${LAN_CIDR:-$(ip -4 route show dev "$LAN_IF" proto kernel scope link | awk '$1 ~ /\// {print $1; exit}')}
[[ "$LAN_CIDR" =~ ^[0-9.]+/[0-9]+$ ]] || { echo "Red local no valida: '$LAN_CIDR'" >&2; exit 1; }
echo "Interfaz $LAN_IF, red $LAN_CIDR"

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl iptables
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
codename=$(sed -n 's/^VERSION_CODENAME=//p' /etc/os-release)
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $codename stable" \
  > /etc/apt/sources.list.d/docker.list

# Filtro de puertos
cat > /etc/default/homelab-docker-firewall <<CONF
LAN_IF=$LAN_IF
LAN_CIDR=$LAN_CIDR
CONF
cat > /usr/local/sbin/homelab-docker-firewall <<'FW'
#!/usr/bin/env bash
# Descarta conexiones nuevas a contenedores que no vengan de la LAN.
set -euo pipefail
. /etc/default/homelab-docker-firewall
rule=(-i "$LAN_IF" ! -s "$LAN_CIDR" -m conntrack --ctstate NEW -m comment --comment homelab-lan -j DROP)
iptables -w -N DOCKER-USER 2>/dev/null || true
iptables -w -C DOCKER-USER "${rule[@]}" 2>/dev/null || iptables -w -I DOCKER-USER "${rule[@]}"
FW
chmod 755 /usr/local/sbin/homelab-docker-firewall
cat > /etc/systemd/system/homelab-docker-firewall.service <<'UNIT'
[Unit]
Description=Limita los puertos de Docker a la LAN
# Antes que Docker: respeta la cadena DOCKER-USER si ya existe
Before=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/homelab-docker-firewall

[Install]
WantedBy=docker.service
UNIT

# Rotacion de logs para no llenar el SSD
if [[ ! -e /etc/docker/daemon.json ]]; then
  mkdir -p /etc/docker
  printf '{\n  "log-driver": "json-file",\n  "log-opts": { "max-size": "10m", "max-file": "3" }\n}\n' > /etc/docker/daemon.json
fi

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl daemon-reload
systemctl enable homelab-docker-firewall.service
systemctl restart homelab-docker-firewall.service
systemctl enable docker.service
systemctl restart docker.service

docker --version; docker compose version
iptables -S DOCKER-USER | grep homelab-lan
echo "Hecho."
