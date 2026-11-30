# Chapter 6: Routing and neighbour discovery

[Leer en español](README.es.md) · [Previous: chapter 5](../05-convergence-layers/README.md) · [Index](../../README.md)

Chapter 5 moved a bundle across a link. This chapter covers two questions that come before that: which
neighbour should receive a bundle, and how a node learns who its neighbours are.

## 1. Routing is outside the protocol

The bundle protocol defines the bundle, its processing and its services, but it does not define how to choose
a route. RFC 9171 states that its specification does not address the bundle route computation algorithm, nor the
mechanisms for populating the routing information bases of bundle nodes. See
[RFC 9171, section 1](https://www.rfc-editor.org/rfc/rfc9171.html#name-introduction).

This is a deliberate split. Routing in a delay-tolerant network depends on the environment, so each implementation
chooses its own strategy. The `-r` option of `dtnd` selects one.

## 2. Routing strategies in dtn7-rs

The `-r` option accepts these values, as shown by `dtnd --help` in chapter 5:

- **epidemic**: the node forwards a bundle to every neighbour that does not have it. This is the one used in the
  containers of chapter 1.
- **flooding**: similar in spirit to epidemic, offered as a separate strategy.
- **sprayandwait**: the node gives a limited number of copies to neighbours and keeps the rest. The
  `sprayandwait.num_copies` routing option controls the number. It uses `-R`.
- **static**: routes are read from a file, given by the `static.routes` option of `-R`.
- **sink**: a strategy for a node that acts as the final destination of bundles.
- **external**: routing decisions are taken by an external process.

The trade-off is clear. Epidemic delivers quickly and uses a lot of storage and bandwidth. Spray-and-wait limits
the number of copies. Static routing is predictable, but it does not adapt when links change.

## 3. Neighbour discovery

Neighbour discovery lets a node find its neighbours without configuration. The daemon sends beacons to a
multicast group and listens for others. In the log of chapter 1 you can see the defaults:

- Discovery destination `224.0.0.26`, port `3003`.
- The `-i` option sets the discovery interval. The `-b` option advertises the beacon period.
- The `--disable_nd` option turns discovery off.

Discovery is the reason some peers appear as `Dynamic` in `dtnquery peers`. Static peers, added with `-s`, are
configured by hand. The `con_type` field shows which one a peer is.

## 4. Exercise: static and dynamic peers

1. In the shell of `dtn-node-1`, run `dtnquery peers`. Note `con_type` for `node2`.

2. Compare the two kinds of peer. A static peer is listed in the `-s` option of the `cmd` from chapter 1. A dynamic
   peer was learned from a beacon. Check the container command with:

   ```
   /container print detail where name=dtn-node-1
   ```

3. Remove the static peer, keep discovery on, and check that `node2` is still found. In the `cmd` of `dtn-node-1`,
   drop the `-s` option and restart the container. This requires `node2` to be reachable on the multicast group.
   If discovery does not find it, the static peer is required, and that answers the question of why it is there.

4. Measure how long a peer lasts after it disappears. Stop `dtn-node-2`, then check `dtnquery peers` on
   `dtn-node-1` every 10 seconds. The `-p` option sets the peer timeout, `20s` by default. Compare the time it
   takes to drop the peer with that value. Change `-p 5s` in the `cmd` and repeat the test.

Record what you observe in each step. The peer timeout and the discovery interval determine how quickly a node
notices a change in its neighbourhood.

## Next chapter

Chapter 7 captures the traffic of the exchanges in chapters 2 to 6, and explains how to read it.
