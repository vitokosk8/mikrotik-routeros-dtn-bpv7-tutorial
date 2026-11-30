# Capítulo 7: Capturas de tráfico y análisis

[Read in English](README.md) · [Anterior: capítulo 6](../06-routing-discovery/README.es.md) · [Índice](../../README.es.md)

Los capítulos anteriores describieron el protocolo y lo pusieron en marcha. Este capítulo captura el tráfico entre los dos
nodos, para ver los bytes que los capítulos anteriores solo describían.

## 1. Qué vas a capturar

Cada nodo escucha en el puerto MTCP, `16162`, y cada contenedor está conectado a su propia interfaz veth. Una captura en la
interfaz veth de `node1` muestra lo que ese nodo envía y recibe. La captura contiene:

- El saludo TCP y el flujo TCP en el puerto `16162`.
- Los mensajes MTCP que transportan los bundles, con los bytes del bundle dentro.
- El tráfico de descubrimiento, si el descubrimiento de vecinos está activo.

## 2. Captura con el sniffer de paquetes de RouterOS

El sniffer de paquetes de RouterOS se ejecuta en el router y escribe archivos pcapng. El formato es el mismo que lee
Wireshark. El manual describe el flujo básico: [sniffer de paquetes, RouterOS 7](https://manual.mikrotik.com/docs/7.25/diagnostics-monitoring-and-troubleshooting/packet-sniffer).

Guarda el archivo de salida en la memoria USB, porque el almacenamiento interno es pequeño. Sustituye `usb2` por el
nombre que muestra `/disk print` si es distinto:

```
/tool sniffer set file-name=usb2/mtcp-node1.pcap file-limit=10000KiB
/tool sniffer start interface=veth-dtn-node1 filter-port=16162
```

Ejecuta el intercambio del capítulo 2: recibe en `node2` y envía desde `node1`. Después para el sniffer:

```
/tool sniffer stop
```

Cada `start` sobrescribe el archivo. Para capturar los dos nodos, repite con `interface=veth-dtn-node2` y otro nombre de
archivo.

El ajuste `file-limit` evita que el archivo crezca más allá del límite. Si la captura se corta pronto, revisa el tamaño del
archivo y sube el límite.

## 3. Comprobar la captura

Confirma que el archivo existe y tiene un tamaño razonable:

```
/file print where name~"mtcp-node1"
```

Copia el archivo de la memoria USB a tu ordenador con tu método habitual, por ejemplo el explorador de archivos de Winbox.

## 4. Analizarla en Wireshark

Abre el archivo pcapng en Wireshark. Después:

1. Filtra por el puerto MTCP: `tcp.port == 16162`.
2. Sigue el flujo TCP: haz clic derecho sobre un paquete y elige **Seguir → Flujo TCP**. Anota el saludo de tres vías, los
   primeros paquetes con datos y el cierre.
3. Busca el payload que enviaste en el capítulo 2. Usa **Editar → Buscar paquete**, elige **Cadena de texto** y busca
   `hola desde node1`. Wireshark localiza los bytes en el flujo.
4. Compara los bytes encontrados con el bundle decodificado en el capítulo 4. El bundle va dentro de los mensajes MTCP, así
   que sus primeros bytes deberían coincidir con la estructura CBOR que decodificaste.

Wireshark puede no tener un disector para el protocolo de bundles ni para MTCP, según la versión. Si el bundle aparece solo
como bytes en bruto, es lo esperable. El análisis se apoya entonces en los desplazamientos de bytes y en tu decodificación
del capítulo 4.

## 4.1 Leer los mensajes MTCP

MTCP está definido por un borrador de Internet, no por una RFC. Lee el borrador antes de interpretar el formato de los
mensajes que veas. El capítulo 5 explica la diferencia entre MTCP y TCPCLv4, y TCPCLv4 tiene una cabecera de mensaje y una
inicialización de sesión documentadas, así que puedes comparar su formato en una captura hecha con el adaptador `tcp`.

## 5. Ejercicio: comparar los adaptadores en el cable

1. Captura un intercambio con `-C mtcp` en `veth-dtn-node1`, como en el apartado 2.

2. Cambia los dos nodos al adaptador `tcp`, como en el capítulo 5, y captura el mismo intercambio. Filtra por el puerto
   TCP de ese adaptador, `4556`.

3. Compara las dos capturas:

   - El saludo TCP y sus opciones, que son iguales en ambas.
   - Los primeros bytes de aplicación tras el saludo. Anota dónde difieren los dos adaptadores.
   - La posición de los bytes del bundle en cada flujo.

4. Escribe una diferencia que veas en el cable y una cosa que las capturas no te muestren.

## 6. Solución de problemas

| Síntoma | Causa probable |
|---------|----------------|
| El archivo de captura está vacío | El filtro no coincide. Revisa `filter-port` y la interfaz. |
| El archivo se corta | Se alcanzó `file-limit`. Súbelo y vuelve a capturar. |
| Wireshark no muestra el flujo TCP | El archivo no se cerró bien. Para el sniffer antes de copiarlo. |
| Los bytes del bundle no coinciden | Comprueba que el intercambio fue el mismo mensaje y que leíste el flujo correcto. |

## Próximos pasos

Este es el último capítulo de la parte de protocolo. Revisa los capítulos anteriores, comprueba que cada comando funciona en tu
router y anota cualquier paso que no coincida con lo escrito aquí.
