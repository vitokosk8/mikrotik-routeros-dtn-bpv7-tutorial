# MikroTik RouterOS DTN / BPv7 Tutorial

[Leer en español](README.es.md)

A step-by-step tutorial to learn **Delay-Tolerant Networking** and the **Bundle Protocol version 7**
([RFC 9171](https://www.rfc-editor.org/rfc/rfc9171)), deploying every node as a container on MikroTik RouterOS v7.

The first chapter builds the environment. The following chapters explain the protocol, with packet captures
and links to the RFCs and drafts that define it.

The container image used throughout is [dtn7-rs-alpine](https://github.com/vitokosk8/dtn7-rs-alpine),
which packages the [dtn7-rs](https://github.com/dtn7/dtn7-rs) daemon and its tools.

## Chapters

| # | Chapter | Status |
|---|---------|--------|
| 1 | [RouterOS deployment](chapters/01-routeros-deployment/README.md) | Ready |
| 2 | [First bundle between two nodes](chapters/02-first-bundle/README.md) | Ready |
| 3 | [What DTN is and why it exists](chapters/03-why-dtn/README.md) | Ready |
| 4 | [Structure of a BPv7 bundle (RFC 9171)](chapters/04-bundle-structure/README.md) | Ready |
| 5 | [Convergence layers: MTCP and TCP CL (RFC 9174)](chapters/05-convergence-layers/README.md) | Ready |
| 6 | [Routing and neighbour discovery](chapters/06-routing-discovery/README.md) | Ready |
| 7 | [Packet captures and analysis](chapters/07-packet-captures/README.md) | Ready |

## Requirements

- Hardware used in this tutorial: [MikroTik hAP ax³ (C53UiG+5HPaxD2HPaxD)](https://mikrotik.com/product/hap_ax3),
  with a 64 GB USB flash drive as external storage.
- A MikroTik device with the `container` package installed. Check the CPU architecture with `/system resource print`.
- RouterOS 7.x with container mode enabled (requires physical access, see chapter 1).
