# Homelab SOC

> Estado: **en construcción**. Configuración preparada, pendiente de desplegar.

Mini-SOC doméstico con [Wazuh](https://wazuh.com) sobre un portátil reutilizado con 8 GB de RAM. Vigila equipos reales de una red doméstica.

## Objetivos

- [x] Wazuh en Docker con la memoria limitada
- [x] Contraseñas aleatorias y puertos accesibles solo desde la LAN
- [ ] Despliegue y medición del consumo real
- [ ] Equipos reales de la red como agentes
- [ ] Ataque controlado, alerta e informe del incidente
- [ ] Integración de un honeypot Cowrie y de un analizador de logs propio

## Contenido

| Ruta | Función |
|---|---|
| [docs/despliegue.md](docs/despliegue.md) | Arquitectura, pasos, seguridad y decisiones |
| [scripts/install-docker.sh](scripts/install-docker.sh) | Instala Docker y limita sus puertos a la LAN |
| [wazuh/](wazuh/) | Configuración, primer arranque y comprobación |

## Privacidad

Los datos proceden de una red real. En este repositorio solo se publican resultados anonimizados, nunca credenciales ni logs completos.
