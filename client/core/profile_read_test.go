package core

import (
	"context"
	"testing"

	pb "github.com/nyan233/airim/client/pb"
	contact "github.com/nyan233/airim/client/pb/contact"
	message "github.com/nyan233/airim/client/pb/message"
	user "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
)

func profileRuntime(t testing.TB, count int) *Runtime {
	t.Helper()
	chat := &pb.ConversationState{PeerId: 7}
	for i := 1; i <= count; i++ {
		chat.Messages = append(chat.Messages, &message.Entry{MsgId: int64(i), SenderId: 7, Kind: message.Kind_KIND_TEXT, Content: &message.MessageContent{Body: &message.MessageContent_Text{Text: &message.TextContent{Text: "A local message"}}}})
	}
	const endpoint = "https://im.example.test"
	state := &pb.RuntimeState{OwnerId: 100, Session: testSession(), GatewayEndpoint: endpoint, DeviceInstanceId: "test", Conversations: []*pb.ConversationState{chat}}
	r, err := newRuntime(testInvoker(func(ctx context.Context, req proto.Message, route string) (proto.Message, error) {
		switch route {
		case "contact/Get":
			return &contact.ContactResponse{Contact: &contact.Contact{PeerId: 7}}, nil
		case "user/GetProfile":
			p := req.(*user.GetProfileRequest)
			return &user.ProfileResponse{Profile: &user.Profile{Id: p.UserId}}, nil
		case "user/GetMyProfile":
			if req.(*user.GetMyProfileRequest).SessionToken != state.Session.SessionToken {
				t.Fatal("wrong token")
			}
			return &user.MyProfileResponse{Profile: &user.Profile{Id: 100, Name: "updated"}}, nil
		}
		t.Fatalf("unexpected route %s", route)
		return nil, nil
	}), &RuntimeOptions{Initial: state}, endpoint)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { r.Close() })
	return r
}

func TestProfileReadRetainsPublishedState(t *testing.T) {
	r := profileRuntime(t, 10)
	before := r.state
	input := &user.GetProfileRequest{UserId: 7}
	if _, err := r.Invoke(t.Context(), input, "user/GetProfile"); err != nil {
		t.Fatal(err)
	}
	if _, _, err := r.ContactProfile(t.Context(), 100, 7); err != nil {
		t.Fatal(err)
	}
	if r.state != before || input.UserId != 7 {
		t.Fatal("read mutated runtime or caller")
	}
	mine := new(user.GetMyProfileRequest)
	result, err := r.Invoke(t.Context(), mine, "user/GetMyProfile")
	if err != nil {
		t.Fatal(err)
	}
	result.(*user.MyProfileResponse).Profile.Name = "host edit"
	if mine.SessionToken != "" {
		t.Fatal("modified caller request")
	}
	if r.state == before || before.Session.Profile.Name != "" || r.state.Session.Profile.Name != "updated" || len(r.state.Conversations[0].Messages) != 10 {
		t.Fatal("profile update did not publish an isolated state")
	}
}

func BenchmarkProfileReadWithHistory(b *testing.B) {
	r := profileRuntime(b, 10000)
	in := &user.GetProfileRequest{UserId: 7}
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		if _, err := r.Invoke(b.Context(), in, "user/GetProfile"); err != nil {
			b.Fatal(err)
		}
	}
}
