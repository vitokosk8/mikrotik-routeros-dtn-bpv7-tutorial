# Capítulo 2: Primer bundle entre dos nodos

[Read in English](README.md) · [Anterior: capítulo 1](../01-routeros-deployment/README.es.md) · [Índice](../../README.es.md)

Este capítulo envía el primer bundle del Bundle Protocol versión 7 de `node1` a `node2` y comprueba que llega.
También presenta el vocabulario que usa el resto del tutorial.

## 1. Conceptos

Un **bundle** es la unidad de datos del Bundle Protocol. A diferencia de un paquete IP, está pensado para
sobrevivir a retrasos largos y enlaces intermitentes: un nodo guarda el bundle hasta que puede reenviarlo, y el
bundle conserva su propio tiempo de vida e identificadores.

En este capítulo aparecen tres términos:

- **Endpoint ID (EID)**: la dirección de una aplicación, por ejemplo `dtn://node2/incoming`. El formato se describe
  en la [RFC 9171, sección 4.2.5](https://www.rfc-editor.org/rfc/rfc9171.html#name-endpoint-id).
- **Node ID**: el nombre de un nodo, por ejemplo `dtn://node1/`.
- **Lifetime** (tiempo de vida): cuánto tiempo sigue válido un bundle. `dtnsend` usa 3600 segundos por defecto.

## 2. Requisitos previos

El capítulo 1 debe estar terminado: los dos contenedores en marcha y `dtnquery peers` mostrando el otro nodo.

## 3. Arrancar el receptor en node2

Abre una shell en `dtn-node-2`:

```
/container shell [find name=dtn-node-2]
```

Arranca el receptor en el endpoint `incoming`. Espera bundles dirigidos a `dtn://node2/incoming`:

```
dtnrecv -v -e incoming
```

## 4. Enviar desde node1

En una segunda terminal, abre una shell en `dtn-node-1`:

```
/container shell [find name=dtn-node-1]
```

Envía un mensaje de prueba desde `dtn://node1` a `dtn://node2/incoming`:

```
echo "hola desde node1" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
```

El emisor lee el payload de la entrada estándar. La opción `-s` fija el EID de origen y `-r` el de destino.

## 5. Comprobar el resultado

En node2, `dtnrecv` debería mostrar el payload `hola desde node1`. Si no aparece, espera unos segundos y vuelve a
ejecutarlo. Los bundles se guardan hasta que se entregan, así que un receptor que llega tarde también los recibe.

Lee el bundle con más detalle:

```
dtnrecv -v -e incoming -x
```

La opción `-x` imprime el bundle completo en hexadecimal. Compara esa salida con la estructura descrita en la
[RFC 9171, sección 4](https://www.rfc-editor.org/rfc/rfc9171.html#name-bundle-format). El capítulo 4 la decodifica
campo a campo.

## 6. Inspeccionar los almacenes

Comprueba lo que guarda cada daemon. Antes ejecuta `dtnquery -h`, porque los subcomandos dependen de la versión.
Los subcomandos `store` y `bundles` listan los bundles que guarda el daemon local:

```
dtnquery -h
dtnquery store
```

## 7. Solución de problemas

| Síntoma | Causa probable |
|---------|----------------|
| `dtnrecv` no devuelve nada | El emisor usó otro destino. Revisa el EID con `dtnquery eids` en node2. |
| `dtnsend` no puede conectar | El `dtnd` local no está en marcha. Revisa el log de ese contenedor. |
| El mensaje aparece en node1 en lugar de node2 | Se intercambiaron `-s` y `-r`. |
| El bundle nunca sale de node1 | El peer no está conectado. Repite `dtnquery peers` del capítulo 1. |

## Siguiente capítulo

El capítulo 3 explica por qué existe DTN y cómo el almacenamiento y reenvío gestiona los enlaces que no siempre están activos.
