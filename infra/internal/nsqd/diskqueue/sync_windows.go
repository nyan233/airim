package diskqueue

// Windows development hosts fsync files; directory handles do not support
// os.File.Sync. Linux Compose deployments additionally sync directory entries.
func SyncDirectory(string) error { return nil }
