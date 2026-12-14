package timeline

var schema = []string{
	`CREATE TABLE IF NOT EXISTS timeline_clock (
        record_key TEXT PRIMARY KEY,
        secret BLOB NOT NULL,
        latest_seq INTEGER NOT NULL
    )`,
	`CREATE TABLE IF NOT EXISTS timeline_accounts (
        owner_id INTEGER PRIMARY KEY,
        visibility_window INTEGER NOT NULL,
        version INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL,
        latest_seq INTEGER NOT NULL,
        read_through INTEGER NOT NULL,
        revision INTEGER NOT NULL
    )`,
	`CREATE TABLE IF NOT EXISTS timeline_permissions (
        record_key TEXT PRIMARY KEY,
        owner_id INTEGER NOT NULL,
        peer_id INTEGER NOT NULL,
        allow_view BOOLEAN NOT NULL,
        version INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL
    )`,
	`CREATE INDEX IF NOT EXISTS timeline_permissions_owner_id_peer_id ON timeline_permissions(owner_id, peer_id)`,
	`CREATE TABLE IF NOT EXISTS timeline_posts (
        post_id TEXT PRIMARY KEY,
        author_id INTEGER NOT NULL,
        published_at_ms INTEGER NOT NULL,
        sort_key TEXT NOT NULL,
        published_seq INTEGER NOT NULL,
        revoked_at_ms INTEGER NOT NULL,
        version INTEGER NOT NULL,
        content BLOB NOT NULL,
        interaction_seq INTEGER NOT NULL
    )`,
	`CREATE INDEX IF NOT EXISTS timeline_posts_sort_key ON timeline_posts(sort_key)`,
	`CREATE INDEX IF NOT EXISTS timeline_posts_author_id_sort_key ON timeline_posts(author_id, sort_key)`,
	`CREATE TABLE IF NOT EXISTS timeline_media (
        record_key TEXT PRIMARY KEY,
        post_id TEXT NOT NULL,
        resource_id TEXT NOT NULL,
        purpose TEXT NOT NULL,
        position INTEGER NOT NULL
    )`,
	`CREATE INDEX IF NOT EXISTS timeline_media_post_id ON timeline_media(post_id)`,
	`CREATE TABLE IF NOT EXISTS timeline_interactions (
        record_key TEXT PRIMARY KEY,
        post_id TEXT NOT NULL,
        actor_id INTEGER NOT NULL,
        kind TEXT NOT NULL,
        seq INTEGER NOT NULL,
        created_at_ms INTEGER NOT NULL,
        content_text TEXT NOT NULL,
        active BOOLEAN NOT NULL,
        notification_id TEXT NOT NULL
    )`,
	`CREATE INDEX IF NOT EXISTS timeline_interactions_post_id_kind_active_seq ON timeline_interactions(post_id, kind, active, seq)`,
	`CREATE TABLE IF NOT EXISTS timeline_notifications (
        notification_id TEXT PRIMARY KEY,
        recipient_id INTEGER NOT NULL,
        seq INTEGER NOT NULL,
        post_id TEXT NOT NULL,
        actor_id INTEGER NOT NULL,
        kind TEXT NOT NULL,
        interaction_key TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL,
        active BOOLEAN NOT NULL,
        friendship_version INTEGER NOT NULL,
        block_version INTEGER NOT NULL,
        permission_version INTEGER NOT NULL
    )`,
	`CREATE UNIQUE INDEX IF NOT EXISTS timeline_notifications_recipient_id_seq ON timeline_notifications(recipient_id, seq)`,
	`CREATE INDEX IF NOT EXISTS timeline_notifications_post_id ON timeline_notifications(post_id)`,
	`CREATE TABLE IF NOT EXISTS timeline_operations (
        record_key TEXT PRIMARY KEY,
        fingerprint TEXT NOT NULL,
        result BLOB NOT NULL
    )`,
	`CREATE TABLE IF NOT EXISTS timeline_outbox (
        event_id TEXT PRIMARY KEY,
        event_type TEXT NOT NULL,
        recipient_id INTEGER NOT NULL,
        author_id INTEGER NOT NULL,
        post_id TEXT NOT NULL,
        notification_id TEXT NOT NULL,
        due_at_ms INTEGER NOT NULL
    )`,
	`CREATE INDEX IF NOT EXISTS timeline_outbox_due_at_ms ON timeline_outbox(due_at_ms)`,
}
