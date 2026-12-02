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

| Adapter | Specification | Status | What the lab showed |
|---------|---------------|--------|---------------------|
| TCP Convergence Layer version 4 (TCPCLv4) | [RFC 9174](https://www.rfc-editor.org/rfc/rfc9174.html) | Standard | The `tcp` adapter of dtn7-rs announces version 4 in its contact header (section 5 of chapter 7). |
| MTCP (Minimal TCP) | Internet-Draft `draft-ietf-dtn-mtcpcl` | Draft, not an RFC | The `mtcp` adapter sends the bundle with no contact header and no session messages. |

The `mtcp` adapter is the one the containers used in chapters 1 to 4. Because it is an Internet-Draft, the
protocol may still change. TCPCLv4 is the standard to learn.

## 3. TCPCLv4 in detail

[RFC 9174](https://www.rfc-editor.org/rfc/rfc9174.html) defines the TCP convergence layer for DTN. It replaces
TCPCL version 3, defined in [RFC 7242](https://www.rfc-editor.org/rfc/rfc7242.html).

### 3.1 The phases of a session

1. **TCP connection.** A normal TCP connection is opened between the peers.
2. **Contact header.** Each side sends a fixed-format contact header. It states the protocol version and
   whether TLS is wanted.
3. **Session initialization.** Each side sends a `SESS_INIT` message with its parameters and its node ID.
4. **Transfers.** Either peer sends bundles, split into segments, and the receiver acknowledges them.
5. **Session termination.** One side closes the session explicitly with `SESS_TERM`, or the TCP connection ends.

Chapter 7, section 5, shows a capture of these phases, with the bytes of each message.

### 3.2 The message header: one octet, the type

Every message after the contact header starts with a **one-octet message header**. RFC 9174 defines the header
as containing only the message type. There is no flags nibble in the header: each message defines its own
flags after the type byte.

| Type byte | Message | Purpose |
|-----------|---------|---------|
| `0x01` | XFER_SEGMENT | Carries a segment of a bundle |
| `0x02` | XFER_ACK | Acknowledges received segment data |
| `0x03` | XFER_REFUSE | Refuses a transfer |
| `0x04` | KEEPALIVE | Shows the connection is alive |
| `0x05` | SESS_TERM | Terminates the session |
| `0x06` | MSG_REJECT | Rejects a message the peer cannot process |
| `0x07` | SESS_INIT | Sets the session parameters and node ID |

When you read a capture, the first byte of the TCP payload tells you the message type. If it is `0x02`, the
message is an XFER_ACK, whatever the rest of the bytes look like.

### 3.3 The contact header

The contact header is not a message, so it has no type byte. It is the first thing each side sends, and it is
always the same length:

| Field | Size | Value |
|-------|------|-------|
| Magic | 4 octets | `64 74 6e 21`, which is `dtn!` in ASCII |
| Version | 1 octet | `04` for TCPCLv4 |
| Flags | 1 octet | `CAN_TLS` is `0x01`; reserved bits are 0 |

The contact header has no EID field. Node IDs are sent later, in `SESS_INIT`. That is a difference from
TCPCLv3, where the EID is part of the contact header, as section 6 of chapter 7 shows.

### 3.4 SESS_INIT (type `0x07`)

`SESS_INIT` sets up the session. Its fields, in order:

| Field | Size | Meaning |
|-------|------|---------|
| Type | 1 octet | `0x07` |
| Keepalive interval | 16 bits | Seconds between keepalives |
| Segment MRU | 64 bits | Largest single segment the sender accepts |
| Transfer MRU | 64 bits | Largest whole bundle the sender accepts |
| Node ID length | 16 bits | Length of the node ID that follows |
| Node ID | variable | A URI in UTF-8, for example `dtn://node2/` |
| Session extension items length | 32 bits | Length of the extension items that follow |

The node ID is a URI. The MRU values limit how much the peer may send. The keepalive interval tells the peer
how often to expect a keepalive, so a silent connection can be detected.

### 3.5 XFER_SEGMENT (type `0x01`)

A bundle travels inside one or more XFER_SEGMENT messages. Each segment has:

| Field | Size | Meaning |
|-------|------|---------|
| Type | 1 octet | `0x01` |
| Flags | 1 octet | `END` is `0x01`, `START` is `0x02` |
| Transfer ID | 64 bits | Identifies the bundle transfer |
| Transfer extension items length | 32 bits | Present only when `START` is set |
| Transfer extension items | variable | Present only when `START` is set |
| Data length | 64 bits | Number of data octets in this segment |
| Data | variable | Part of the bundle |

`START` is set on the first segment of a transfer, and `END` on the last. A bundle that fits in one segment
has both flags set.

### 3.6 XFER_ACK (type `0x02`)

The receiver confirms the data it has received with an XFER_ACK:

| Field | Size | Meaning |
|-------|------|---------|
| Type | 1 octet | `0x02` |
| Flags | 1 octet | Mirrors the flags of the segment being acknowledged, according to RFC 9174 |
| Transfer ID | 64 bits | The transfer being acknowledged |
| Acknowledged length | 64 bits | Sum of the data lengths received so far in that transfer |

Section 5.6 of chapter 7 shows an XFER_ACK from the lab, and one difference between its flags and the RFC
text.

### 3.7 The other messages

| Type | Message | Body |
|------|---------|------|
| `0x03` | XFER_REFUSE | Reason code (1 octet) and transfer ID (64 bits). Reasons include `0x00` unknown, `0x02` no resources, `0x06` session terminating. |
| `0x04` | KEEPALIVE | No body. The type byte alone is the message. |
| `0x05` | SESS_TERM | Flags (1 octet, `REPLY` is `0x01`) and reason code. Reasons include `0x01` idle timeout, `0x02` version mismatch, `0x03` busy, `0x04` contact failure, `0x05` resource exhaustion. |
| `0x06` | MSG_REJECT | Reason code (`0x01` type unknown, `0x02` unsupported, `0x03` unexpected) and a copy of the rejected header. |

## 4. MTCP in the lab

The MTCP capture in chapter 7, section 4, shows a different shape:

- No contact header. The bundle is the first thing sent on the connection.
- The bundle sits inside a CBOR byte string. The first two bytes, `58 75`, are a byte-string header that gives
  the length of what follows. We read this from the bytes; we have not checked the draft's framing.
- No session messages and no bundle-level acknowledgement in the capture. Only the TCP ACKs come back.

Chapter 7 compares both adapters side by side, so you can see the difference on the wire.

## 5. Exercise: check which adapter the daemon speaks

The goal is to see the difference between an adapter and the bundle, not to tune the protocol.

1. Check which adapters the daemon offers. In the shell of `dtn-node-1`:

   ```
   dtnd --help
   ```

   Look at the `-C` option. The help lists `mtcp` and `tcp`, among others, with their default ports.

2. Stop both containers and change `-C` on each to the TCP adapter, keeping the other options the same. These
   are the commands that produced the TCPCLv4 capture in chapter 7:

   ```
   /container stop [find name=dtn-node-1]
   /container stop [find name=dtn-node-2]
   /container set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C tcp:port=4556 -e incoming -s tcp://172.16.76.102:4556/node2"
   /container set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C tcp:port=4556 -e incoming -s tcp://172.16.76.101:4556/node1"
   /container start [find name=dtn-node-1]
   /container start [find name=dtn-node-2]
   ```

3. Repeat the chapter 2 exchange. The bundle should arrive in the same way.

4. Capture the exchange with the procedure in chapter 7, section 2. The first bytes after the TCP handshake
   should be `64 74 6e 21 04`. A version byte of `04` means the `tcp` adapter speaks TCPCLv4.

Return to `-C mtcp` before continuing if you want the chapter 1 configuration back.

## Next chapter

Chapter 6 covers routing and neighbour discovery: how a node chooses where to send a bundle, and how it finds
its neighbours.
