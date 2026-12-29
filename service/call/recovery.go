package call

import "github.com/nyan233/airim/service/call/client/pb"

func clearRecovery(v *pb.Stored) {
	c := v.Call
	if c.RecoveryId != "" {
		v.LastRecoveryId = c.RecoveryId
	}
	c.RecoveryId = ""
	c.RecoveryReady = false
	v.CallerReady, v.CalleeReady = false, false
}

// Both participants may detect a broken path. Only the caller offers, after
// each device has acknowledged this round on the current signaling path.
func applyRecovery(v *pb.Stored, r *pb.SyncRequest, caller bool, now int64) (bool, error) {
	c := v.Call
	if !c.RecoverySupported || c.Phase != pb.Phase_CONNECTED {
		return false, nil
	}
	if r.CancelRecovery != "" && r.CancelRecovery == c.RecoveryId {
		clearRecovery(v)
		c.Version++
		return true, nil
	}
	if r.RequestRecovery != "" && !requestID.MatchString(r.RequestRecovery) {
		return false, invalid()
	}
	if r.RequestRecovery != "" && c.RecoveryId == "" && r.RequestRecovery != v.LastRecoveryId {
		// Debounce a new incident, not every restart for the entire call.
		if v.RecoveredAt != 0 && now-v.RecoveredAt < 5000 {
			return false, nil
		}
		c.RecoveryId = r.RequestRecovery
	} else if c.RecoveryId == "" || (r.ReadyFor != c.RecoveryId && r.RequestRecovery == "") {
		return false, nil
	}
	ready := &v.CalleeReady
	if caller {
		ready = &v.CallerReady
	}
	if *ready {
		// A missed MQTT notification must not cost a full 20s heartbeat.
		// Until both devices acknowledge, bound repeat hints to one per 3s.
		if !c.RecoveryReady && r.RequestRecovery == c.RecoveryId && now-v.RecoveryStarted >= 3000 {
			v.RecoveryStarted = now
			c.Version++
			return true, nil
		}
		return false, nil
	}
	*ready = true
	v.RecoveryStarted = now
	c.RecoveryReady = v.CallerReady && v.CalleeReady
	c.Version++
	return true, nil
}
