# Todo Items API Reference

The controller is available at `/api/TodoItems`. Requests and responses use JSON unless otherwise noted. The examples below use `https://localhost:PORT`; replace `PORT` with the HTTPS port shown when the application starts.

## Endpoints

| Method | Route | Description | Success response |
|---|---|---|---|
| `GET` | `/api/TodoItems` | List all todo items. | `200 OK` with an array. |
| `GET` | `/api/TodoItems/{id}` | Get an item by its numeric ID. | `200 OK` with an item. |
| `GET` | `/api/TodoItems/title/{title}` | Get the first item whose `name` matches the supplied title. | `200 OK` with an item. |
| `POST` | `/api/TodoItems` | Create an item. | `201 Created` with the created item and a location header. |
| `PUT` | `/api/TodoItems/{id}` | Replace/update an item. The route ID must match the body's `id`. | `204 No Content`. |
| `DELETE` | `/api/TodoItems/{id}` | Delete an item. | `204 No Content`. |

For item lookup and deletion, an item that does not exist returns `404 Not Found`. Updating with a route ID that differs from the body ID returns `400 Bad Request`.

## Item JSON

```json
{
  "id": 1,
  "name": "Write documentation",
  "isComplete": false
}
```

For creation, send `name` and `isComplete`; the server assigns the `id`.

## Examples

List items:

```http
GET /api/TodoItems
```

Create an item:

```http
POST /api/TodoItems
Content-Type: application/json

{
  "name": "Write documentation",
  "isComplete": false
}
```

Get by ID:

```http
GET /api/TodoItems/1
```

Find by name:

```http
GET /api/TodoItems/title/Write%20documentation
```

Update an item:

```http
PUT /api/TodoItems/1
Content-Type: application/json

{
  "id": 1,
  "name": "Review documentation",
  "isComplete": true
}
```

Delete an item:

```http
DELETE /api/TodoItems/1
```

## Interactive API documentation

When running in the Development environment, Swagger UI is available at `/swagger`.
