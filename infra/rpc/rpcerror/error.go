package rpcerror

import "fmt"

// RemoteError retains the source service and numeric PB error code across hops.
type RemoteError struct {
	Source  string
	Code    int32
	Message string
}

func (e *RemoteError) Error() string { return fmt.Sprintf("%s: %d: %s", e.Source, e.Code, e.Message) }
