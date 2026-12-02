# Chapter 7: Packet captures and analysis

[Leer en español](README.es.md) · [Previous: chapter 6](../06-routing-discovery/README.md) · [Index](../../README.md)

The previous chapters described the protocol and ran it. This chapter captures the traffic between the two
nodes, so you can see the bytes that the earlier chapters only described. It has two worked examples: one
for the MTCP adapter (`-C mtcp`) and one for the TCP adapter (`-C tcp`), which speaks TCPCLv4.

## 1. What you will capture

Each node listens on its adapter's port, and each container is attached to its own veth interface:

| Adapter | Port | Specification |
|---------|------|---------------|
| `mtcp` | 16162 | Internet-Draft (chapter 5) |
| `tcp` | 4556 | TCPCLv4, RFC 9174 (chapter 5) |

## 2. Set up the RouterOS packet sniffer

The RouterOS packet sniffer runs on the router and writes pcapng files, the format Wireshark reads. The manual
describes the basic flow: [packet sniffer, RouterOS 7](https://manual.mikrotik.com/docs/7.25/diagnostics-monitoring-and-troubleshooting/packet-sniffer).

Set the file and the port filter, then start the sniffer:

```
/tool sniffer set file-limit=10000KiB file-name=mtcp-node1.pcap filter-port=16162
/tool sniffer start
```

Stop it when the exchange is done:

```
/tool sniffer stop
```

Three points matter for the captures you make:

- **Start the sniffer before the containers.** A capture that begins after the TCP connection is open has no
  handshake and no contact header. The MTCP capture in section 4 began this way, which is why it starts with
  data. Starting the sniffer first lets you see how the connection and the session are set up.
- **The sniffer records every interface, so packets appear twice.** Without an `interface=` option, RouterOS
  records the receive and transmit directions of each veth interface. A packet leaving `node1` is recorded
  once on `veth-dtn-node1` (transmit) and once on `veth-dtn-node2` (receive). Both captures in this chapter show
  this: each packet is present twice with identical bytes. Keep both copies, or filter in Wireshark by the
  interface name shown in the frame details.
- **Where the file goes.** A file name without a disk prefix is written to internal storage, which is small.
  Add the USB disk name, for example `usb2/mtcp-node1.pcap`, if you prefer. Check the name with `/disk print`.

Each `start` overwrites the file. The `file-limit` setting stops the file from growing past the limit. If the
capture stops early, check the size of the file and raise the limit.

Confirm the file exists, then copy it to your computer, for example with the Winbox file browser:

```
/file print where name~"mtcp-node1"
```

## 3. Reference captures in this repository

The captures used in this chapter are in the `captures/` folder. You can open them in Wireshark without
running the lab.

| File | Adapter | Contents | Produced in this lab |
|------|---------|----------|----------------------|
| `captures/mtcp-node1.pcap` | MTCP, port 16162 | Two bundles sent from `node1`: `hola desde node1` and `otro mensaje enviado` | Yes |
| `captures/tcpclv4-node1.pcap` | TCPCLv4, port 4556 | One session: contact headers, `SESS_INIT`, one transfer and its acknowledgement | Yes |
| `captures/other-implementation-tcpclv3-bpv6.pcapng` | TCPCLv3 with BPv6 | A transfer from another implementation, used for comparison | No |

The file uploaded for the TCPCLv4 test was named `mtcp-test.pcap`. Its content is TCPCLv4, not MTCP, so the
file was renamed.

The third file uses BPv6, which dtn7-rs does not speak. It is here to show how a different version looks on
the wire. Section 6 compares it with the TCPCLv4 capture.

## 4. Example A: MTCP

### 4.1 Reproduce the capture

1. Set both containers to the MTCP adapter, as in chapter 1, if they are not already:

   ```
   /container stop [find name=dtn-node-1]
   /container stop [find name=dtn-node-2]
   /container set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C mtcp:port=16162:bind=0.0.0.0 -e incoming -s mtcp://172.16.76.102:16162/node2"
   /container set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C mtcp:port=16162:bind=0.0.0.0 -e incoming -s mtcp://172.16.76.101:16162/node1"
   ```

2. Start the sniffer, then the containers:

   ```
   /tool sniffer set file-limit=10000KiB file-name=mtcp-node1.pcap filter-port=16162
   /tool sniffer start
   /container start [find name=dtn-node-1]
   /container start [find name=dtn-node-2]
   ```

3. In the shell of `dtn-node-2`, start the receiver:

   ```
   dtnrecv -v -e incoming
   ```

4. In the shell of `dtn-node-1`, send the two messages. Each `dtnsend` call creates one bundle:

   ```
   echo "hola desde node1" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
   echo "otro mensaje enviado" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
   ```

5. Stop the sniffer with `/tool sniffer stop`.

### 4.2 What the capture contains

| Packets | Direction | Bytes | Content |
|---------|-----------|-------|---------|
| 1, 2 | `node1` to `node2` | 119 | MTCP frame `58 75`, 117 bytes, with the bundle `hola desde node1` |
| 3, 4 | `node2` to `node1` | 0 | TCP ACK only |
| 5, 6 | `node1` to `node2` | 123 | MTCP frame `58 79`, 121 bytes, with the bundle `otro mensaje enviado` |
| 7, 8 | `node2` to `node1` | 0 | TCP ACK only |

Packets 1 and 2 are identical, as are 3 and 4, and so on: the sniffer recorded each one on both interfaces.
The capture starts with data, not with the TCP handshake, because the connection was already open when the
sniffer started. Section 2 explains how to avoid that.

Notice what is missing: there is no contact header, no session message, and no reply from the receiver
except TCP ACKs. The bundle is the first thing sent on the connection.

### 4.3 Breakdown of the first MTCP frame

Packet 1 is 119 bytes. The bundle inside starts at byte 2:

| Bytes | Meaning |
|-------|---------|
| `58 75` | CBOR byte string header, length 117. This is the MTCP frame wrapper as we read it from the bytes; we have not checked it against the draft. |
| `9f` | Indefinite-length array: the bundle |
| `88` | Primary block, 8 elements |
| `07` | Bundle version 7 |
| `1a 00 02 00 04` | Processing flags, `0x00020004` |
| `00` | CRC type 0: no CRC |
| `82 01 70 ...` | Destination `dtn://node2/incoming` (16 characters) |
| `82 01 68 ...` | Source `dtn://node1/` |
| `82 01 68 ...` | Report-to `dtn://node1/` |
| `82 1b ... 00` | Creation timestamp: DTN time in milliseconds, sequence 0 |
| `1a 00 36 ee 80` | Lifetime, 3600000 ms (one hour) |
| `85 06 03 00 00 4b ...` | Block of type 6, previous node, with data `dtn://node1/` |
| `85 0a 02 00 00 44 82 18 20 01` | Block of type 10, hop count: limit 32, count 1 |
| `85 01 01 00 00 51 ...` | Block of type 1, payload: 17 bytes, `hola desde node1` followed by a newline |
| `ff` | Break: end of the indefinite array |

Compare this table with the bundle you decoded in chapter 4. The fields are the same; only the wrapper is new.
The second frame has the same structure. Its payload is 21 bytes, `otro mensaje enviado` and a newline.

### 4.4 What to check in Wireshark

- Filter by the MTCP port: `tcp.port == 16162`.
- Follow the TCP stream: right-click a packet, then **Follow → TCP Stream**.
- Use **Edit → Find Packet**, choose **String**, and search for `hola desde node1`. Wireshark finds the bytes.
- Decode the bundle with the Lua dissector in `tools/bpv7_mtcp.lua`, described in section 7.

## 5. Example B: TCPCLv4

### 5.1 Reproduce the capture

1. Set both containers to the TCP adapter, as in chapter 5, section 5:

   ```
   /container stop [find name=dtn-node-1]
   /container stop [find name=dtn-node-2]
   /container set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C tcp:port=4556 -e incoming -s tcp://172.16.76.102:4556/node2"
   /container set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C tcp:port=4556 -e incoming -s tcp://172.16.76.101:4556/node1"
   ```

2. Start the sniffer, then the containers:

   ```
   /tool sniffer set file-limit=10000KiB file-name=tcpclv4-node1.pcap filter-port=4556
   /tool sniffer start
   /container start [find name=dtn-node-1]
   /container start [find name=dtn-node-2]
   ```

3. Check that the peers are connected, from the shell of `dtn-node-1`:

   ```
   dtnquery peers
   ```

4. Start the receiver in `dtn-node-2`, then send from `dtn-node-1`:

   ```
   dtnrecv -v -e incoming
   echo "hola bpv7 tcp" | dtnsend -v -s dtn://node1 -r dtn://node2/incoming
   ```

5. Stop the sniffer with `/tool sniffer stop`.

The capture in the repository was stopped while the session was still open. It has no `SESS_TERM` and no TCP
FIN. To capture the whole session, stop the containers before stopping the sniffer. That is an exercise in
section 8.

### 5.2 The message sequence

The capture has 30 packets. Each message is recorded twice, once per veth interface, as explained in section 2.

| Packets | Direction | Message | Meaning |
|---------|-----------|---------|---------|
| 1 to 6 | both | TCP handshake and ACKs | The connection is opened |
| 7, 8 | `node1` to `node2` | Contact header, version 4 | `node1` announces TCPCLv4 |
| 11, 12 | `node2` to `node1` | Contact header, version 4 | `node2` answers |
| 15, 16 | `node2` to `node1` | `SESS_INIT`, node ID `dtn://node2/` | Session parameters from `node2` |
| 19, 20 | `node1` to `node2` | `SESS_INIT`, node ID `dtn://node1/` | Session parameters from `node1` |
| 23, 24 | `node1` to `node2` | `XFER_SEGMENT`, transfer 1, 114 bytes | The bundle |
| 27, 28 | `node2` to `node1` | `XFER_ACK`, transfer 1, 114 bytes | `node2` confirms receipt |
| 9, 10, 13, 14, 17, 18, 21, 22, 25, 26, 29, 30 | both | TCP ACK only | Acknowledges the data at TCP level |

Each TCPCLv4 message is a TCP payload. The TCP ACK packets carry no TCPCL message. That is why there are more
packets than messages.

### 5.3 The contact header

Packet 7 carries the first bytes `64 74 6e 21 04 00`:

| Bytes | Field | Value |
|-------|-------|-------|
| `64 74 6e 21` | Magic | `dtn!` |
| `04` | Version | 4 |
| `00` | Flags | None set, so `CAN_TLS` is 0 |

The header has no EID. The node ID comes later, in `SESS_INIT`.

### 5.4 SESS_INIT

Packet 15, from `node2`, is 37 bytes:

| Bytes | Field | Value |
|-------|-------|-------|
| `07` | Type | `SESS_INIT` |
| `00 1e` | Keepalive interval | 30 seconds |
| `00 00 00 00 00 00 fa 00` | Segment MRU | 64000 octets |
| `00 00 00 00 00 00 fa 00` | Transfer MRU | 64000 octets |
| `00 0c` | Node ID length | 12 |
| `64 74 6e 3a 2f 2f 6e 6f 64 65 32 2f` | Node ID | `dtn://node2/` |
| `00 00 00 00` | Session extension items length | 0 |

The count adds up: 1 + 2 + 8 + 8 + 2 + 12 + 4 = 37 bytes.

### 5.5 XFER_SEGMENT: the bundle

Packet 23 is `node1` sending the bundle. It is 136 bytes:

| Offset | Bytes | Field | Value |
|--------|-------|-------|-------|
| 0 | `01` | Type | `XFER_SEGMENT` |
| 1 | `03` | Flags | `START` and `END`, so the whole bundle is one segment |
| 2 to 9 | `00 00 00 00 00 00 00 01` | Transfer ID | 1 |
| 10 to 13 | `00 00 00 00` | Extension items length | 0 |
| 14 to 21 | `00 00 00 00 00 00 00 72` | Data length | 114 |
| 22 to 135 | `9f 88 07 ...` | Data | A BPv7 bundle |

The header is 22 bytes and the data is 114, which adds up to the 136 bytes in the packet. The data begins
`9f 88 07`, the same start you decoded in chapter 4. Inside it is `hola bpv7 tcp` and a newline.

### 5.6 XFER_ACK: the confirmation

Packet 27 is `node2` acknowledging the transfer. It is 18 bytes:

| Offset | Bytes | Field | Value |
|--------|-------|-------|-------|
| 0 | `02` | Type | `XFER_ACK` |
| 1 | `00` | Flags | `0x00` |
| 2 to 9 | `00 00 00 00 00 00 00 01` | Transfer ID | 1 |
| 10 to 17 | `00 00 00 00 00 00 00 72` | Acknowledged length | 114 |

The acknowledged length equals the data length of packet 23, so the receiver got the whole bundle.

**A difference to check.** RFC 9174 says the flags of an XFER_ACK mirror the flags of the segment being
acknowledged. The segment in packet 23 has flags `0x03`, but the acknowledgement carries `0x00`. This is an
observation from one capture of dtn7-rs version 0.21.0. It is not yet a confirmed bug: check the RFC text
and the implementation's version before you report it.

### 5.7 Comparison with the MTCP capture

| Feature | MTCP (example A) | TCPCLv4 (example B) |
|---------|------------------|---------------------|
| Port | 16162 | 4556 |
| Contact header | None | Yes, `dtn!` version 4 |
| Session parameters | None | `SESS_INIT` in both directions |
| Bundle framing | CBOR byte string around the bundle | `XFER_SEGMENT` with a transfer ID and length |
| Acknowledgement | TCP ACK only | `XFER_ACK` with the transfer ID and acknowledged length |
| Session end | Not in the capture | Not in the capture (see section 8) |

## 6. Reference: a TCPCLv3 capture with BPv6

The file `captures/other-implementation-tcpclv3-bpv6.pcapng` is from another implementation. It is not part of
the lab. It shows how the same handshake looks in an earlier version.

- The contact header is `64 74 6e 21 03 01 00 0f 07` followed by the text `ipn:1.0`. Version 3 carries the EID
  inside the contact header; version 4 does not.
- The first bundle begins with `06`, the BPv6 version. A BPv7 bundle from dtn7-rs begins with `9f 88 07`: the
  indefinite array, the 8-element primary block, then the version 7.
- Bundles use the `ipn` scheme with numeric node and service numbers.

Use this capture to see what a version byte other than 4 looks like on the wire.

## 7. Wireshark: what it decodes

The IETF 112 DTN working-group slides by Brian Sipos describe Wireshark dissectors for [BPv7, TCPCLv4 and TCPCLv3](https://datatracker.ietf.org/meeting/112/materials/slides-112-dtn-bpv7-wireshark-dissectors-00).
According to those slides, the TCPCL dissector covers TCPCLv3 and TCPCLv4, and the bundle dissector handles BPv7.
The slides are from 2021, so check that your Wireshark version includes them. Version 3.6 or later should.

Three limits to keep in mind:

- The built-in TCPCL dissector needs the contact header. A capture that starts later cannot be decoded as
  TCPCL, which is why section 2 asks you to start the sniffer first.
- The built-in dissectors do not cover MTCP, which is an Internet-Draft. For MTCP captures, use the Lua
  dissector in `tools/bpv7_mtcp.lua`.
- The Lua dissector was tested against the captured MTCP frames with a Lua mock of the Wireshark API, not inside
  Wireshark itself. If it does not show the bundle, report the error from the Lua console.

To install the Lua dissector:

1. Copy `tools/bpv7_mtcp.lua` into your personal Wireshark plugins folder. **Help → About Wireshark → Folders**
   shows the path.
2. Restart Wireshark.
3. Open `captures/mtcp-node1.pcap`. The MTCP frames appear as **Bundle Protocol v7 (MTCP frame)**.

## 8. Exercises

1. **Reproduce the MTCP capture.** Follow section 4.1. Compare your file with `captures/mtcp-node1.pcap`: the
   same two bundles, in the same order, with the same payloads.
2. **Reproduce the TCPCLv4 capture.** Follow section 5.1. Check that you see the contact headers with version 4,
   two `SESS_INIT` messages, one `XFER_SEGMENT`, and one `XFER_ACK` with the same acknowledged length.
3. **Capture the whole session.** Stop the containers before stopping the sniffer. Look for `SESS_TERM`, and
   for the TCP FIN packets that close the connection. Write down the message type and the reason code.
4. **Find a difference on the wire.** Use the table in section 5.7 and write one difference you can see in the
   bytes, and one thing the captures do not show you.

## 9. Troubleshooting

| Symptom | Likely cause |
|---------|--------------|
| The capture file is empty | The filter does not match. Check `filter-port` and that the containers use that adapter. |
| The file is cut short | `file-limit` was reached. Raise it and capture again. |
| The capture starts with data, not a handshake | The sniffer started after the connection opened. Start it before the containers. |
| Each packet appears twice | Expected. The sniffer records both veth directions. Keep one copy, or filter by interface in Wireshark. |
| Wireshark shows only TCP | The contact header is missing, or the adapter is not on a port Wireshark decodes. Start the sniffer before the containers. |
| The bundle bytes do not match chapter 4 | Check that you read the right message: the bundle starts after the type byte, the flags, and the transfer header. |

## Next steps

This is the last chapter of the protocol track. Review the earlier chapters, check that each command works on your
router, and note any step that does not match what is written here.
