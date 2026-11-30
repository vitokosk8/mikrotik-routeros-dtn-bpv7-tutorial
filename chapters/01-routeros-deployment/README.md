# Chapter 1: RouterOS deployment

[Leer en español](README.es.md) · [Back to index](../../README.md)

This chapter deploys two DTN nodes as containers on one MikroTik device. Both nodes run the
[dtn7-rs-alpine](https://github.com/vitokosk8/dtn7-rs-alpine) image and talk to each other over MTCP.

By the end you will have:

- Two veth interfaces with fixed IP addresses.
- Two running `dtnd` daemons, `node1` and `node2`.
- Confirmation that the two daemons see each other as peers.

## 1. Hardware and requirements

This tutorial was tested on a [MikroTik hAP ax³ (C53UiG+5HPaxD2HPaxD)](https://mikrotik.com/product/hap_ax3),
with a 64 GB USB flash drive as external storage. The router has a quad-core 64-bit ARM CPU, 1 GB of RAM
and 128 MB of internal NAND. Its manual is at [manual.mikrotik.com/hardware/hap-ax-3](https://manual.mikrotik.com/hardware/hap-ax-3).

The internal storage is small: after RouterOS and the packages are installed, little space is left for
containers. That is why the container layers and root directories go on the USB drive.

Before starting, check the CPU architecture RouterOS reports. The container image must match it:

```
/system resource print
```

Look at `architecture-name`. On this router it reports `arm64`, which the image publishes. If your router
reports a different architecture, the pull fails with `no manifest found for this architecture`.

You also need:

- The `container` package installed. Check with `/system package print`.
- Container mode enabled. This requires physical access to the device and is off by default
  ([MikroTik container documentation](https://manual.mikrotik.com/docs/containers/)).
- The USB flash drive mounted as a disk. Check with `/disk print`.

## 2. Veth interfaces

Each container gets its own veth interface with a fixed address. The addresses matter: the static peers
in chapter 1, step 5 point at them, and a change of address would break the peering.

```
/interface veth
add address=172.16.76.101/32 comment=dtn-node1 dhcp=yes gateway="" gateway6="" name=veth-dtn-node1
add address=172.16.76.102/32 comment=dtn-node2 dhcp=yes gateway="" gateway6="" name=veth-dtn-node2
```

RouterOS also assigns a MAC address to each veth and its container. Leave them as generated.

## 3. Containers

Create one container per node. `root-dir` points to a directory on the USB disk, and `layer-dir` is left
empty so RouterOS manages the layers. Adjust the disk path to the name shown by `/disk print`.

```
/container
add check-certificate=no interface=veth-dtn-node1 layer-dir="" name=dtn-node-1 remote-image=ghcr.io/vitokosk8/dtn7-rs-alpine:latest root-dir=/dtn-node
add check-certificate=no interface=veth-dtn-node2 layer-dir="" name=dtn-node-2 remote-image=ghcr.io/vitokosk8/dtn7-rs-alpine:latest root-dir=/dtn-node2
```

Wait until the download finishes. The log should show `download/extract done`. Check the state with:

```
/container print
```

## 4. Configure the daemons

The image's entrypoint is `dtnd`, so the `cmd` property holds its options. The `-s` option adds the other
node as a static peer.

```
/container
set [find name=dtn-node-1] cmd="-n node1 -r epidemic -C mtcp:port=16162:bind=0.0.0.0 -e incoming -s mtcp://172.16.76.101:16162/node2"
set [find name=dtn-node-2] cmd="-n node2 -r epidemic -C mtcp:port=16162:bind=0.0.0.0 -e incoming -s mtcp://172.16.76.102:16162/node1"
```

Start both containers:

```
/container start [find name=dtn-node-1]
/container start [find name=dtn-node-2]
```

Options used:

| Option | Meaning |
|--------|---------|
| `-n` | Local node name, giving the node ID `dtn://node1/` |
| `-r epidemic` | Routing algorithm (explained in chapter 6) |
| `-C mtcp:port=16162:bind=0.0.0.0` | Enable the MTCP convergence layer on port 16162 |
| `-e incoming` | Register the application endpoint `dtn://<node>/incoming` |
| `-s mtcp://IP:PORT/NODE` | Static peer |

## 5. Check the daemons

Open a shell in each container:

```
/container shell [find name=dtn-node-1]
```

Inside the shell, list the peers known to the daemon:

```
dtnquery peers
```

You should see `node2` with `"cla_list": [["mtcp", 16162]]` and `"fails": 0`. Repeat the check on
`dtn-node-2` to see `node1`.

If the peer does not appear, read the container log:

```
/log print where topics~"container"
```

## 6. Troubleshooting

| Symptom | Likely cause |
|---------|--------------|
| `fetch manifest failed: no manifest found for this architecture` | The router's CPU architecture is not in the image. Check `/system resource print`. |
| `remote-image` with stray characters or line breaks | Paste the command on a single line. |
| `No CLAs configured!` in the log | The `cmd` was not applied. Stop the container, set `cmd`, and start it again. |
| `error joining multicast v4 group: No such device` | Neighbour discovery started with no CLA configured. Apply the `cmd` from step 4. |
| The peer shows an IP other than the configured one | The address is dynamic. Check the veth addresses in step 2. |

## Next chapter

Chapter 2 sends the first bundle from `node1` to `dtn://node2/incoming` and checks that it arrives.
