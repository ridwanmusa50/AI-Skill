# Messages API

Structure source: `gen2-message-client-5` 5.2.0 `MessagecenterApi`. `MessagesJourney` is in the retail nav. Service: `messages-service`. Envelope: raw resource. Auth: Backbase session.

Employee paths under `/client-api/v5/employee/` are on a different client and are not this inbox.

## Flow

1. Inbox: `GET messages-service/client-api/v5/message-center/messages/conversations`. Badge: `GET .../unread-conversation-count`.
2. Open: `GET .../messages/{id}/conversation`. Reply: `POST .../messages/{id}/reply`.
3. Mark read: `PUT .../messages/conversations/read`. Delete: `DELETE .../messages/conversations`.
4. New message: `GET .../topics`, then `POST .../messages`.
5. Drafts: `GET` and `POST .../messages/drafts`. Delete drafts: `DELETE .../messages/drafts`.

Attachments (`POST` and `GET .../attachments`) exist on the same client. Add them here when a compose screen uploads a file.

## Errors

HTTP 401 Unauthorized. HTTP 404 when the thread id is gone. HTTP 422 when the compose body fails validation. No `{ message, data }` wrapper.
