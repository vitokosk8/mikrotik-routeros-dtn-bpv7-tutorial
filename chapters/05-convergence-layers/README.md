# Chapter 5: Convergence layers

[Leer en español](README.es.md) · [Previous: chapter 4](../04-bundle-structure/README.md) · [Index](../../README.md)

Chapters 2 to 4 treated the bundle as the unit of communication. This chapter covers the layer that moves
bundles across a real link: the convergence layer.

## 1. The role of a convergence layer

The Bundle Protocol does not depend on one transport. A **convergence-layer adapter** (CLA) sits between the
bundle and the transport below it. RFC 9171 describes the CLA as a thin layer whose job is to multiplex and
demultiplex bundles over the underlying protocol. See
[RFC 9171, section 7](https://www.rfc-editor.org/rfc/rfc9171.html#name-services-required-of-the-con).

This separation is why the same bundle can travel over TCP, over HTTP, or over a serial link, without changing
its structure. In chapter 1 you configured `-C mtcp`, which chooses the MTCP adapter.

## 2. Two adapters you will meet

| Adapter | Specification | Used in this tutorial |
|---------|---------------|-----------------------|
| TCP Convergence Layer version 4 (TCPCLv4) | [RFC 9174](https://www.rfc-editor.org/rfc/rfc9174.html) | Chapter 5, section 4 |
| MTCP (Minimal TCP) | Internet-Draft `draft-ietf-dtn-mtcpcl`, not an RFC | Chapters 1 to 4 |

MTCP is the adapter the containers use. It is a simpler design that predates TCPCLv4. The draft is not
an RFC, so the protocol may still change. The RFC 9174 adapter is the standard to learn.

## 3. TCPCLv4 in brief

[RFC 9174](https://www.rfc-editor.org/rfc/rfc9174.html) describes the TCP convergence layer for DTN. It
resolves implementation issues of its predecessor, TCPCL version 3, defined in
[RFC 7242](https://www.rfc-editor.org/rfc/rfc7242.html), and updates the BPv7 requirements.

The protocol works in phases:

1. **TCP connection.** A normal TCP connection is opened between the peers.
2. **Contact header.** Both sides exchange a contact header to agree on the TCPCL version and decide whether
   to use TLS.
3. **Session.** After setup, the protocol is symmetric. Either peer can send bundles.
4. **Session termination.** One side closes the session explicitly.

The RFC is organised in sections that follow these phases: session establishment (section 4), with the
contact header (4.2), the message header (4.5) and the session initialization message (4.6). Read them in
that order.

## 4. Exercise: compare two adapters

The goal is to see the difference between an adapter and the bundle, not to tune the protocol.

1. Check which adapters the daemon offers. In the shell of `dtn-node-1`:

   ```
   dtnd --help
   ```

   Look at the `-C` option. The help lists `mtcp` and `tcp`, among others, with their default ports.

2. Stop both containers and change `-C` on each to the TCP adapter, keeping the other options the same:

   ```
   /container stop [find name=dtn-node-1]
   /container stop [find name=dtn-node-2]
   /container set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C tcp:port=4556:bind=0.0.0.0 -e incoming -s tcp://172.16.76.101:4556/node2"
   /container set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C tcp:port=4556:bind=0.0.0.0 -e incoming -s tcp://172.16.76.102:4556/node1"
   /container start [find name=dtn-node-1]
   /container start [find name=dtn-node-2]
   ```

3. Repeat the chapter 2 exchange. The bundle should arrive in the same way.

4. Note which implementation the `tcp` adapter follows. Read the `dtnd` documentation for the version you run.
   Do not assume it is TCPCLv4 until you have checked it. Chapter 7 captures the traffic of each adapter so
   the difference can be seen on the wire.

Return to `-C mtcp` before continuing if you want the chapter 1 configuration back.

## Next chapter

Chapter 6 covers routing and neighbour discovery: how a node chooses where to send a bundle, and how it finds
its neighbours.
