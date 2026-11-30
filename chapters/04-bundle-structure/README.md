# Chapter 4: Structure of a BPv7 bundle

[Leer en español](README.es.md) · [Previous: chapter 3](../03-why-dtn/README.md) · [Index](../../README.md)

This chapter decodes the bundle sent in chapter 2, field by field, against the structure defined in
[RFC 9171, section 4](https://www.rfc-editor.org/rfc/rfc9171.html#name-bundle-format).

## 1. The big picture

A bundle is a sequence of **blocks**. RFC 9171 defines two kinds:

- The **primary block** (RFC 9171, [section 4.3.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-primary-bundle-block)).
  It is the only block every bundle has. It holds the addressing and lifetime information.
- **Canonical blocks** (RFC 9171, [section 4.3.2](https://www.rfc-editor.org/rfc/rfc9171.html#name-canonical-bundle-block-form)).
  These carry everything else: the payload, and optional extension blocks.

The payload is one canonical block. Extension blocks, described in
[section 4.4](https://www.rfc-editor.org/rfc/rfc9171.html#name-extension-blocks), add information such as
the previous node, the bundle age and the hop count.

## 2. The encoding

Bundles are encoded in CBOR ([RFC 8949](https://www.rfc-editor.org/rfc/rfc8949.html)), a compact binary format.
This is why the output of `dtnrecv -x` in chapter 2 is hexadecimal bytes, not readable text. In the
bp7 library, a bundle is encoded as an indefinite-length CBOR array (`9f`) containing the blocks.

## 3. The primary block

The primary block identifies the bundle and its lifetime. Its main fields, as RFC 9171 defines them, are:

| Field | Meaning | RFC 9171 section |
|-------|---------|------------------|
| Version | Bundle Protocol version, `7` for BPv7 | [9.2](https://www.rfc-editor.org/rfc/rfc9171.html#name-primary-bundle-protocol-ver) |
| Bundle processing control flags | Properties of the bundle, such as whether it is a fragment or an administrative record | [4.2.3](https://www.rfc-editor.org/rfc/rfc9171.html#name-bundle-processing-control-f) |
| CRC type and CRC | Integrity check of the primary block | [4.2.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-crc-type) and [4.2.2](https://www.rfc-editor.org/rfc/rfc9171.html#name-crc) |
| Destination EID | Where the bundle must be delivered, such as `dtn://node2/incoming` | [4.2.5.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-endpoint-id) |
| Source node ID | The node that created the bundle | [4.2.5.2](https://www.rfc-editor.org/rfc/rfc9171.html#name-node-id) |
| Report-to EID | Where status reports are sent | [4.2.5.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-endpoint-id) |
| Creation timestamp | When and in which order the bundle was created | [4.2.7](https://www.rfc-editor.org/rfc/rfc9171.html#name-creation-timestamp) |
| Lifetime | How long the bundle is valid after its creation | [4.3.1](https://www.rfc-editor.org/rfc/rfc9171.html#name-primary-bundle-block) |

The creation timestamp combines a DTN time and a sequence number. Together they make each bundle
identifiable, even if two bundles are created in the same instant. The DTN time is defined in
[section 4.2.6](https://www.rfc-editor.org/rfc/rfc9171.html#name-dtn-time).

## 4. The canonical blocks

Each canonical block has a block type, a block number, processing control flags, a CRC and the
block-type-specific data. The payload block has type 1. The RFC maintains the registry of block types.

Processing control flags tell a node what to do if it cannot process a block, for example whether to
delete the bundle or to keep it and report the problem.

## 5. Exercise: read a real bundle

1. In the shell of `dtn-node-2`, capture the raw bundle from chapter 2. Use `dtnrecv` with `-x` on the bundle
   you sent earlier, or send a new one with a known payload.

2. Copy the hexadecimal output to a file on your computer.

3. Decode it with a CBOR tool. On macOS, the Python package `cbor2` works:

   ```sh
   python3 -m pip install cbor2
   python3 -c "import cbor2, sys; print(cbor2.loads(bytes.fromhex(sys.stdin.read().strip())))"
   ```

   Paste the hex string into the command when it asks for input.

4. Find these items in the decoded output:

   - The destination `dtn://node2/incoming`.
   - The source `dtn://node1`.
   - The payload bytes, which should match your message.
   - The lifetime, in milliseconds. `dtnsend` uses 3600 seconds by default, which is 3600000.

If the decoding fails, the hexadecimal output may include extra text from the command. Copy only the hex
characters.

## Next chapter

Chapter 5 covers convergence layers: how bundles move between nodes over MTCP, and how RFC 9174 defines TCP CL.
