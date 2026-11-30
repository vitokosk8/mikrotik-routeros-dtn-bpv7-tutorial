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

| Adaptador | Especificación | Uso en este tutorial |
|-----------|----------------|----------------------|
| TCP Convergence Layer versión 4 (TCPCLv4) | [RFC 9174](https://www.rfc-editor.org/rfc/rfc9174.html) | Capítulo 5, sección 4 |
| MTCP (Minimal TCP) | Borrador de Internet `draft-ietf-dtn-mtcpcl`, no es una RFC | Capítulos 1 a 4 |

MTCP es el adaptador que usan los contenedores. Es un diseño más simple que es anterior a TCPCLv4. El borrador no es
una RFC, así que el protocolo podría cambiar. El adaptador de la RFC 9174 es el estándar que conviene aprender.

## 3. TCPCLv4 en resumen

La [RFC 9174](https://www.rfc-editor.org/rfc/rfc9174.html) describe la capa de convergencia TCP para DTN. Resuelve
problemas de implementación de su predecesora, TCPCL versión 3, definida en la
[RFC 7242](https://www.rfc-editor.org/rfc/rfc7242.html), y actualiza los requisitos de BPv7.

El protocolo funciona en fases:

1. **Conexión TCP.** Se abre una conexión TCP normal entre los pares.
2. **Cabecera de contacto.** Ambos lados intercambian una cabecera de contacto para acordar la versión de TCPCL y
   decidir si usan TLS.
3. **Sesión.** Tras la configuración, el protocolo es simétrico. Cualquiera de los pares puede enviar bundles.
4. **Terminación de la sesión.** Uno de los lados cierra la sesión de forma explícita.

La RFC se organiza en secciones que siguen estas fases: el establecimiento de sesión (sección 4), con la cabecera de
contacto (4.2), la cabecera de mensaje (4.5) y el mensaje de inicialización de sesión (4.6). Léelas en ese orden.

## 4. Ejercicio: comparar dos adaptadores

El objetivo es ver la diferencia entre un adaptador y el bundle, no ajustar el protocolo.

1. Comprueba qué adaptadores ofrece el daemon. En la shell de `dtn-node-1`:

   ```
   dtnd --help
   ```

   Mira la opción `-C`. La ayuda lista `mtcp` y `tcp`, entre otros, con sus puertos por defecto.

2. Para los dos contenedores y cambia `-C` en cada uno al adaptador TCP, manteniendo el resto de opciones:

   ```
   /container stop [find name=dtn-node-1]
   /container stop [find name=dtn-node-2]
   /container set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C tcp:port=4556:bind=0.0.0.0 -e incoming -s tcp://172.16.76.101:4556/node2"
   /container set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C tcp:port=4556:bind=0.0.0.0 -e incoming -s tcp://172.16.76.102:4556/node1"
   /container start [find name=dtn-node-1]
   /container start [find name=dtn-node-2]
   ```

3. Repite el intercambio del capítulo 2. El bundle debería llegar del mismo modo.

4. Anota qué implementación sigue el adaptador `tcp`. Lee la documentación de `dtnd` de la versión que ejecutas. No
   des por hecho que es TCPCLv4 hasta comprobarlo. El capítulo 7 captura el tráfico de cada adaptador para que la
   diferencia se vea en el cable.

Vuelve a `-C mtcp` antes de seguir si quieres recuperar la configuración del capítulo 1.

## Siguiente capítulo

El capítulo 6 trata el enrutamiento y el descubrimiento de vecinos: cómo un nodo elige a dónde enviar un bundle y cómo
encuentra a sus vecinos.
