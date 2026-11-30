# Capítulo 4: Estructura de un bundle BPv7

[Read in English](README.md) · [Anterior: capítulo 3](../03-why-dtn/README.es.md) · [Índice](../../README.es.md)

Este capítulo decodifica el bundle enviado en el capítulo 2, campo a campo, según la estructura que define la
[RFC 9171, sección 4](https://www.rfc-editor.org/rfc/rfc9171.html#name-bundle-format).

## 1. Visión general

Un bundle es una secuencia de **bloques**. La RFC 9171 define dos tipos:

- El **bloque primario** (RFC 9171, [sección 4.3.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-primary-bundle-block)).
  Es el único bloque que tienen todos los bundles. Contiene la información de direccionamiento y de tiempo de vida.
- Los **bloques canónicos** (RFC 9171, [sección 4.3.2](https://www.rfc-editor.org/rfc/rfc9171.html#name-canonical-bundle-block-form)).
  Llevan el resto: el payload y los bloques de extensión opcionales.

El payload es un bloque canónico. Los bloques de extensión, descritos en la
[sección 4.4](https://www.rfc-editor.org/rfc/rfc9171.html#name-extension-blocks), añaden información como el nodo
previo, la edad del bundle o el contador de saltos.

## 2. La codificación

Los bundles se codifican en CBOR ([RFC 8949](https://www.rfc-editor.org/rfc/rfc8949.html)), un formato binario compacto.
Por eso la salida de `dtnrecv -x` del capítulo 2 son bytes hexadecimales y no texto legible. En la biblioteca bp7,
un bundle se codifica como un array CBOR de longitud indefinida (`9f`) que contiene los bloques.

## 3. El bloque primario

El bloque primario identifica el bundle y su tiempo de vida. Sus campos principales, según define la RFC 9171, son:

| Campo | Significado | Sección de la RFC 9171 |
|-------|-------------|------------------------|
| Versión | Versión del Bundle Protocol, `7` para BPv7 | [9.2](https://www.rfc-editor.org/rfc/rfc9171.html#name-primary-bundle-protocol-ver) |
| Flags de control de procesamiento | Propiedades del bundle, como si es un fragmento o un registro administrativo | [4.2.3](https://www.rfc-editor.org/rfc/rfc9171.html#name-bundle-processing-control-f) |
| Tipo de CRC y CRC | Comprobación de integridad del bloque primario | [4.2.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-crc-type) y [4.2.2](https://www.rfc-editor.org/rfc/rfc9171.html#name-crc) |
| EID de destino | Dónde debe entregarse el bundle, como `dtn://node2/incoming` | [4.2.5.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-endpoint-id) |
| ID de nodo de origen | El nodo que creó el bundle | [4.2.5.2](https://www.rfc-editor.org/rfc/rfc9171.html#name-node-id) |
| EID de informes | Adónde se envían los informes de estado | [4.2.5.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-endpoint-id) |
| Marca de creación | Cuándo y en qué orden se creó el bundle | [4.2.7](https://www.rfc-editor.org/rfc/rfc9171.html#name-creation-timestamp) |
| Tiempo de vida | Cuánto tiempo es válido el bundle tras su creación | [4.3.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-primary-bundle-block) |

La marca de creación combina un tiempo DTN y un número de secuencia. Juntos hacen que cada bundle sea identificable,
aunque dos bundles se creen en el mismo instante. El tiempo DTN se define en la
[sección 4.2.6](https://www.rfc-editor.org/rfc/rfc9171.html#name-dtn-time).

## 4. Los bloques canónicos

Cada bloque canónico tiene un tipo de bloque, un número de bloque, flags de control de procesamiento, un CRC y los datos
específicos de su tipo. El bloque de payload es de tipo 1. La RFC mantiene el registro de tipos de bloque.

Los flags de control de procesamiento indican a un nodo qué hacer si no puede procesar un bloque, por ejemplo si debe
descartar el bundle o conservarlo e informar del problema.

## 5. Ejercicio: leer un bundle real

1. En la shell de `dtn-node-2`, captura el bundle crudo del capítulo 2. Usa `dtnrecv` con `-x` sobre el bundle que
   enviaste antes, o envía uno nuevo con un payload conocido.

2. Copia la salida hexadecimal a un archivo en tu ordenador.

3. Decodifícala con una herramienta CBOR. En macOS sirve el paquete de Python `cbor2`:

   ```sh
   python3 -m pip install cbor2
   python3 -c "import cbor2, sys; print(cbor2.loads(bytes.fromhex(sys.stdin.read().strip())))"
   ```

   Pega la cadena hexadecimal cuando el comando la pida.

4. Localiza estos elementos en la salida decodificada:

   - El destino `dtn://node2/incoming`.
   - El origen `dtn://node1`.
   - Los bytes del payload, que deben coincidir con tu mensaje.
   - El tiempo de vida, en milisegundos. `dtnsend` usa 3600 segundos por defecto, que son 3600000.

Si la decodificación falla, la salida hexadecimal puede incluir texto extra del comando. Copia solo los caracteres hexadecimales.

## Siguiente capítulo

El capítulo 5 trata las capas de convergencia: cómo viajan los bundles entre nodos sobre MTCP, y cómo la RFC 9174 define TCP CL.
