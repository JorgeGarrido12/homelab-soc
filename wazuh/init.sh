#!/usr/bin/env bash
# Primera configuracion: contrasenas aleatorias, usuarios y certificados.
# No arranca Wazuh. Uso: sudo bash init.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo." >&2; exit 1; }
if [[ -e .env || -e generated || -e certs ]]; then
  echo "Ya existe .env, generated/ o certs/. No se sobrescribe nada." >&2; exit 1
fi
umask 077
# Si algo falla a medias se retira solo lo creado aqui, para poder repetir
trap 'rm -rf .env generated certs; echo "Error: configuracion retirada." >&2' ERR

VERSION=$(sed -n 's/^WAZUH_VERSION=//p' .env.example)
# 32 caracteres aleatorios y un sufijo que cumple la politica de la API
newpass() { local p; p=$(openssl rand -hex 16); printf '%s.Aa1' "$p"; }
ADMIN=$(newpass); DASH=$(newpass); API=$(newpass); AGENT=$(openssl rand -hex 16)

cat > .env <<EOC
WAZUH_VERSION=$VERSION
INDEXER_PASSWORD=$ADMIN
DASHBOARD_PASSWORD=$DASH
API_PASSWORD=$API
AGENT_PASSWORD=$AGENT
EOC

# La contrasena viaja por el entorno para no aparecer en la lista de procesos
hash_of() {
  local out
  out=$(PW="$1" docker run --rm -e PW --entrypoint bash "wazuh/wazuh-indexer:$VERSION" -c \
    'export JAVA_HOME=/usr/share/wazuh-indexer/jdk; bash /usr/share/wazuh-indexer/plugins/opensearch-security/tools/hash.sh -env PW')
  grep -oE '\$2[aby]\$[0-9]{2}\$[./A-Za-z0-9]{53}' <<<"$out"
}
ADMIN_HASH=$(hash_of "$ADMIN")
DASH_HASH=$(hash_of "$DASH")

mkdir generated certs
sed -e "s|__ADMIN_HASH__|$ADMIN_HASH|" -e "s|__DASHBOARD_HASH__|$DASH_HASH|" \
  templates/internal_users.yml > generated/internal_users.yml
sed -e "s|__API_PASSWORD__|$API|" templates/wazuh.yml > generated/wazuh.yml
printf '%s\n' "$AGENT" > generated/authd.pass
# Los contenedores leen estos ficheros con el UID 1000
chown -R 1000:1000 generated
# La configuracion no contiene secretos y tambien la lee el UID 1000
chmod 644 config/*

docker compose run --rm certs
for f in root-ca root-ca-manager admin admin-key wazuh.{indexer,manager,dashboard}{,-key}; do
  [[ -s "certs/$f.pem" ]] || { echo "Falta certs/$f.pem" >&2; false; }
done
trap - ERR
echo "Listo. Arranca con: sudo docker compose up -d"
echo "La contrasena de 'admin' esta en wazuh/.env (INDEXER_PASSWORD)."
