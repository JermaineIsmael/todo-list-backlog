# Local Development

## Prerequisites

- .NET 10 SDK
- A terminal in the project directory

## Restore and build

From the `TodoApi` directory, run:

```powershell
dotnet restore
dotnet build
```

## Run the application

```powershell
dotnet run
```

The console output displays the local HTTP and HTTPS addresses. In the Development environment, open `/swagger` on one of those addresses to view and try the API.

## Verify the API

Use Swagger UI or send a request to `GET /api/TodoItems`. The in-memory database starts empty, so the response is initially an empty array. Create todo items with `POST /api/TodoItems`; the stored data is cleared when the application process ends.

## Run the unit tests

See [Unit Testing](unittest.md) for the test command, current coverage, and
details about the test setup.

## Configuration notes

- The application uses the `TodoList` Entity Framework Core InMemory database.
- Swagger is enabled locally in the `Development` environment. To enable it in the
  deployed development app without changing the environment, add an App Service
  application setting named `EnableSwagger` with the value `true`. The default
  is `false`. Restrict access to the app before enabling Swagger: this setting
  does not add authentication or protect the API.
- HTTPS redirection is enabled; use the HTTPS address printed at startup when testing.
- The project targets `net10.0`. Install a compatible SDK before building.

## Pipeline variable templates

Each deployment stage loads its own variable template:

| Stage | Template | App Service |
| --- | --- | --- |
| Development | [dev.yml](../variables/dev.yml) | `as-devops-upskilling-dev` |
| QA | [qa.yml](../variables/qa.yml) | `as-devops-upskilling-qa` |
| Staging | [staging.yml](../variables/staging.yml) | `as-devops-upskilling-staging` |
| Production | [production.yml](../variables/production.yml) | `as-devops-upskilling-production` |

Templates contain non-secret deployment values. `appServiceName` is the complete
app name, not a prefix. Development, QA, and Staging also define the plan name,
location, SKU, and runtime. Production defines the existing `rollback` slot and
does not provision infrastructure. Shared build settings stay in the main YAML.
Pipeline and variable-template changes are included in CI and PR path filters.

The pipeline loads the `DevOpsEnvironment` Azure DevOps Library variable group.
Its `serviceConnectionDevOps` variable supplies the service connection name through
the existing `azureSubscription` variable; all other YAML configuration values
remain local. Authorize the pipeline to use both the group and the referenced
service connection. This value must be a connection name, not a client secret or
token. Service connection names are not credentials; keeping this Library value
secret may prevent Azure DevOps from resolving the connection during resource
validation. If that occurs, make the connection-name variable non-secret while
keeping actual credentials managed by the service connection.

## Production deployment slot

The `Deploy_Production` stage in [the pipeline](../azure-pipelines.yml) deploys to
the existing `rollback` slot of `as-devops-upskilling-production`, not directly to
the live production site. This is separate from the `Deploy_Staging` stage's
standalone App Service.

- The App Service and slot must already exist in `rg-devops-upskilling-2026`.
  The plan must support deployment slots (Standard, Premium, or Isolated;
  Free/F1 does not). This stage does not create or resize the plan.
- Create a slot named `rollback` before running the pipeline. Changing the YAML
  does not rename the existing Azure slot named `staging`.
- The `sc-devops-upskilling` service connection needs permission to read and
  deploy to the slot. Keep approval checks on the Azure DevOps `Production`
  environment.
- Change `productionSlotName` in [production.yml](../variables/production.yml)
  if the existing slot has a different name.
- After deployment, the pipeline queries the slot's actual hostname and calls
  `https://<slot-hostname>/api/TodoItems`. It requires HTTP 200 within five
  attempts, with a 15-second request timeout and 10 seconds between attempts.
  An unavailable endpoint fails the stage.
- For the slot named `rollback`, the expected endpoint is
  `https://as-devops-upskilling-production-rollback.azurewebsites.net/api/TodoItems`.
  Use the queried hostname if Azure assigns a different one.
- There is no slot swap or traffic-routing change. Live production keeps serving
  its current deployment. Configure slot-specific application settings and
  approved test data before running the pipeline.
- Despite its name, the `rollback` slot receives the new version in this
  workflow. It holds the previous production version only after a slot swap;
  deploying to it again would overwrite that version.
