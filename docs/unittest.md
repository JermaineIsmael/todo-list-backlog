# Unit Testing

## Prerequisites

- .NET 10 SDK
- Run commands from the repository root

## Run the tests

Run the complete test project with:

```powershell
dotnet test .\TodoApi.Tests\TodoApi.Tests.csproj
```

To run only the todo controller test, use:

```powershell
dotnet test .\TodoApi.Tests\TodoApi.Tests.csproj --filter "FullyQualifiedName~TodoItemsControllerTests"
```

The test project uses xUnit and references the `TodoApi` application project.
`dotnet test` restores dependencies, builds the projects, and runs the tests.

## Current coverage

`TodoItemsControllerTests.GetTodoItemTitle_WhenNameMatches_ReturnsMatchingItem`
checks that `GetTodoItemTitle` returns the todo item whose name matches the
requested title. It seeds a matching item and an unrelated item, then verifies
that the returned item has the expected identifier, name, and completion state.

The test creates an Entity Framework Core InMemory database with a unique name
for each run and disposes its context afterward. It does not need the API to be
running or a separately configured database.

`TodoDatabaseConfigurationTests` also verifies provider selection and rejects
missing or invalid configuration. These unit tests do not connect to SQL Server
or verify migrations, HTTP routing, middleware, or the other controller actions.
