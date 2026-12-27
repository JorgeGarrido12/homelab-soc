# Despliegue de Wazuh

> Estado: configuración preparada, **pendiente de desplegar en el servidor**.

## Arquitectura

```mermaid
flowchart LR
  A[Agentes en la LAN] -->|1514 eventos<br>1515 registro| M[Manager]
  M --> I[(Indexador)]
  D[Panel] --> I
  D --> M
  N[Navegador en la LAN] -->|443| D
```

| Servicio | Límite de RAM | Puertos publicados |
|---|---|---|
| Manager | 2,5 GB | 1514 y 1515 |
| Indexador | 2 GB (1 GB para Java) | Ninguno |
| Panel | 1 GB | 443 |

## Despliegue

Requisitos: Ubuntu 24.04 LTS, 8 GB de RAM, 50 GB libres y acceso por SSH. En el servidor:

```bash
git clone https://github.com/JorgeGarrido12/homelab-soc.git
cd homelab-soc
sudo bash scripts/install-docker.sh
cd wazuh
sudo bash init.sh
sudo docker compose up -d
sudo bash check.sh
```

El primer arranque tarda unos minutos. El panel queda en `https://<servidor>.local`, con el usuario `admin`. El certificado es propio, así que el navegador mostrará un aviso.

## Seguridad

- **Secretos:** `init.sh` crea contraseñas aleatorias en `.env` y `generated/`, y los certificados en `certs/`. Git ignora los tres.
- **Usuarios:** se eliminan los usuarios de demostración del indexador.
- **Exposición:** el indexador y la API no se publican.
- **Firewall:** los puertos que publica Docker no pasan por las reglas de `ufw`. Una regla en la cadena `DOCKER-USER` descarta lo que no venga de la LAN.
- **Agentes:** necesitan una contraseña para registrarse.

## Decisiones

- **Wazuh 4.14.12 en lugar de 5.0.0:** la 5.0 se publicó el 15/12/2026 y reserva 2 GB para la memoria Java del indexador; su documentación avisa de errores con 1 GB. Es demasiado justo para 8 GB con un honeypot al lado. La migración queda para cuando se amplíe la RAM.
- **Docker en lugar de paquetes:** permite fijar versiones, limitar la memoria y repetir el despliegue.

## Criterios de aceptación

- [ ] `check.sh` termina sin fallos
- [ ] El panel abre desde otro equipo de la LAN
- [ ] Wazuh vuelve a arrancar solo tras reiniciar
- [ ] Un equipo Windows aparece como agente activo
- [ ] Un ataque simulado genera una alerta

## Licencia

`docker-compose.yml` y `config/` derivan de [wazuh/wazuh-docker](https://github.com/wazuh/wazuh-docker) v4.14.12, con licencia GPLv2. Ver [wazuh/LICENSE](../wazuh/LICENSE).
