# Chapter 7: Packet captures and analysis

[Leer en español](README.es.md) · [Previous: chapter 6](../06-routing-discovery/README.md) · [Index](../../README.md)

The previous chapters described the protocol and ran it. This chapter captures the traffic between the two
nodes, so you can see the bytes that the earlier chapters only described.

## 1. What you will capture

Each node listens on the MTCP port, `16162`, and each container is attached to its own veth interface. A capture
on the veth interface of `node1` shows what that node sends and receives. The capture contains:

- The TCP handshake and the TCP stream on port `16162`.
- The MTCP messages that carry the bundles, with the bundle bytes inside.
- Any discovery traffic, if neighbour discovery is on.

## 2. Capture with the RouterOS packet sniffer

The RouterOS packet sniffer runs on the router and writes pcapng files. The file format is the same as
Wireshark reads. The manual describes the basic flow: [packet sniffer, RouterOS 7](https://manual.mikrotik.com/docs/7.25/diagnostics-monitoring-and-troubleshooting/packet-sniffer).

Set the output file on the USB disk, because the built-in storage is small. Replace `usb2` with the name shown
by `/disk print` if it differs:

```
/tool sniffer set file-name=usb2/mtcp-node1.pcap file-limit=10000KiB
/tool sniffer start interface=veth-dtn-node1 filter-port=16162
```

Run the exchange from chapter 2: receive on `node2` and send from `node1`. Then stop the sniffer:

```
/tool sniffer stop
```

Each `start` overwrites the file. To capture both nodes, repeat with `interface=veth-dtn-node2` and a different
file name.

The `file-limit` setting stops the file from growing past the limit. If the capture stops early, check the size
of the file and raise the limit.

## 3. Check the capture

Confirm that the file exists and has a reasonable size:

```
/file print where name~"mtcp-node1"
```

Copy the file from the USB disk to your computer with your usual method, for example the Winbox file browser.

## 4. Analyse it in Wireshark

Open the pcapng file in Wireshark. Then:

1. Filter by the MTCP port: `tcp.port == 16162`.
2. Follow the TCP stream: right-click a packet, then **Follow → TCP Stream**. Note the three-way handshake, the
   first data packets and the close.
3. Look for the payload you sent in chapter 2. Use **Edit → Find Packet**, choose **String**, and search for
   `hello from node1`. Wireshark finds the bytes in the stream.
4. Compare the bytes you found with the bundle decoded in chapter 4. The bundle is wrapped inside the MTCP
   messages, so its first bytes should match the CBOR structure you decoded.

Wireshark may not have a dissector for the bundle protocol or for MTCP, depending on the version. If the bundle
appears only as raw bytes, that is expected. The analysis then relies on the byte offsets and on your
decoding of chapter 4.

## 4.1 Reading the MTCP messages

MTCP is defined by an Internet-Draft, not an RFC. Read the draft before you interpret the framing of the
messages you see. Chapter 5 describes the difference between MTCP and TCPCLv4, and TCPCLv4 has a documented
message header and session initialization, so you can compare its framing in a capture made with the `tcp`
adapter.

## 5. Exercise: compare the adapters on the wire

1. Capture one exchange with `-C mtcp` on `veth-dtn-node1`, as in section 2.

2. Switch both nodes to the `tcp` adapter, as in chapter 5, and capture the same exchange. Use a filter on the
   TCP port of that adapter, `4556`.

3. Compare the two captures:

   - The TCP handshake and its options, which are the same in both.
   - The first application bytes after the handshake. Note where the two adapters differ.
   - The position of the bundle bytes in each stream.

4. Write down one difference you can see on the wire, and one thing the captures do not show you.

## 6. Troubleshooting

| Symptom | Likely cause |
|---------|--------------|
| The capture file is empty | The filter does not match. Check `filter-port` and the interface. |
| The file is cut short | `file-limit` was reached. Raise it and capture again. |
| Wireshark shows no TCP stream | The file was not closed correctly. Stop the sniffer before copying. |
| The bundle bytes do not match | Check that the exchange used the same message, and that you read the right stream. |

## Next steps

This is the last chapter of the protocol track. Review the earlier chapters, check that each command works on your
router, and note any step that does not match what is written here.
