# Capítulo 1: Despliegue en RouterOS

[Read in English](README.md) · [Volver al índice](../../README.es.md)

Este capítulo despliega dos nodos DTN como contenedores en un mismo dispositivo MikroTik. Ambos nodos usan la
imagen [dtn7-rs-alpine](https://github.com/vitokosk8/dtn7-rs-alpine) y se comunican por MTCP.

Al terminar tendrás:

- Dos interfaces veth con direcciones IP fijas.
- Dos daemons `dtnd` en marcha, `node1` y `node2`.
- La confirmación de que los dos daemons se ven como peers.

## 1. Hardware y requisitos

Este tutorial se probó con un [MikroTik hAP ax³ (C53UiG+5HPaxD2HPaxD)](https://mikrotik.com/product/hap_ax3),
con una memoria USB de 64 GB como almacenamiento externo. El router tiene una CPU ARM de 64 bits con cuatro
núcleos, 1 GB de RAM y 128 MB de NAND interna. Su manual está en [manual.mikrotik.com/hardware/hap-ax-3](https://manual.mikrotik.com/hardware/hap-ax-3).

El almacenamiento interno es pequeño: una vez instalado RouterOS y sus paquetes, queda poco espacio para
contenedores. Por eso las capas y los directorios raíz de los contenedores van en la memoria USB.

Antes de empezar, comprueba la arquitectura de CPU que informa RouterOS. La imagen del contenedor debe coincidir
con ella:

```
/system resource print
```

Mira `architecture-name`. En este router aparece `arm64`, que es la arquitectura que publica la imagen. Si tu
router informa otra arquitectura, la descarga falla con `no manifest found for this architecture`.

También necesitas:

- El paquete `container` instalado. Compruébalo con `/system package print`.
- El modo contenedor activado. Requiere acceso físico al dispositivo y viene desactivado por defecto
  ([documentación de contenedores de MikroTik](https://manual.mikrotik.com/docs/containers/)).
- La memoria USB montada como disco. Compruébalo con `/disk print`.

## 2. Interfaces veth

Cada contenedor tiene su propia interfaz veth con una dirección fija. Las direcciones importan: los peers
estáticos del paso 4 apuntan a ellas, y un cambio de dirección rompería la comunicación.

```
/interface veth
add address=172.16.76.101/32 comment=dtn-node1 dhcp=yes gateway="" gateway6="" name=veth-dtn-node1
add address=172.16.76.102/32 comment=dtn-node2 dhcp=yes gateway="" gateway6="" name=veth-dtn-node2
```

RouterOS asigna también una MAC a cada veth y a su contenedor. Déjalas como las genera el sistema.

## 3. Contenedores

Crea un contenedor por nodo. `root-dir` apunta a un directorio de la memoria USB, y `layer-dir` se deja vacío
para que RouterOS gestione las capas. Ajusta la ruta del disco al nombre que muestra `/disk print`.

```
/container
add check-certificate=no interface=veth-dtn-node1 layer-dir="" name=dtn-node-1 remote-image=ghcr.io/vitokosk8/dtn7-rs-alpine:latest root-dir=/dtn-node
add check-certificate=no interface=veth-dtn-node2 layer-dir="" name=dtn-node-2 remote-image=ghcr.io/vitokosk8/dtn7-rs-alpine:latest root-dir=/dtn-node2
```

Espera a que termine la descarga. En el log debe aparecer `download/extract done`. Comprueba el estado con:

```
/container print
```

## 4. Configurar los daemons

El entrypoint de la imagen es `dtnd`, así que la propiedad `cmd` contiene sus opciones. La opción `-s` añade el
otro nodo como peer estático.

```
/container
set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C mtcp:port=16162:bind=0.0.0.0 -e incoming -s mtcp://172.16.76.101:16162/node2"
set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C mtcp:port=16162:bind=0.0.0.0 -e incoming -s mtcp://172.16.76.102:16162/node1"
```

Arranca los dos contenedores:

```
/container start [find name=dtn-node-1]
/container start [find name=dtn-node-2]
```

Opciones usadas:

| Opción | Significado |
|--------|-------------|
| `-n` | Nombre local del nodo, que da el ID `dtn://node1/` |
| `-r epidemic` | Algoritmo de enrutamiento (se explica en el capítulo 6) |
| `-C mtcp:port=16162:bind=0.0.0.0` | Activa la capa de convergencia MTCP en el puerto 16162 |
| `-e incoming` | Registra el endpoint de aplicación `dtn://<nodo>/incoming` |
| `-s mtcp://IP:PUERTO/NODO` | Peer estático |

## 5. Comprobar los daemons

Abre una shell en cada contenedor:

```
/container shell [find name=dtn-node-1]
```

Dentro de la shell, lista los peers que conoce el daemon:

```
dtnquery peers
```

Deberías ver `node2` con `"cla_list": [["mtcp", 16162]]` y `"fails": 0`. Repite la comprobación en `dtn-node-2`
para ver `node1`.

Si el peer no aparece, revisa el log del contenedor:

```
/log print where topics~"container"
```

## 6. Solución de problemas

| Síntoma | Causa probable |
|---------|----------------|
| `fetch manifest failed: no manifest found for this architecture` | La arquitectura de CPU del router no está en la imagen. Revisa `/system resource print`. |
| `remote-image` con caracteres extraños o saltos de línea | Pega el comando en una sola línea. |
| `No CLAs configured!` en el log | No se aplicó el `cmd`. Para el contenedor, configura `cmd` y arráncalo de nuevo. |
| `error joining multicast v4 group: No such device` | El descubrimiento de vecinos arrancó sin CLA configurada. Aplica el `cmd` del paso 4. |
| El peer muestra una IP distinta a la configurada | La dirección es dinámica. Revisa las veth del paso 2. |

## Siguiente capítulo

El capítulo 2 envía el primer bundle desde `node1` a `dtn://node2/incoming` y comprueba que llega.
