# NSQ server core adapted for airim

Sources: [nsq v1.3.0/nsqd](https://github.com/nsqio/nsq/tree/v1.3.0/nsqd) and [go-diskqueue v1.1.0](https://github.com/nsqio/go-diskqueue/tree/v1.1.0), MIT licensed. Licenses are retained in this directory and `diskqueue/LICENSE`.

This is a substantial adaptation of the server core, not the `go-nsq` client and not a wire-compatible nsqd distribution. No nsqd TCP/HTTP listeners, nsqlookupd, nsqadmin, Raft, NATS or gRPC server is started.

- `message.go` preserves the NSQ message header and encoding/decoding; adds a transient partition offset. Backend encoding is owned by Topic.
- `topic.go` retains the Topic/Channel map and encode-to-backend publish path. Each airim topic partition is a Topic. Explicit retained reads replace the destructive background fan-out pump, allowing subscriptions and replays to share durable history. Publishing bypasses volatile memory queues.
- `channel.go` retains per-channel in-flight message ownership and explicit acknowledgement. Adds ordered-head and concurrency checks. RPC outcome handling replaces NSQ's automatic timeout/requeue loops; an uncertain outcome blocks instead of overlapping another call. Attempt outcomes are persisted before releasing ownership.
- `diskqueue/diskqueue.go` adapts `writeOne`, `readOne`, segmented filenames and `persistMetaData` from NSQ's disk queue. Adds checksummed records, offset lookup, retained segments and checked fsync before append acknowledgement. An atomic tail checkpoint defines accepted history. Recovery truncates unacknowledged tails, fails on missing/corrupt accepted data, and never skips a bad committed file. It does not retain the destructive ReadChan/Empty/Delete API.
- Channel completion/progress and control operations use PB batches in a retained state journal. Completion and contiguous cursor advancement commit in the same journal record. The journal is replayed into memory; no KV database is used for progress.

Current limits: single node, all history retained, offset indexes and runtime projections in memory, no automatic history pruning or journal compaction. These changes deliberately differ from upstream NSQ guarantees and must be tested through airim's ordering, concurrent completion, replay and process-crash tests.
