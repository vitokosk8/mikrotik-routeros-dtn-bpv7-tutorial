# Capítulo 7: Capturas de tráfico y análisis

[Read in English](README.md) · [Anterior: capítulo 6](../06-routing-discovery/README.es.md) · [Índice](../../README.es.md)

Los capítulos anteriores describieron el protocolo y lo pusieron en marcha. Este capítulo captura el tráfico entre los dos
nodos, para ver los bytes que los capítulos anteriores solo describían. Tiene dos ejemplos resueltos: uno para el adaptador
MTCP (`-C mtcp`) y otro para el adaptador TCP (`-C tcp`), que habla TCPCLv4.

## 1. Qué vas a capturar

Cada nodo escucha en el puerto de su adaptador, y cada contenedor está conectado a su propia interfaz veth:

| Adaptador | Puerto | Especificación |
|-----------|--------|----------------|
| `mtcp` | 16162 | Borrador de Internet (capítulo 5) |
| `tcp` | 4556 | TCPCLv4, RFC 9174 (capítulo 5) |

## 2. Configurar el sniffer de paquetes de RouterOS

El sniffer de paquetes de RouterOS se ejecuta en el router y escribe archivos pcapng, el formato que lee Wireshark. El
manual describe el flujo básico: [sniffer de paquetes, RouterOS 7](https://manual.mikrotik.com/docs/7.25/diagnostics-monitoring-and-troubleshooting/packet-sniffer).

Define el archivo y el filtro de puerto, y arranca el sniffer:

```
/tool sniffer set file-limit=10000KiB file-name=mtcp-node1.pcap filter-port=16162
/tool sniffer start
```

Páralo cuando termine el intercambio:

```
/tool sniffer stop
```

Tres puntos importan para las capturas que hagas:

- **Arranca el sniffer antes que los contenedores.** Una captura que empieza cuando la conexión TCP ya está abierta no
  tiene saludo ni cabecera de contacto. La captura MTCP del apartado 4 empezó así, por eso comienza con datos. Si arrancas
  primero el sniffer, ves cómo se establecen la conexión y la sesión.
- **El sniffer graba todas las interfaces, así que cada paquete aparece dos veces.** Sin la opción `interface=`, RouterOS
  graba los sentidos de recepción y de transmisión de cada interfaz veth. Un paquete que sale de `node1` se graba una vez
  en `veth-dtn-node1` (transmisión) y otra en `veth-dtn-node2` (recepción). Las dos capturas de este capítulo lo muestran:
  cada paquete aparece dos veces con los mismos bytes. Conserva las dos copias, o filtra en Wireshark por el nombre de la
  interfaz que aparece en los detalles del paquete.
- **Dónde se guarda el archivo.** Un nombre sin prefijo de disco se escribe en el almacenamiento interno, que es pequeño.
  Añade el nombre del disco USB, por ejemplo `usb2/mtcp-node1.pcap`, si lo prefieres. Comprueba el nombre con `/disk print`.

Cada `start` sobrescribe el archivo. El ajuste `file-limit` evita que el archivo crezca más allá del límite. Si la captura
se corta pronto, revisa el tamaño del archivo y sube el límite.

Confirma que el archivo existe y cópialo a tu ordenador, por ejemplo con el explorador de archivos de Winbox:

```
/file print where name~"mtcp-node1"
```

## 3. Capturas de referencia en este repositorio

Las capturas usadas en este capítulo están en la carpeta `captures/`. Puedes abrirlas en Wireshark sin ejecutar el
laboratorio.

| Archivo | Adaptador | Contenido | Producida en este laboratorio |
|---------|-----------|-----------|-------------------------------|
| `captures/mtcp-node1.pcap` | MTCP, puerto 16162 | Dos bundles enviados desde `node1`: `hola desde node1` y `otro mensaje enviado` | Sí |
| `captures/tcpclv4-node1.pcap` | TCPCLv4, puerto 4556 | Una sesión: cabeceras de contacto, `SESS_INIT`, una transferencia y su confirmación | Sí |
| `captures/other-implementation-tcpclv3-bpv6.pcapng` | TCPCLv3 con BPv6 | Una transferencia de otra implementación, usada para comparar | No |

El archivo subido para la prueba TCPCLv4 se llamaba `mtcp-test.pcap`. Su contenido es TCPCLv4, no MTCP, así que se renombró.

El tercer archivo usa BPv6, que dtn7-rs no habla. Está para mostrar cómo se ve otra versión en el cable. El apartado 6
lo compara con la captura TCPCLv4.

## 4. Ejemplo A: MTCP

### 4.1 Reproducir la captura

1. Pon los dos contenedores en el adaptador MTCP, como en el capítulo 1, si no lo están ya:

   ```
   /container stop [find name=dtn-node-1]
   /container stop [find name=dtn-node-2]
   /container set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C mtcp:port=16162:bind=0.0.0.0 -e incoming -s mtcp://172.16.76.102:16162/node2"
   /container set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C mtcp:port=16162:bind=0.0.0.0 -e incoming -s mtcp://172.16.76.101:16162/node1"
   ```

2. Arranca el sniffer y después los contenedores:

   ```
   /tool sniffer set file-limit=10000KiB file-name=mtcp-node1.pcap filter-port=16162
   /tool sniffer start
   /container start [find name=dtn-node-1]
   /container start [find name=dtn-node-2]
   ```

3. En la shell de `dtn-node-2`, arranca el receptor:

   ```
   dtnrecv -v -e incoming
   ```

4. En la shell de `dtn-node-1`, envía los dos mensajes. Cada llamada a `dtnsend` crea un bundle:

   ```
   echo "hola desde node1" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
   echo "otro mensaje enviado" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
   ```

5. Para el sniffer con `/tool sniffer stop`.

### 4.2 Qué contiene la captura

| Paquetes | Dirección | Bytes | Contenido |
|----------|-----------|-------|-----------|
| 1, 2 | `node1` a `node2` | 119 | Trama MTCP `58 75`, 117 bytes, con el bundle `hola desde node1` |
| 3, 4 | `node2` a `node1` | 0 | Solo ACK de TCP |
| 5, 6 | `node1` a `node2` | 123 | Trama MTCP `58 79`, 121 bytes, con el bundle `otro mensaje enviado` |
| 7, 8 | `node2` a `node1` | 0 | Solo ACK de TCP |

Los paquetes 1 y 2 son idénticos, lo mismo que 3 y 4, y así sucesivamente: el sniffer grabó cada uno en las dos
interfaces. La captura empieza con datos, no con el saludo TCP, porque la conexión ya estaba abierta cuando arrancó el
sniffer. El apartado 2 explica cómo evitarlo.

Fíjate en lo que falta: no hay cabecera de contacto, ni mensaje de sesión, ni respuesta del receptor salvo los ACK de TCP.
El bundle es lo primero que se envía por la conexión.

### 4.3 Desglose de la primera trama MTCP

El paquete 1 tiene 119 bytes. El bundle que contiene empieza en el byte 2:

| Bytes | Significado |
|-------|-------------|
| `58 75` | Cabecera de byte string CBOR, longitud 117. Es la envoltura de la trama MTCP tal como la leemos de los bytes; no la hemos comprobado con el borrador. |
| `9f` | Array de longitud indefinida: el bundle |
| `88` | Bloque primario, 8 elementos |
| `07` | Versión del bundle 7 |
| `1a 00 02 00 04` | Flags de procesamiento, `0x00020004` |
| `00` | Tipo de CRC 0: sin CRC |
| `82 01 70 ...` | Destino `dtn://node2/incoming` (16 caracteres) |
| `82 01 68 ...` | Origen `dtn://node1/` |
| `82 01 68 ...` | Report-to `dtn://node1/` |
| `82 1b ... 00` | Timestamp de creación: tiempo DTN en milisegundos, secuencia 0 |
| `1a 00 36 ee 80` | Lifetime, 3600000 ms (una hora) |
| `85 06 03 00 00 4b ...` | Bloque de tipo 6, nodo previo, con datos `dtn://node1/` |
| `85 0a 02 00 00 44 82 18 20 01` | Bloque de tipo 10, cuenta de saltos: límite 32, cuenta 1 |
| `85 01 01 00 00 51 ...` | Bloque de tipo 1, payload: 17 bytes, `hola desde node1` seguido de un salto de línea |
| `ff` | Corte: fin del array de longitud indefinida |

Compara esta tabla con el bundle que decodificaste en el capítulo 4. Los campos son los mismos; solo la envoltura es nueva.
El segundo paquete tiene la misma estructura. Su payload son 21 bytes, `otro mensaje enviado` y un salto de línea.

### 4.4 Qué comprobar en Wireshark

- Filtra por el puerto MTCP: `tcp.port == 16162`.
- Sigue el flujo TCP: haz clic derecho sobre un paquete y elige **Seguir → Flujo TCP**.
- Usa **Editar → Buscar paquete**, elige **Cadena de texto** y busca `hola desde node1`. Wireshark localiza los bytes.
- Decodifica el bundle con el disector Lua de `tools/bpv7_mtcp.lua`, descrito en el apartado 7.

## 5. Ejemplo B: TCPCLv4

### 5.1 Reproducir la captura

1. Pon los dos contenedores en el adaptador TCP, como en el capítulo 5, apartado 5:

   ```
   /container stop [find name=dtn-node-1]
   /container stop [find name=dtn-node-2]
   /container set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C tcp:port=4556 -e incoming -s tcp://172.16.76.102:4556/node2"
   /container set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C tcp:port=4556 -e incoming -s tcp://172.16.76.101:4556/node1"
   ```

2. Arranca el sniffer y después los contenedores:

   ```
   /tool sniffer set file-limit=10000KiB file-name=tcpclv4-node1.pcap filter-port=4556
   /tool sniffer start
   /container start [find name=dtn-node-1]
   /container start [find name=dtn-node-2]
   ```

3. Comprueba que los pares están conectados, desde la shell de `dtn-node-1`:

   ```
   dtnquery peers
   ```

4. Arranca el receptor en `dtn-node-2` y envía desde `dtn-node-1`:

   ```
   dtnrecv -v -e incoming
   echo "hola bpv7 tcp" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
   ```

5. Para el sniffer con `/tool sniffer stop`.

La captura del repositorio se paró con la sesión todavía abierta. No tiene `SESS_TERM` ni FIN de TCP. Para capturar la
sesión completa, para los contenedores antes que el sniffer. Es un ejercicio del apartado 8.

### 5.2 La secuencia de mensajes

La captura tiene 30 paquetes. Cada mensaje está grabado dos veces, una por cada interfaz veth, como explica el apartado 2.

| Paquetes | Dirección | Mensaje | Significado |
|----------|-----------|---------|-------------|
| 1 a 6 | ambos | Saludo TCP y ACK | Se abre la conexión |
| 7, 8 | `node1` a `node2` | Cabecera de contacto, versión 4 | `node1` anuncia TCPCLv4 |
| 11, 12 | `node2` a `node1` | Cabecera de contacto, versión 4 | `node2` responde |
| 15, 16 | `node2` a `node1` | `SESS_INIT`, ID de nodo `dtn://node2/` | Parámetros de sesión de `node2` |
| 19, 20 | `node1` a `node2` | `SESS_INIT`, ID de nodo `dtn://node1/` | Parámetros de sesión de `node1` |
| 23, 24 | `node1` a `node2` | `XFER_SEGMENT`, transferencia 1, 114 bytes | El bundle |
| 27, 28 | `node2` a `node1` | `XFER_ACK`, transferencia 1, 114 bytes | `node2` confirma la recepción |
| 9, 10, 13, 14, 17, 18, 21, 22, 25, 26, 29, 30 | ambos | Solo ACK de TCP | Confirman los datos a nivel TCP |

Cada mensaje TCPCLv4 es un payload TCP. Los paquetes ACK de TCP no llevan ningún mensaje TCPCL. Por eso hay más paquetes
que mensajes.

### 5.3 La cabecera de contacto

El paquete 7 empieza con los bytes `64 74 6e 21 04 00`:

| Bytes | Campo | Valor |
|-------|-------|-------|
| `64 74 6e 21` | Magic | `dtn!` |
| `04` | Versión | 4 |
| `00` | Flags | Ninguno activo, así que `CAN_TLS` vale 0 |

La cabecera no tiene EID. El ID de nodo llega después, en `SESS_INIT`.

### 5.4 SESS_INIT

El paquete 15, enviado por `node2`, tiene 37 bytes:

| Bytes | Campo | Valor |
|-------|-------|-------|
| `07` | Tipo | `SESS_INIT` |
| `00 1e` | Intervalo de keepalive | 30 segundos |
| `00 00 00 00 00 00 fa 00` | Segment MRU | 64000 octetos |
| `00 00 00 00 00 00 fa 00` | Transfer MRU | 64000 octetos |
| `00 0c` | Longitud del ID de nodo | 12 |
| `64 74 6e 3a 2f 2f 6e 6f 64 65 32 2f` | ID de nodo | `dtn://node2/` |
| `00 00 00 00` | Longitud de los elementos de extensión de sesión | 0 |

La suma cuadra: 1 + 2 + 8 + 8 + 2 + 12 + 4 = 37 bytes.

### 5.5 XFER_SEGMENT: el bundle

El paquete 23 es `node1` enviando el bundle. Tiene 136 bytes:

| Desplazamiento | Bytes | Campo | Valor |
|----------------|-------|-------|-------|
| 0 | `01` | Tipo | `XFER_SEGMENT` |
| 1 | `03` | Flags | `START` y `END`, así que todo el bundle es un único segmento |
| 2 a 9 | `00 00 00 00 00 00 00 01` | ID de transferencia | 1 |
| 10 a 13 | `00 00 00 00` | Longitud de los elementos de extensión | 0 |
| 14 a 21 | `00 00 00 00 00 00 00 72` | Longitud de datos | 114 |
| 22 a 135 | `9f 88 07 ...` | Datos | Un bundle BPv7 |

La cabecera ocupa 22 bytes y los datos 114, que suman los 136 bytes del paquete. Los datos empiezan con `9f 88 07`, el mismo
inicio que decodificaste en el capítulo 4. Dentro está `hola bpv7 tcp` y un salto de línea.

### 5.6 XFER_ACK: la confirmación

El paquete 27 es `node2` confirmando la transferencia. Tiene 18 bytes:

| Desplazamiento | Bytes | Campo | Valor |
|----------------|-------|-------|-------|
| 0 | `02` | Tipo | `XFER_ACK` |
| 1 | `00` | Flags | `0x00` |
| 2 a 9 | `00 00 00 00 00 00 00 01` | ID de transferencia | 1 |
| 10 a 17 | `00 00 00 00 00 00 00 72` | Longitud reconocida | 114 |

La longitud reconocida coincide con la longitud de datos del paquete 23, así que el receptor recibió el bundle completo.

**Una diferencia que conviene comprobar.** La RFC 9174 dice que los flags de un XFER_ACK reflejan los flags del segmento
que confirma. El segmento del paquete 23 tiene flags `0x03`, pero la confirmación lleva `0x00`. Es una observación de una
única captura de dtn7-rs versión 0.21.0. Todavía no es un error confirmado: revisa el texto de la RFC y la versión de la
implementación antes de reportarlo.

### 5.7 Comparación con la captura MTCP

| Característica | MTCP (ejemplo A) | TCPCLv4 (ejemplo B) |
|----------------|------------------|---------------------|
| Puerto | 16162 | 4556 |
| Cabecera de contacto | No | Sí, `dtn!` versión 4 |
| Parámetros de sesión | No | `SESS_INIT` en ambos sentidos |
| Encuadre del bundle | Byte string CBOR alrededor del bundle | `XFER_SEGMENT` con ID de transferencia y longitud |
| Confirmación | Solo ACK de TCP | `XFER_ACK` con el ID de transferencia y la longitud reconocida |
| Fin de sesión | No aparece en la captura | No aparece en la captura (ver apartado 8) |

## 6. Referencia: una captura TCPCLv3 con BPv6

El archivo `captures/other-implementation-tcpclv3-bpv6.pcapng` es de otra implementación. No forma parte del
laboratorio. Muestra cómo se ve el mismo saludo en una versión anterior.

- La cabecera de contacto es `64 74 6e 21 03 01 00 0f 07` seguido del texto `ipn:1.0`. La versión 3 lleva el EID dentro de
  la cabecera de contacto; la versión 4 no.
- El primer bundle empieza por `06`, la versión de BPv6. Un bundle BPv7 de dtn7-rs empieza por `9f 88 07`: el array
  indefinido, el bloque primario de 8 elementos y después la versión 7.
- Los bundles usan el esquema `ipn`, con números de nodo y de servicio.

Usa esta captura para ver cómo es en el cable un byte de versión distinto de 4.

## 7. Wireshark: qué decodifica

Las diapositivas de Brian Sipos del grupo de trabajo DTN del IETF 112 describen disectores de Wireshark para [BPv7, TCPCLv4 y TCPCLv3](https://datatracker.ietf.org/meeting/112/materials/slides-112-dtn-bpv7-wireshark-dissectors-00).
Según esas diapositivas, el disector TCPCL cubre TCPCLv3 y TCPCLv4, y el disector de bundles maneja BPv7.
Las diapositivas son de 2021, así que comprueba que tu versión de Wireshark los incluye. La versión 3.6 o posterior debería
hacerlo.

Tres límites que conviene tener presentes:

- El disector TCPCL integrado necesita la cabecera de contacto. Una captura que empieza más tarde no se puede decodificar
  como TCPCL, por eso el apartado 2 te pide arrancar el sniffer primero.
- Los disectores integrados no cubren MTCP, que es un borrador de Internet. Para capturas MTCP, usa el disector Lua de
  `tools/bpv7_mtcp.lua`.
- El disector Lua se probó contra las tramas MTCP de la captura con un mock de la API de Wireshark escrito en Lua, no dentro
  de Wireshark. Si no muestra el bundle, copia el error de la consola Lua.

Para instalar el disector Lua:

1. Copia `tools/bpv7_mtcp.lua` a tu carpeta personal de plugins de Wireshark. **Ayuda → Acerca de Wireshark → Carpetas**
   muestra la ruta.
2. Reinicia Wireshark.
3. Abre `captures/mtcp-node1.pcap`. Las tramas MTCP aparecen como **Bundle Protocol v7 (MTCP frame)**.

## 8. Ejercicios

1. **Reproduce la captura MTCP.** Sigue el apartado 4.1. Compara tu archivo con `captures/mtcp-node1.pcap`: los mismos
   dos bundles, en el mismo orden, con los mismos payloads.
2. **Reproduce la captura TCPCLv4.** Sigue el apartado 5.1. Comprueba que ves las cabeceras de contacto con versión 4,
   dos mensajes `SESS_INIT`, un `XFER_SEGMENT` y un `XFER_ACK` con la misma longitud reconocida.
3. **Captura la sesión completa.** Para los contenedores antes de parar el sniffer. Busca `SESS_TERM` y los paquetes FIN
   de TCP que cierran la conexión. Anota el tipo de mensaje y el código de motivo.
4. **Encuentra una diferencia en el cable.** Usa la tabla del apartado 5.7 y escribe una diferencia que veas en los bytes,
   y una cosa que las capturas no te muestren.

## 9. Solución de problemas

| Síntoma | Causa probable |
|---------|----------------|
| El archivo de captura está vacío | El filtro no coincide. Revisa `filter-port` y que los contenedores usen ese adaptador. |
| El archivo se corta | Se alcanzó `file-limit`. Súbelo y vuelve a capturar. |
| La captura empieza con datos, sin saludo | El sniffer arrancó después de abrirse la conexión. Arráncalo antes que los contenedores. |
| Cada paquete aparece dos veces | Es lo esperado. El sniffer graba los dos sentidos de cada interfaz veth. Conserva una copia, o filtra por interfaz en Wireshark. |
| Wireshark solo muestra TCP | Falta la cabecera de contacto, o el adaptador no usa un puerto que Wireshark decodifica. Arranca el sniffer antes que los contenedores. |
| Los bytes del bundle no coinciden con el capítulo 4 | Comprueba que lees el mensaje correcto: el bundle empieza después del byte de tipo, los flags y la cabecera de transferencia. |

## Próximos pasos

Este es el último capítulo de la parte de protocolo. Revisa los capítulos anteriores, comprueba que cada comando funciona en tu
router y anota cualquier paso que no coincida con lo escrito aquí.
