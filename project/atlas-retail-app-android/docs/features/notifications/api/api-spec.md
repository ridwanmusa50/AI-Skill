# Notifications API

Structure source: `gen2-notification-client-3` 1.0.0 and `gen2-engagement-client-1` 1.8.0. `NotificationsJourney` is in the retail nav. Envelope: raw resource. Auth: Backbase session.

The account picker on notification settings uses `GET arrangement-manager/client-api/v2/productsummary` from the accounts catalog.

Employee notification paths on the same client (`/client-api/v3/employee/notifications`) are not this journey.

## Flow

1. `GET notifications-service/client-api/v3/notifications`
2. Badge: `GET notifications-service/client-api/v3/notifications/unread-count`
3. Open one: `PATCH notifications-service/client-api/v3/notifications/{id}`. Mark a set read: `PUT notifications-service/client-api/v3/notifications/read`. Delete: `DELETE notifications-service/client-api/v3/notifications/{id}`.
4. Settings: `GET engagement/client-api/v1/notification-preferences`, then `POST` to create or `PUT engagement/client-api/v1/notification-preferences/{id}` to change.

## Errors

HTTP 401 Unauthorized. HTTP 404 when the id is gone. No `{ message, data }` wrapper.
