# Capítulo 5: Capas de convergencia

[Read in English](README.md) · [Anterior: capítulo 4](../04-bundle-structure/README.es.md) · [Índice](../../README.es.md)

Los capítulos 2 a 4 trataron el bundle como la unidad de comunicación. Este capítulo se ocupa de la capa que mueve los
bundles por un enlace real: la capa de convergencia.

## 1. El papel de una capa de convergencia

El Bundle Protocol no depende de un único transporte. Un **adaptador de capa de convergencia** (CLA) se coloca entre el
bundle y el transporte inferior. La RFC 9171 describe el CLA como una capa fina cuya función es multiplexar y
demultiplexar bundles sobre el protocolo subyacente. Véase la
[RFC 9171, sección 7](https://www.rfc-editor.org/rfc/rfc9171.html#name-services-required-of-the-con).

Esta separación permite que el mismo bundle viaje por TCP, por HTTP o por un enlace serie sin cambiar su estructura.
En el capítulo 1 configuraste `-C mtcp`, que elige el adaptador MTCP.

## 2. Dos adaptadores que vas a encontrar

| Adaptador | Especificación | Estado | Lo que mostró el laboratorio |
|-----------|----------------|--------|------------------------------|
| TCP Convergence Layer versión 4 (TCPCLv4) | [RFC 9174](https://www.rfc-editor.org/rfc/rfc9174.html) | Estándar | El adaptador `tcp` de dtn7-rs anuncia la versión 4 en su cabecera de contacto (sección 5 del capítulo 7). |
| MTCP (Minimal TCP) | Borrador de Internet `draft-ietf-dtn-mtcpcl` | Borrador, no es una RFC | El adaptador `mtcp` envía el bundle sin cabecera de contacto y sin mensajes de sesión. |

El adaptador `mtcp` es el que usaron los contenedores en los capítulos 1 a 4. Como es un borrador de Internet, el
protocolo podría cambiar. TCPCLv4 es el estándar que conviene aprender.

## 3. TCPCLv4 en detalle

La [RFC 9174](https://www.rfc-editor.org/rfc/rfc9174.html) define la capa de convergencia TCP para DTN. Sustituye a
TCPCL versión 3, definida en la [RFC 7242](https://www.rfc-editor.org/rfc/rfc7242.html).

### 3.1 Las fases de una sesión

1. **Conexión TCP.** Se abre una conexión TCP normal entre los pares.
2. **Cabecera de contacto.** Cada lado envía una cabecera de contacto de formato fijo. Indica la versión del protocolo
   y si se quiere TLS.
3. **Inicialización de sesión.** Cada lado envía un mensaje `SESS_INIT` con sus parámetros y su ID de nodo.
4. **Transferencias.** Cualquiera de los pares envía bundles, troceados en segmentos, y el receptor los confirma.
5. **Terminación de la sesión.** Uno de los lados cierra la sesión de forma explícita con `SESS_TERM`, o termina la
   conexión TCP.

El capítulo 7, sección 5, muestra una captura de estas fases, con los bytes de cada mensaje.

### 3.2 La cabecera de mensaje: un octeto, el tipo

Cada mensaje tras la cabecera de contacto empieza por una **cabecera de mensaje de un octeto**. La RFC 9174 define la
cabecera como algo que contiene solo el tipo de mensaje. La cabecera no tiene medio octeto de flags: cada mensaje
define sus propios flags después del byte de tipo.

| Byte de tipo | Mensaje | Función |
|--------------|---------|---------|
| `0x01` | XFER_SEGMENT | Transporta un segmento de un bundle |
| `0x02` | XFER_ACK | Confirma los datos de segmento recibidos |
| `0x03` | XFER_REFUSE | Rechaza una transferencia |
| `0x04` | KEEPALIVE | Indica que la conexión sigue activa |
| `0x05` | SESS_TERM | Termina la sesión |
| `0x06` | MSG_REJECT | Rechaza un mensaje que el par no puede procesar |
| `0x07` | SESS_INIT | Fija los parámetros de sesión y el ID de nodo |

Al leer una captura, el primer byte del payload TCP indica el tipo de mensaje. Si es `0x02`, el mensaje es un
XFER_ACK, independientemente de lo que parezcan el resto de bytes.

### 3.3 La cabecera de contacto

La cabecera de contacto no es un mensaje, así que no tiene byte de tipo. Es lo primero que envía cada lado, y su
longitud es siempre la misma:

| Campo | Tamaño | Valor |
|-------|--------|-------|
| Magic | 4 octetos | `64 74 6e 21`, que es `dtn!` en ASCII |
| Versión | 1 octeto | `04` para TCPCLv4 |
| Flags | 1 octeto | `CAN_TLS` es `0x01`; los bits reservados valen 0 |

La cabecera de contacto no tiene campo de EID. Los ID de nodo se envían después, en `SESS_INIT`. Esa es una diferencia
con TCPCLv3, donde el EID forma parte de la cabecera de contacto, como muestra el apartado 6 del capítulo 7.

### 3.4 SESS_INIT (tipo `0x07`)

`SESS_INIT` fija la sesión. Sus campos, en orden:

| Campo | Tamaño | Significado |
|-------|--------|-------------|
| Tipo | 1 octeto | `0x07` |
| Intervalo de keepalive | 16 bits | Segundos entre keepalives |
| Segment MRU | 64 bits | Segmento individual más grande que acepta el emisor |
| Transfer MRU | 64 bits | Bundle completo más grande que acepta el emisor |
| Longitud del ID de nodo | 16 bits | Longitud del ID de nodo que sigue |
| ID de nodo | variable | Una URI en UTF-8, por ejemplo `dtn://node2/` |
| Longitud de los elementos de extensión de sesión | 32 bits | Longitud de los elementos de extensión que siguen |

El ID de nodo es una URI. Los valores MRU limitan lo que el par puede enviar. El intervalo de keepalive indica con qué
frecuencia debe esperarse un keepalive, así que una conexión silenciosa puede detectarse.

### 3.5 XFER_SEGMENT (tipo `0x01`)

Un bundle viaja dentro de uno o más mensajes XFER_SEGMENT. Cada segmento tiene:

| Campo | Tamaño | Significado |
|-------|--------|-------------|
| Tipo | 1 octeto | `0x01` |
| Flags | 1 octeto | `END` es `0x01`, `START` es `0x02` |
| ID de transferencia | 64 bits | Identifica la transferencia del bundle |
| Longitud de los elementos de extensión de transferencia | 32 bits | Presente solo cuando `START` está activo |
| Elementos de extensión de transferencia | variable | Presentes solo cuando `START` está activo |
| Longitud de datos | 64 bits | Número de octetos de datos de este segmento |
| Datos | variable | Parte del bundle |

`START` se activa en el primer segmento de una transferencia, y `END` en el último. Un bundle que cabe en un solo
segmento tiene ambos flags activos.

### 3.6 XFER_ACK (tipo `0x02`)

El receptor confirma los datos recibidos con un XFER_ACK:

| Campo | Tamaño | Significado |
|-------|--------|-------------|
| Tipo | 1 octeto | `0x02` |
| Flags | 1 octeto | Según la RFC 9174, reflejan los flags del segmento que se confirma |
| ID de transferencia | 64 bits | La transferencia confirmada |
| Longitud reconocida | 64 bits | Suma de las longitudes de datos recibidas hasta ese momento en esa transferencia |

El apartado 5.6 del capítulo 7 muestra un XFER_ACK del laboratorio, y una diferencia entre sus flags y el texto de la RFC.

### 3.7 Los demás mensajes

| Tipo | Mensaje | Cuerpo |
|------|---------|--------|
| `0x03` | XFER_REFUSE | Código de motivo (1 octeto) e ID de transferencia (64 bits). Motivos: `0x00` desconocido, `0x02` sin recursos, `0x06` sesión en terminación. |
| `0x04` | KEEPALIVE | Sin cuerpo. El byte de tipo es el mensaje completo. |
| `0x05` | SESS_TERM | Flags (1 octeto, `REPLY` es `0x01`) y código de motivo. Motivos: `0x01` tiempo de inactividad, `0x02` versión incompatible, `0x03` ocupado, `0x04` fallo de contacto, `0x05` agotamiento de recursos. |
| `0x06` | MSG_REJECT | Código de motivo (`0x01` tipo desconocido, `0x02` no soportado, `0x03` inesperado) y una copia de la cabecera rechazada. |

## 4. MTCP en el laboratorio

La captura MTCP del capítulo 7, sección 4, tiene una forma distinta:

- No hay cabecera de contacto. El bundle es lo primero que se envía por la conexión.
- El bundle va dentro de una byte string CBOR. Los dos primeros bytes, `58 75`, son la cabecera de una byte string que
  indica la longitud de lo que sigue. Lo leemos de los bytes; no hemos comprobado el formato de trama del borrador.
- No hay mensajes de sesión ni confirmación a nivel de bundle en la captura. Solo vuelven los ACK de TCP.

El capítulo 7 compara los dos adaptadores lado a lado, para que puedas ver la diferencia en el cable.

## 5. Ejercicio: comprobar qué adaptador habla el daemon

El objetivo es ver la diferencia entre un adaptador y el bundle, no ajustar el protocolo.

1. Comprueba qué adaptadores ofrece el daemon. En la shell de `dtn-node-1`:

   ```
   dtnd --help
   ```

   Mira la opción `-C`. La ayuda lista `mtcp` y `tcp`, entre otros, con sus puertos por defecto.

2. Para los dos contenedores y cambia `-C` en cada uno al adaptador TCP, manteniendo el resto de opciones. Estos son
   los comandos que produjeron la captura TCPCLv4 del capítulo 7:

   ```
   /container stop [find name=dtn-node-1]
   /container stop [find name=dtn-node-2]
   /container set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C tcp:port=4556 -e incoming -s tcp://172.16.76.102:4556/node2"
   /container set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C tcp:port=4556 -e incoming -s tcp://172.16.76.101:4556/node1"
   /container start [find name=dtn-node-1]
   /container start [find name=dtn-node-2]
   ```

3. Repite el intercambio del capítulo 2. El bundle debería llegar del mismo modo.

4. Captura el intercambio con el procedimiento del capítulo 7, sección 2. Los primeros bytes tras el saludo TCP deberían
   ser `64 74 6e 21 04`. Un byte de versión `04` significa que el adaptador `tcp` habla TCPCLv4.

Vuelve a `-C mtcp` antes de seguir si quieres recuperar la configuración del capítulo 1.

## Siguiente capítulo

El capítulo 6 trata el enrutamiento y el descubrimiento de vecinos: cómo un nodo elige a dónde enviar un bundle y cómo
encuentra a sus vecinos.
