package timeline

import "github.com/nyan233/airim/service/timeline/client/model"

func (q *query) queue(kind string, recipient, author int64, post, notification string) error {
	id, err := randomID()
	if err != nil {
		return err
	}
	_, err = q.tx.Insert(q.ctx, &model.Outbox{EventId: id, EventType: kind, RecipientId: recipient, AuthorId: author, PostId: post, NotificationId: notification, DueAtMs: q.at})
	return err
}
