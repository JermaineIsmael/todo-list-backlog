# Todo API Overview

## Purpose

Todo API is an ASP.NET Core Web API for creating, viewing, updating, and deleting todo items.

## Technology

- .NET 10
- ASP.NET Core controllers
- Entity Framework Core
- Entity Framework Core InMemory and SQL Server providers
- Swagger UI in the Development environment

## Data model

Each todo item has the following fields:

| Field | Type | Description |
|---|---|---|
| `id` | integer (`long`) | Item identifier, assigned by Entity Framework Core when saved. |
| `name` | string or `null` | Todo item name. |
| `isComplete` | boolean | Whether the item is complete. |

## Storage and limitations

The application defaults to an in-memory database named `TodoList` for local
development; data is lost on restart. The Development App Service can instead
use Azure SQL Database, as described in [Local Development](development.md).

The API currently has no authentication or authorization policies. Do not expose it to untrusted clients without first adding appropriate access controls and validating the deployment configuration.

## Main project areas

- `Controllers/TodoItemsController.cs` — HTTP endpoints for todo items.
- `Models/TodoItem.cs` — todo item entity.
- `Models/TodoContext.cs` — Entity Framework Core database context.
- `Program.cs` — dependency injection and HTTP pipeline configuration.
