package metrics

import (
	"bytes"
	"errors"

	"github.com/prometheus/client_golang/prometheus"
	"github.com/prometheus/common/expfmt"
)

const (
	ContentType = "text/plain; version=0.0.4; charset=utf-8"
	MaxTextSize = 2 << 20
)

type textBuffer struct{ bytes.Buffer }

func (b *textBuffer) Write(p []byte) (int, error) {
	if len(p) > MaxTextSize-b.Len() {
		return 0, errors.New("metric snapshot exceeds size limit")
	}
	return b.Buffer.Write(p)
}

func (b *textBuffer) WriteString(s string) (int, error) {
	if len(s) > MaxTextSize-b.Len() {
		return 0, errors.New("metric snapshot exceeds size limit")
	}
	return b.Buffer.WriteString(s)
}

func Text(registry prometheus.Gatherer) ([]byte, error) {
	families, err := registry.Gather()
	if err != nil {
		return nil, err
	}
	var body textBuffer
	for _, family := range families {
		if _, err := expfmt.MetricFamilyToText(&body, family); err != nil {
			return nil, err
		}
	}
	return body.Bytes(), nil
}
