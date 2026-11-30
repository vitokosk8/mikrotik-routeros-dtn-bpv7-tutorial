# Capítulo 3: Qué es DTN y por qué existe

[Read in English](README.md) · [Anterior: capítulo 2](../02-first-bundle/README.es.md) · [Índice](../../README.es.md)

El capítulo 2 envió un bundle entre dos nodos que estaban conectados. Este capítulo explica el problema que
Delay-Tolerant Networking (DTN) quiere resolver, y termina con un ejercicio que corta la conexión a propósito.

## 1. El problema

Los protocolos de Internet asumen que existe un camino entre emisor y receptor en el momento de enviar. TCP, por
ejemplo, necesita una conexión viva de extremo a extremo. DTN parte de otra suposición: los enlaces pueden faltar
durante periodos largos, los retrasos pueden ser grandes y variables, y quizá no haya ninguna ruta disponible.

La [RFC 4838](https://www.rfc-editor.org/rfc/rfc4838.html), que describe la arquitectura DTN, la presenta como una
arquitectura para redes tolerantes a retrasos y a interrupciones. Evolucionó de la arquitectura diseñada
originalmente para la Internet interplanetaria, y las mismas ideas sirven para otras redes: el documento cita
como ejemplo las redes de sensores con conectividad intermitente programada.

Entornos típicos:

- Espacio profundo, donde las señales tardan minutos u horas en llegar.
- Redes de sensores, cuyos nodos duermen la mayor parte del tiempo y se conectan solo en horarios previstos.
- Vehículos, drones o dispositivos móviles que se cruzan ocasionalmente dentro de alcance.
- Redes de emergencia o militares, donde la infraestructura está dañada o no existe.

## 2. Almacenar y reenviar

El mecanismo central de DTN es el almacenamiento y reenvío. Un nodo que recibe un bundle lo guarda localmente hasta
que puede reenviarlo a un vecino, o entregarlo a la aplicación de destino. La RFC lo describe como
[conmutación virtual de mensajes mediante almacenamiento y reenvío](https://www.rfc-editor.org/rfc/rfc4838.html).

Nada de la red necesita estar conectado de extremo a extremo al mismo tiempo. Cada salto solo necesita un contacto
con el siguiente nodo, y el bundle viaja en tramos de tiempo, no como una conexión continua.

## 3. Por qué bundles y no paquetes

La [RFC 4838](https://www.rfc-editor.org/rfc/rfc4838.html) recomienda usar mensajes de longitud variable, posiblemente
largos, como abstracción de comunicación, en lugar de flujos o paquetes de tamaño fijo. Un bundle es uno de esos
mensajes. Lleva sus propios metadatos, como origen, destino, tiempo de vida y momento de creación, así que cualquier
nodo que lo tenga puede decidir qué hacer sin depender del emisor.

El Bundle Protocol versión 7 que usa este tutorial se especifica en la
[RFC 9171](https://www.rfc-editor.org/rfc/rfc9171.html). El capítulo 4 explica su estructura.

## 4. Ejercicio: entrega con retraso

Este ejercicio usa los dos contenedores del capítulo 1 y corta el enlace a propósito.

1. Para `dtn-node-2`:

   ```
   /container stop [find name=dtn-node-2]
   ```

2. Desde `dtn-node-1`, envía un bundle a `dtn://node2/incoming`. Usa el mismo comando del capítulo 2:

   ```
   echo "enviado mientras node2 estaba apagado" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
   ```

3. Comprueba que node1 sigue guardando el bundle. Ejecuta `dtnquery store` en la shell de `dtn-node-1`.

4. Vuelve a arrancar `dtn-node-2`:

   ```
   /container start [find name=dtn-node-2]
   ```

   Espera a que arranque y a que `dtnquery peers` muestre de nuevo a `node1`. Puedes hacer esa comprobación desde su shell.

5. Recibe el bundle en node2:

   ```
   dtnrecv -v -e incoming
   ```

Anota lo que observas en cada paso. El bundle debería esperar en el almacén de node1 mientras node2 está apagado, y
entregarse cuando vuelva el enlace. Si no llega, revisa el tiempo de vida (3600 segundos por defecto) y el estado
de los peers con `dtnquery peers`.

## Siguiente capítulo

El capítulo 4 decodifica el bundle que enviaste, campo a campo, según la estructura de la RFC 9171.
