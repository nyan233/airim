package pb

import "errors"

// The gateway uses JSON with snake_case field names. Keep protobuf's oneof
// wrappers out of the HTTP shape while retaining the union for PB clients.
type contentJSON struct {
	Call        *CallContent        `json:"call,omitempty"`
	ContactCard *ContactCardContent `json:"contact_card,omitempty"`
	Text        *TextContent        `json:"text,omitempty"`
	RichText    *RichTextContent    `json:"rich_text,omitempty"`
	Media       *MediaContent       `json:"media,omitempty"`
	Link        *LinkContent        `json:"link,omitempty"`
	Encrypted   *EncryptedContent   `json:"encrypted,omitempty"`
}

func (m *MessageContent) MarshalJSON() ([]byte, error) {
	return marshalContentJSON(contentJSON{Call: m.GetCall(), ContactCard: m.GetContactCard(), Text: m.GetText(), RichText: m.GetRichText(), Media: m.GetMedia(), Link: m.GetLink(), Encrypted: m.GetEncrypted()})
}

func (m *MessageContent) UnmarshalJSON(data []byte) error {
	var body contentJSON
	if err := unmarshalContentJSON(data, &body); err != nil {
		return err
	}
	var alternatives []isMessageContent_Body
	if body.Call != nil {
		alternatives = append(alternatives, &MessageContent_Call{Call: body.Call})
	}
	if body.ContactCard != nil {
		alternatives = append(alternatives, &MessageContent_ContactCard{ContactCard: body.ContactCard})
	}
	if body.Text != nil {
		alternatives = append(alternatives, &MessageContent_Text{Text: body.Text})
	}
	if body.RichText != nil {
		alternatives = append(alternatives, &MessageContent_RichText{RichText: body.RichText})
	}
	if body.Media != nil {
		alternatives = append(alternatives, &MessageContent_Media{Media: body.Media})
	}
	if body.Link != nil {
		alternatives = append(alternatives, &MessageContent_Link{Link: body.Link})
	}
	if body.Encrypted != nil {
		alternatives = append(alternatives, &MessageContent_Encrypted{Encrypted: body.Encrypted})
	}
	switch len(alternatives) {
	case 0:
		m.Body = nil
	case 1:
		m.Body = alternatives[0]
	default:
		return errors.New("message content has multiple variants")
	}
	return nil
}
