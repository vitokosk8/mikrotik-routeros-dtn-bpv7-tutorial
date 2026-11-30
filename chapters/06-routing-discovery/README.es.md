# Capítulo 6: Enrutamiento y descubrimiento de vecinos

[Read in English](README.md) · [Anterior: capítulo 5](../05-convergence-layers/README.es.md) · [Índice](../../README.es.md)

El capítulo 5 movió un bundle por un enlace. Este capítulo trata dos preguntas que van antes: qué vecino debe recibir
un bundle, y cómo un nodo sabe quiénes son sus vecinos.

## 1. El enrutamiento queda fuera del protocolo

El Bundle Protocol define el bundle, su procesamiento y sus servicios, pero no define cómo elegir una ruta. La RFC 9171
indica que su especificación no aborda el algoritmo de cálculo de rutas del bundle, ni los mecanismos para llenar las
bases de información de enrutamiento de los nodos. Véase la
[RFC 9171, sección 1](https://www.rfc-editor.org/rfc/rfc9171.html#name-introduction).

Es una separación deliberada. El enrutamiento en una red tolerante a retrasos depende del entorno, así que cada
implementación elige su estrategia. La opción `-r` de `dtnd` selecciona una.

## 2. Estrategias de enrutamiento en dtn7-rs

La opción `-r` acepta estos valores, según muestra `dtnd --help` en el capítulo 5:

- **epidemic**: el nodo reenvía el bundle a cada vecino que no lo tenga. Es la que usan los contenedores del capítulo 1.
- **flooding**: parecida en espíritu a epidemic, ofrecida como estrategia aparte.
- **sprayandwait**: el nodo entrega un número limitado de copias a sus vecinos y conserva el resto. La opción de
  enrutamiento `sprayandwait.num_copies` controla ese número. Se configura con `-R`.
- **static**: las rutas se leen de un archivo, indicado con la opción `static.routes` de `-R`.
- **sink**: estrategia para un nodo que actúa como destino final de los bundles.
- **external**: las decisiones de enrutamiento las toma un proceso externo.

El compromiso es claro. Epidemic entrega rápido, pero usa mucho almacenamiento y ancho de banda. Spray-and-wait limita
el número de copias. El enrutamiento estático es predecible, pero no se adapta cuando cambian los enlaces.

## 3. Descubrimiento de vecinos

El descubrimiento de vecinos permite a un nodo encontrar a sus vecinos sin configuración. El daemon envía balizas a un
grupo multicast y escucha las de los demás. En el log del capítulo 1 se ven los valores por defecto:

- Destino de descubrimiento `224.0.0.26`, puerto `3003`.
- La opción `-i` fija el intervalo de descubrimiento. La opción `-b` anuncia el periodo de las balizas.
- La opción `--disable_nd` desactiva el descubrimiento.

El descubrimiento es la razón por la que algunos peers aparecen como `Dynamic` en `dtnquery peers`. Los peers estáticos,
añadidos con `-s`, se configuran a mano. El campo `con_type` indica de qué tipo es cada peer.

## 4. Ejercicio: peers estáticos y dinámicos

1. En la shell de `dtn-node-1`, ejecuta `dtnquery peers`. Anota el valor de `con_type` de `node2`.

2. Compara los dos tipos de peer. Un peer estático aparece en la opción `-s` del `cmd` del capítulo 1. Un peer dinámico
   se aprendió de una baliza. Comprueba el comando del contenedor con:

   ```
   /container print detail where name=dtn-node-1
   ```

3. Quita el peer estático, deja activado el descubrimiento y comprueba que `node2` sigue apareciendo. En el `cmd` de
   `dtn-node-1`, elimina la opción `-s` y reinicia el contenedor. Para que funcione, `node2` debe ser alcanzable en el
   grupo multicast. Si el descubrimiento no lo encuentra, el peer estático es necesario, y eso responde a la pregunta de
   por qué estaba ahí.

4. Mide cuánto dura un peer después de desaparecer. Para `dtn-node-2` y revisa `dtnquery peers` en `dtn-node-1` cada 10
   segundos. La opción `-p` fija el tiempo de espera de un peer, `20s` por defecto. Compara el tiempo que tarda en
   eliminarse con ese valor. Cambia a `-p 5s` en el `cmd` y repite la prueba.

Anota lo que observas en cada paso. El tiempo de espera de los peers y el intervalo de descubrimiento determinan con qué
rapidez un nodo detecta un cambio en sus vecinos.

## Siguiente capítulo

El capítulo 7 captura el tráfico de los intercambios de los capítulos 2 a 6, y explica cómo leerlo.
