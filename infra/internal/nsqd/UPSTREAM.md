# NSQ server core adapted for airim

Sources: [nsq v1.3.0/nsqd](https://github.com/nsqio/nsq/tree/v1.3.0/nsqd) and [go-diskqueue v1.1.0](https://github.com/nsqio/go-diskqueue/tree/v1.1.0), MIT licensed. Licenses are retained in this directory and `diskqueue/LICENSE`.

This is a substantial adaptation of the server core, not the `go-nsq` client and not a wire-compatible nsqd distribution. No nsqd TCP/HTTP listeners, nsqlookupd, nsqadmin, Raft, NATS or gRPC server is started.

- `message.go` preserves the NSQ message header and encoding/decoding; adds a transient partition offset. Backend encoding is owned by Topic.
- `topic.go` retains the Topic/Channel map and frame encoding. Each physical log is a Topic shared by its subscriptions. Batched writes and retained reads replace the destructive background fan-out pump.
- `channel.go` tracks ownership of in-flight callbacks. The MQ scheduler enforces per-subscription ordering by the complete 64-bit message hash. An ordered callback can include the heads of independent hashes. The subscriber can explicitly opt into retry after an uncertain outcome.
- `diskqueue/diskqueue.go` adapts NSQ segmented filenames, length framing and metadata commits. It adds checksums, indexed batch reads and writes, retained segments and a durable tail checkpoint. Synchronous appends wait for that checkpoint. A buffered append may be readable before it is durable. Recovery truncates the unsynced suffix and rejects corruption inside the committed range.
- The PB state journal records progress, out-of-order results and control operations. Strict consumers share a sync across independent journal frames. Idempotent subscribers on buffered topics may checkpoint progress later, after the payload sync. Recovery uses a checksummed snapshot and subsequent frames.

The implementation runs on one node. The event index and active subscription state reside in memory. Automatic cleanup reclaims whole segments after every applicable subscription has durably confirmed the prefix and retention has expired. A failed hash can pin history while other hashes continue to run.
