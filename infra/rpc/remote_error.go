package rpc

import "fmt"

// RemoteError retains the source service and numeric PB error code across hops.
type RemoteError struct {
	Source  string
	Code    int32
	Message string
}

func (e *RemoteError) Error() string { return fmt.Sprintf("%s: %d: %s", e.Source, e.Code, e.Message) }

// DiscoveryError means the target RPC was never attempted.
type DiscoveryError struct {
	Service string
	Cause   error
}

func (e *DiscoveryError) Error() string { return fmt.Sprintf("discover %s: %v", e.Service, e.Cause) }
func (e *DiscoveryError) Unwrap() error { return e.Cause }
