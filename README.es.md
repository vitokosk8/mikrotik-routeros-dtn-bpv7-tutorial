# Tutorial de DTN / BPv7 en MikroTik RouterOS

[Read in English](README.md)

Tutorial paso a paso para aprender **Delay-Tolerant Networking** y el **Bundle Protocol versión 7**
([RFC 9171](https://www.rfc-editor.org/rfc/rfc9171)), desplegando cada nodo como contenedor en MikroTik RouterOS v7.

El primer capítulo prepara el entorno. Los siguientes explican el protocolo, con capturas de tráfico y
enlaces a los RFC y borradores que lo definen.

La imagen de contenedor usada en todo el tutorial es [dtn7-rs-alpine](https://github.com/vitokosk8/dtn7-rs-alpine),
que empaqueta el daemon [dtn7-rs](https://github.com/dtn7/dtn7-rs) y sus herramientas.

## Capítulos

| # | Capítulo | Estado |
|---|----------|--------|
| 1 | [Despliegue en RouterOS](chapters/01-routeros-deployment/README.es.md) | Listo |
| 2 | [Primer bundle entre dos nodos](chapters/02-first-bundle/README.es.md) | Listo |
| 3 | [Qué es DTN y por qué existe](chapters/03-why-dtn/README.es.md) | Listo |
| 4 | [Estructura de un bundle BPv7 (RFC 9171)](chapters/04-bundle-structure/README.es.md) | Listo |
| 5 | [Capas de convergencia: MTCP y TCP CL (RFC 9174)](chapters/05-convergence-layers/README.es.md) | Listo |
| 6 | [Enrutamiento y descubrimiento de vecinos](chapters/06-routing-discovery/README.es.md) | Listo |
| 7 | [Capturas de tráfico y análisis](chapters/07-packet-captures/README.es.md) | Listo |

## Requisitos

- Hardware usado en este tutorial: [MikroTik hAP ax³ (C53UiG+5HPaxD2HPaxD)](https://mikrotik.com/product/hap_ax3),
  con una memoria USB de 64 GB como almacenamiento externo.
- Un dispositivo MikroTik con el paquete `container` instalado. Comprueba la arquitectura de CPU con `/system resource print`.
- RouterOS 7.x con el modo contenedor activado (requiere acceso físico, ver el capítulo 1).
