package pb

import "errors"

type contentJSON struct {
	ImageText *ImageText `json:"image_text,omitempty"`
	Link      *Link      `json:"link,omitempty"`
	Video     *Video     `json:"video,omitempty"`
}

func (c *PostContent) MarshalJSON() ([]byte, error) {
	return marshalContentJSON(contentJSON{ImageText: c.GetImageText(), Link: c.GetLink(), Video: c.GetVideo()})
}

func (c *PostContent) UnmarshalJSON(data []byte) error {
	var wire contentJSON
	if err := unmarshalContentJSON(data, &wire); err != nil {
		return err
	}
	var bodies []isPostContent_Body
	if wire.ImageText != nil {
		bodies = append(bodies, &PostContent_ImageText{ImageText: wire.ImageText})
	}
	if wire.Link != nil {
		bodies = append(bodies, &PostContent_Link{Link: wire.Link})
	}
	if wire.Video != nil {
		bodies = append(bodies, &PostContent_Video{Video: wire.Video})
	}
	if len(bodies) != 1 {
		return errors.New("expected exactly one post type")
	}
	c.Body = bodies[0]
	return nil
}
