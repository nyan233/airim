package rpcerror

import "fmt"

// Status.code is numeric so it can carry both common and source-specific codes.
const (
	Success     = int32(ErrorCode_SUCCESS)
	SystemError = int32(ErrorCode_SYSTEM_ERROR)
)

// RemoteError retains the source service and numeric PB error code across hops.
type RemoteError struct {
	Source  string
	Code    int32
	Message string
}

func (e *RemoteError) Error() string { return fmt.Sprintf("%s: %d: %s", e.Source, e.Code, e.Message) }

// IsBusiness reports whether the code belongs to a service's business range.
func IsBusiness(code int32) bool {
	return code >= 10000 && code <= 20000
}

// FromStatus decodes the fields shared by the RPC and gateway status layouts.
func FromStatus(source string, code int32, message string) error {
	if code == Success {
		return nil
	}
	return &RemoteError{Source: source, Code: code, Message: message}
}

func (s *Status) RPCError() error {
	return FromStatus(s.GetSource(), s.GetCode(), s.GetMessage())
}

func (e *RemoteError) Status() *Status {
	return &Status{Source: e.Source, Code: e.Code, Message: e.Message}
}
