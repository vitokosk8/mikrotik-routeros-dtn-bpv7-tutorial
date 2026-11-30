# Chapter 3: What DTN is and why it exists

[Leer en español](README.es.md) · [Previous: chapter 2](../02-first-bundle/README.md) · [Index](../../README.md)

Chapter 2 sent a bundle between two nodes that were both connected. This chapter explains the problem that
Delay-Tolerant Networking (DTN) was designed to solve, and ends with an exercise that breaks the connection on
purpose.

## 1. The problem

The Internet protocols assume that a path between sender and receiver exists at the moment of sending.
TCP, for example, needs a live connection end to end. DTN starts from a different assumption: links may be
absent for long periods, delays may be large and variable, and no single route may be available.

[RFC 4838](https://www.rfc-editor.org/rfc/rfc4838.html), the DTN architecture document, describes this as an
architecture for delay-tolerant and disruption-tolerant networks. It evolved from the architecture originally
designed for the Interplanetary Internet, and the same ideas apply to other networks: the RFC lists sensor
networks with scheduled intermittent connectivity as one example.

Typical environments:

- Deep space, where signal delays are minutes or hours.
- Sensor networks, where nodes sleep most of the time and connect only on schedule.
- Vehicles, drones or mobile devices that pass within range of each other occasionally.
- Military or disaster response networks, where infrastructure is damaged or absent.

## 2. Store and forward

DTN's core mechanism is store-and-forward. A node that receives a bundle keeps it in local storage until it
can forward it to a neighbour, or until it can deliver it to the destination application. The RFC calls this
[virtual message switching using store-and-forward operation](https://www.rfc-editor.org/rfc/rfc4838.html).

Nothing in the network needs to be connected end to end at the same time. Each hop only needs a contact with
the next node, and the bundle travels in pieces of time rather than as one continuous connection.

## 3. Why bundles, not packets

[RFC 4838](https://www.rfc-editor.org/rfc/rfc4838.html) recommends variable-length, possibly long messages as the
communication abstraction, not streams or fixed-size packets. A bundle is one such message. It carries its own
metadata, such as the source, destination, lifetime and creation time, so any node that holds it can decide
what to do with it without reference to the sender.

The Bundle Protocol version 7 that this tutorial uses is specified in
[RFC 9171](https://www.rfc-editor.org/rfc/rfc9171.html). Chapter 4 explains its structure.

## 4. Exercise: delayed delivery

This exercise uses the two containers from chapter 1 and breaks the link on purpose.

1. Stop `dtn-node-2`:

   ```
   /container stop [find name=dtn-node-2]
   ```

2. From `dtn-node-1`, send a bundle to `dtn://node2/incoming`. Use the same command as chapter 2:

   ```
   echo "sent while node2 was down" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
   ```

3. Check that node1 still holds the bundle. Run `dtnquery store` in the shell of `dtn-node-1`.

4. Start `dtn-node-2` again:

   ```
   /container start [find name=dtn-node-2]
   ```

   Wait until it has started and `dtnquery peers` shows `node1` again. You can run that check from its shell.

5. Receive the bundle on node2:

   ```
   dtnrecv -v -e incoming
   ```

Record what you observe in each step. The bundle should wait in node1's store while node2 is down, and be
delivered once the link comes back. If the bundle does not arrive, check the lifetime (default 3600 seconds) and
the peer status with `dtnquery peers`.

## Next chapter

Chapter 4 decodes the bundle you sent, field by field, against the structure in RFC 9171.
