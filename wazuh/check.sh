#!/usr/bin/env bash
# Comprueba que Wazuh funciona. No cambia nada ni muestra contrasenas.
# Uso: sudo bash check.sh
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo." >&2; exit 1; }
fail=0
# Sin "grep -q": con pipefail puede dar un resultado falso por SIGPIPE
ok() { if "${@:2}" >/dev/null 2>&1; then echo "OK     $1"; else echo "FALLO  $1"; fail=1; fi; }
env_of() { sed -n "s/^$1=//p" .env; }

running() { [[ $(docker compose ps --status running -q | wc -l) -eq 3 ]]; }
panel() { curl -fks -o /dev/null -m 10 https://127.0.0.1/app/login; }
login() { # el usuario y la contrasena se pasan por stdin
  printf 'user = "admin:%s"\n' "$(env_of INDEXER_PASSWORD)" |
    docker compose exec -T wazuh.indexer curl -fks -m 10 -K - https://localhost:9200
}
hidden() { ! ss -tlnH | awk '{print $4}' | grep -E ':(9200|55000)$' >/dev/null; }
firewall() { iptables -S DOCKER-USER | grep homelab-lan >/dev/null; }

ok "3 contenedores en marcha" running
ok "manager conectado al indexador" docker compose exec -T wazuh.manager filebeat test output
ok "procesos del manager" docker compose exec -T wazuh.manager /var/ossec/bin/wazuh-control status
ok "panel web" panel
ok "usuario admin" login
ok "indexador y API no publicados" hidden
ok "filtro de Docker para la LAN" firewall
echo; docker stats --no-stream --format 'table {{.Name}}\t{{.MemUsage}}\t{{.CPUPerc}}'
echo; free -h; df -h / | tail -1
exit "$fail"
