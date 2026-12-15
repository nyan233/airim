package binding

import (
	"bytes"
	"context"
	"errors"

	"github.com/nyan233/airim/client/core"
	"github.com/nyan233/airim/client/internal/contactqr"
	pb "github.com/nyan233/airim/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/emptypb"
)

func (c *Client) contact(ctx context.Context, request *pb.InvokeRequest) (proto.Message, error) {
	unmarshal := request.GetRequest().UnmarshalTo
	switch request.Route {
	case "runtime/ContactQR":
		in := new(userpb.IssueContactQRRequest)
		if err := unmarshal(in); err != nil {
			return nil, err
		}
		data, err := c.runtime.ContactQR(ctx, in.Refresh)
		if err != nil {
			return nil, err
		}
		code := new(userpb.ContactQRCode)
		if err := proto.Unmarshal(data, code); err != nil {
			return nil, err
		}
		var buf bytes.Buffer
		if err := contactqr.Encode(&buf, data); err != nil {
			return nil, err
		}
		return &pb.RuntimeContactImage{Image: buf.Bytes(), ExpiresAt: code.ExpiresAt}, nil
	case "runtime/ScanContactQR", "runtime/ScanContactFrame":
		in := new(pb.RuntimeContactImage)
		if err := unmarshal(in); err != nil {
			return nil, err
		}
		payload, err := contactqr.Decode(in.Image)
		// Most live frames contain no readable code. Keep looking locally,
		// but propagate errors from resolving an actual binary QR.
		if err != nil && request.Route == "runtime/ScanContactFrame" {
			return &userpb.ProfileResponse{}, nil
		}
		if err != nil {
			return nil, errors.New("无法识别二维码，请选择清晰的 AirIM 个人二维码图片")
		}
		profile, err := c.runtime.ResolveContactQR(ctx, payload)
		return &userpb.ProfileResponse{Profile: profile}, err
	case "runtime/RefreshContacts":
		if err := unmarshal(&emptypb.Empty{}); err != nil {
			return nil, err
		}
		return &emptypb.Empty{}, c.runtime.RefreshContacts(ctx)
	}
	in := new(pb.RuntimeContactTarget)
	if err := unmarshal(in); err != nil {
		return nil, err
	}
	if in.OwnerId <= 0 || in.PeerId <= 0 {
		return nil, errors.New("invalid contact")
	}
	switch request.Route {
	case "runtime/ContactProfile":
		profile, contact, err := c.runtime.ContactProfile(ctx, in.OwnerId, in.PeerId)
		return &pb.RuntimeContactPreview{Profile: profile, Contact: contact}, err
	case "runtime/ApplyContact":
		contact, err := c.runtime.ApplyContact(ctx, in.OwnerId, in.PeerId)
		return &contactpb.ContactResponse{Contact: contact}, err
	case "runtime/OpenPrivateChat":
		if in.OwnerId != c.runtime.Snapshot().OwnerId {
			return nil, core.ErrNoSession
		}
		return &emptypb.Empty{}, c.runtime.OpenPrivateChat(ctx, in.PeerId)
	}
	return nil, errors.New("unknown contact route")
}
