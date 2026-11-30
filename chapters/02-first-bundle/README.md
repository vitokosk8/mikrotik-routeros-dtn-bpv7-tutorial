# Chapter 2: First bundle between two nodes

[Leer en español](README.es.md) · [Previous: chapter 1](../01-routeros-deployment/README.md) · [Index](../../README.md)

This chapter sends the first Bundle Protocol version 7 bundle from `node1` to `node2` and checks that it
arrives. It also introduces the vocabulary used in the rest of the tutorial.

## 1. Concepts

A **bundle** is the unit of data in the Bundle Protocol. Unlike an IP packet, it is designed to survive
long delays and intermittent links: a node stores a bundle until it can forward it, and the bundle keeps
its own lifetime and identifiers.

Three terms appear in this chapter:

- **Endpoint ID (EID)**: the address of an application, such as `dtn://node2/incoming`. The format is
  described in [RFC 9171, section 4.2.5](https://www.rfc-editor.org/rfc/rfc9171.html#name-endpoint-id).
- **Node ID**: the name of a bundle node, such as `dtn://node1/`.
- **Lifetime**: how long a bundle stays valid. `dtnsend` defaults to 3600 seconds.

## 2. Prerequisites

Chapter 1 must be finished: both containers running, and `dtnquery peers` showing the other node.

## 3. Start the receiver on node2

Open a shell in `dtn-node-2`:

```
/container shell [find name=dtn-node-2]
```

Start the receiver on the `incoming` endpoint. It waits for bundles addressed to `dtn://node2/incoming`:

```
dtnrecv -v -e incoming
```

## 4. Send from node1

In a second terminal, open a shell in `dtn-node-1`:

```
/container shell [find name=dtn-node-1]
```

Send a short test message from `dtn://node1` to `dtn://node2/incoming`:

```
echo "hello from node1" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
```

The sender reads the payload from standard input. The `-s` option sets the source EID and `-r` the
destination.

## 5. Check the result

On node2, `dtnrecv` should print the payload `hello from node1`. If it does not, wait a few seconds and run
it again. Bundles are stored until they are delivered, so a late receiver still gets them.

Read the bundle in more detail:

```
dtnrecv -v -e incoming -x
```

The `-x` option prints the whole bundle as hexadecimal. Compare that output with the structure described in
[RFC 9171, section 4](https://www.rfc-editor.org/rfc/rfc9171.html#name-bundle-format). Chapter 4 decodes it
field by field.

## 6. Inspect the stores

Check what each daemon holds. Run `dtnquery -h` first, because the subcommands depend on the version.
The `store` and `bundles` subcommands list the bundles held by the local daemon:

```
dtnquery -h
dtnquery store
```

## 7. Troubleshooting

| Symptom | Likely cause |
|---------|--------------|
| `dtnrecv` returns nothing | The sender used a different destination. Check the EID with `dtnquery eids` on node2. |
| `dtnsend` cannot connect | The local `dtnd` is not running. Check the log of that container. |
| The message arrives on node1 instead | `-s` and `-r` were swapped. |
| The bundle never leaves node1 | The peer is not connected. Repeat `dtnquery peers` from chapter 1. |

## Next chapter

Chapter 3 explains why DTN exists and how store-and-forward handles links that are not always up.
