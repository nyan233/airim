package core

import (
	"cmp"
	"context"
	"errors"
	"slices"
	"strings"
	"time"
	"unicode/utf8"

	clientpb "github.com/nyan233/airim/client/pb"
	contactpb "github.com/nyan233/airim/client/pb/contact"
	mqttpb "github.com/nyan233/airim/client/pb/mqtt"
	"github.com/nyan233/airim/client/pb/rpcerror"
	userpb "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
)

func (r *Runtime) SearchProfiles(ctx context.Context, name, cursor string) (*userpb.SearchProfilesResponse, error) {
	name = strings.TrimSpace(name)
	if name == "" || !utf8.ValidString(name) || utf8.RuneCountInString(name) > 32 {
		return nil, errors.New("enter a name of 1–32 characters")
	}
	res, err := r.Invoke(ctx, &userpb.SearchProfilesRequest{Name: name, Cursor: cursor}, "user/SearchProfiles")
	if err != nil {
		return nil, err
	}
	return res.(*userpb.SearchProfilesResponse), nil
}

func (r *Runtime) ContactQR(ctx context.Context, refresh bool) ([]byte, error) {
	res, err := r.Invoke(ctx, &userpb.IssueContactQRRequest{Refresh: refresh}, "user/IssueContactQR")
	if err != nil {
		return nil, err
	}
	return proto.Marshal(res.(*userpb.ContactQRResponse).Code)
}

func (r *Runtime) ResolveContactQR(ctx context.Context, data []byte) (*userpb.Profile, error) {
	var result *userpb.Profile
	err := r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		c := &userpb.ContactQRCode{}
		if len(data) > 512 || proto.Unmarshal(data, c) != nil || c.Version != 1 || c.Purpose != "airim.contact" ||
			c.Issuer == "" || c.UserId <= 0 || c.GeneratedAt <= 0 ||
			c.ExpiresAt <= c.GeneratedAt || len(c.Proof) != 32 || len(c.ProtoReflect().GetUnknown()) != 0 {
			return errors.New("invalid contact QR code for this server")
		}
		if c.ExpiresAt <= time.Now().Unix() {
			return errors.New("contact QR code expired, ask for a refresh")
		}
		// Sessions saved before contact discovery do not pin the issuing server.
		// Learn it from our own non-rotating code, never from the scanned input.
		if state.Session.ContactIssuer == "" {
			own, err := invoke[*userpb.ContactQRResponse](ctx, r, "user/IssueContactQR", &userpb.IssueContactQRRequest{SessionToken: token})
			if err != nil {
				return err
			}
			if own.GetCode().GetUserId() != state.OwnerId || own.Code.GetIssuer() == "" {
				return errors.New("invalid contact QR issuer")
			}
			state.Session.ContactIssuer = own.Code.Issuer
			if err := r.commit(state); err != nil {
				return err
			}
		}
		if c.Issuer != state.Session.ContactIssuer {
			return errors.New("invalid contact QR code for this server")
		}
		res, err := invoke[*userpb.ProfileResponse](ctx, r, "user/ResolveContactQR", &userpb.ResolveContactQRRequest{SessionToken: token, Code: c})
		if err != nil {
			return err
		}
		if res.GetProfile().GetId() != c.UserId {
			return errors.New("contact QR profile mismatch")
		}
		result = res.Profile
		return nil
	})
	return result, err
}

// ContactProfile never mutates a relationship. The owner belongs to the selected result.
func (r *Runtime) ContactProfile(ctx context.Context, owner, peer int64) (*userpb.Profile, *contactpb.Contact, error) {
	var profile *userpb.Profile
	var contact *contactpb.Contact
	err := r.withPublishedState(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil || owner != state.OwnerId {
			return ErrNoSession
		}
		if peer != owner {
			relation, err := invoke[*contactpb.ContactResponse](ctx, r, "contact/Get", &contactpb.PeerRequest{SessionToken: token, PeerId: peer})
			if err != nil {
				return err
			}
			contact = relation.GetContact()
		}
		res, err := invoke[*userpb.ProfileResponse](ctx, r, "user/GetProfile", &userpb.GetProfileRequest{UserId: peer})
		if err != nil {
			return err
		}
		if res.GetProfile().GetId() != peer {
			return errors.New("profile mismatch")
		}
		profile = res.Profile
		return nil
	})
	return profile, contact, err
}

// ApplyContact persists the operation before sending. An unknown outcome is retried
// with the same ID even after a restart, and only after explicit confirmation.
func (r *Runtime) ApplyContact(ctx context.Context, owner, peer int64) (*contactpb.Contact, error) {
	var contact *contactpb.Contact
	err := r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil || owner != state.OwnerId {
			return ErrNoSession
		}
		i := slices.IndexFunc(state.PendingApplications, func(p *clientpb.PendingApplication) bool { return p.ContactId == peer })
		if i < 0 {
			id, err := newID()
			if err != nil {
				return err
			}
			i = len(state.PendingApplications)
			state.PendingApplications = append(state.PendingApplications, &clientpb.PendingApplication{ContactId: peer, RequestId: id})
			if err := r.commit(state); err != nil {
				return err
			}
		}
		res, err := invoke[*contactpb.ContactResponse](ctx, r, "contact/Apply", &contactpb.ApplyRequest{SessionToken: token, ContactId: peer, RequestId: state.PendingApplications[i].RequestId})
		if err != nil {
			var remote *rpcerror.RemoteError
			if !errors.As(err, &remote) || !rpcerror.IsBusiness(remote.Code) || (remote.Source != "contact" && remote.Source != "user") {
				return err
			}
		}
		contact = res.GetContact()
		state.PendingApplications = slices.Delete(state.PendingApplications, i, i+1)
		return errors.Join(err, r.commit(state))
	})
	return contact, err
}

func (r *Runtime) listContacts(ctx context.Context, token string, kind contactpb.State) ([]*contactpb.Contact, error) {
	var rows []*contactpb.Contact
	for after := int64(0); ; {
		page, err := invoke[*contactpb.ListResponse](ctx, r, "contact/List", &contactpb.ListRequest{SessionToken: token, State: kind, AfterPeerId: after, Limit: 100})
		if err != nil {
			return nil, err
		}
		rows = append(rows, page.Contacts...)
		if page.NextPeerId == 0 {
			return rows, nil
		}
		if page.NextPeerId <= after {
			return nil, errors.New("invalid contact cursor")
		}
		after = page.NextPeerId
	}
}

func dismiss(state *clientpb.RuntimeState, peer, version int64) {
	for _, d := range state.DismissedGreetings {
		if d.OwnerId == state.OwnerId && d.PeerId == peer {
			d.ApplicationVersion = max(d.ApplicationVersion, version)
			return
		}
	}
	state.DismissedGreetings = append(state.DismissedGreetings, &clientpb.GreetingDismissal{OwnerId: state.OwnerId, PeerId: peer, ApplicationVersion: version})
}

func greetingDone(state *clientpb.RuntimeState, peer, version, at int64) bool {
	for _, d := range state.DismissedGreetings {
		if d.OwnerId == state.OwnerId && d.PeerId == peer && d.ApplicationVersion >= version {
			return true
		}
	}
	for _, chat := range state.Conversations {
		if chat.PeerId == peer && chat.GroupId == "" {
			for _, m := range chat.Messages {
				if m.SentAtMs >= at {
					dismiss(state, peer, version)
					return true
				}
			}
		}
	}
	return false
}

func (r *Runtime) OpenPrivateChat(ctx context.Context, peer int64) error {
	return r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		if _, err := sessionToken(state); err != nil {
			return err
		}
		for _, c := range state.Contacts {
			if c.PeerId == peer && c.CanGreet {
				dismiss(state, peer, c.ApplicationVersion)
				return r.commit(state)
			}
		}
		return nil
	})
}

var errDuplicateContactEvent = errors.New("duplicate contact notification")

func (r *Runtime) RefreshContacts(ctx context.Context) error {
	return r.refreshContacts(ctx, "", nil)
}

func (r *Runtime) refreshContacts(ctx context.Context, expected string, event *mqttpb.Notification) error {
	return r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		if expected != "" && expected != token {
			return context.Canceled
		}
		if id := event.GetEventId(); id != "" && slices.Contains(state.ContactEventIds, id) {
			return errDuplicateContactEvent
		}
		var hint *contactpb.ContactAcceptedHint
		if event.GetEventType() == "contact.accepted" {
			hint = &contactpb.ContactAcceptedHint{}
			if proto.Unmarshal(event.Payload, hint) != nil || hint.PeerId <= 0 || hint.ApplicationVersion <= 0 || hint.AcceptedAtMs <= 0 {
				return errors.New("invalid contact acceptance hint")
			}
		}
		pending, err := r.listContacts(ctx, token, contactpb.State_STATE_PENDING)
		if err != nil {
			return err
		}
		contacts, err := r.listContacts(ctx, token, contactpb.State_STATE_ACCEPTED)
		if err != nil {
			return err
		}
		var greetings []*clientpb.Greeting
		for _, c := range contacts {
			if !c.CanGreet || c.State != contactpb.State_STATE_ACCEPTED || c.RequestedBy != state.OwnerId ||
				c.AcceptedAtMs <= 0 || c.ApplicationVersion <= 0 || greetingDone(state, c.PeerId, c.ApplicationVersion, c.AcceptedAtMs) {
				continue
			}
			if hint != nil && hint.PeerId == c.PeerId && (hint.ApplicationVersion != c.ApplicationVersion || hint.AcceptedAtMs != c.AcceptedAtMs) {
				// A delayed event may neither create nor erase a newer greeting.
				for _, g := range state.Greetings {
					if g.PeerId == c.PeerId && g.ApplicationVersion == c.ApplicationVersion {
						greetings = append(greetings, g)
					}
				}
				continue
			}
			if r.Paged() {
				current, err := r.pages.read(state.OwnerId, &clientpb.StoreRequest{Operation: clientpb.StoreOperation_STORE_MESSAGE, Chat: &clientpb.StoreChat{PeerId: c.PeerId}})
				if err != nil {
					return err
				}
				if len(current.Entries) > 0 && current.Entries[0].SentAtMs >= c.AcceptedAtMs {
					dismiss(state, c.PeerId, c.ApplicationVersion)
					continue
				}
			}
			pref, err := invoke[*userpb.PreferencesResponse](ctx, r, "user/GetConversationPreferences", &userpb.GetConversationPreferencesRequest{PeerId: c.PeerId, SessionToken: token})
			if err != nil {
				return err
			}
			if pref.GetPreferences().GetHidden() || pref.GetPreferences().GetBlocked() {
				continue
			}
			profile, err := invoke[*userpb.ProfileResponse](ctx, r, "user/GetProfile", &userpb.GetProfileRequest{UserId: c.PeerId})
			if err != nil {
				return err
			}
			p := profile.GetProfile()
			if p.GetIsBot() {
				continue
			}
			greetings = append(greetings, &clientpb.Greeting{PeerId: c.PeerId, ApplicationVersion: c.ApplicationVersion, AcceptedAtMs: c.AcceptedAtMs, Name: p.GetName(), AvatarUrl: p.GetAvatarUrl(), Pinned: pref.GetPreferences().GetPinned()})
		}
		slices.SortStableFunc(greetings, func(a, b *clientpb.Greeting) int {
			if a.Pinned != b.Pinned {
				if a.Pinned {
					return -1
				}
				return 1
			}
			return cmp.Compare(b.AcceptedAtMs, a.AcceptedAtMs)
		})
		state.Contacts, state.Applications, state.Greetings = contacts, pending, greetings
		if id := event.GetEventId(); id != "" {
			state.ContactEventIds = append(state.ContactEventIds, id)
			if len(state.ContactEventIds) > 128 {
				state.ContactEventIds = state.ContactEventIds[1:]
			}
		}
		return r.commit(state)
	})
}
