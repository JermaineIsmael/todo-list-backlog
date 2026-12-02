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

## CI/CD deployment

The [GitHub Actions workflow](../.github/workflows/todo-api-ci-cd.yml) builds, tests,
and publishes the API. It runs on pushes and pull requests that change `TodoApi/`,
`TodoApi.Tests/`, `variables/`, or the workflow file. Draft pull requests are skipped
until they are marked ready for review.

Deployment jobs run only for pushes to `main`, in this order:

| Job | GitHub environment | Template | App Service |
| --- | --- | --- | --- |
| `deploy-development` | Development | [dev.yml](../variables/dev.yml) | `as-devops-upskilling-dev` |
| `deploy-qa` | QA | [qa.yml](../variables/qa.yml) | `as-devops-upskilling-qa` |
| `deploy-staging` | Staging | [staging.yml](../variables/staging.yml) | `as-devops-upskilling-staging` |
| `deploy-production` | Production | [production.yml](../variables/production.yml) | `as-devops-upskilling-production` |

Each deployment job reads its template's `variables:` mapping and exports the values
as environment variables. Templates contain non-secret deployment values.
`appServiceName` is the complete app name, not a prefix. Development, QA, and Staging
also define the plan name, location, SKU, and runtime, and the Development, QA, and
Staging jobs provision those resources. Production defines the existing `rollback`
slot and does not provision infrastructure.

### GitHub environment setup

Create the `Development`, `QA`, `Staging`, and `Production` environments in
**Settings > Environments**. Each environment needs these secrets, copied from the
Microsoft Entra application or managed identity used for deployment:

- `AZURE_CLIENT_ID`
- `AZURE_TENANT_ID`
- `AZURE_SUBSCRIPTION_ID`

Add a federated credential to the Entra application for each environment, using the
subject `repo:JermaineIsmael/todo-list-backlog:environment:<name>`. The workflow
authenticates with OpenID Connect, so no client secret is stored in GitHub.

The identity needs permission to create resources in `rg-devops-upskilling-2026`
for the Development, QA, and Staging jobs, and permission to read and deploy to the
web apps and the Production slot. Configure required reviewers on the `Production`
environment, and restrict deployment branches to `main` for the deployment
environments.

## Production deployment slot

The `deploy-production` job in [the workflow](../.github/workflows/todo-api-ci-cd.yml)
deploys to the existing `rollback` slot of `as-devops-upskilling-production`, not
directly to the live production site. This is separate from the `deploy-staging` job's
standalone App Service.

- The App Service and slot must already exist in `rg-devops-upskilling-2026`.
  The plan must support deployment slots (Standard, Premium, or Isolated;
  Free/F1 does not). This job does not create or resize the plan.
- Create a slot named `rollback` before running the workflow. Changing the workflow
  does not rename an existing Azure slot.
- The Entra identity used by the `Production` environment needs permission to read
  and deploy to the slot. Keep required reviewers on the GitHub `Production`
  environment.
- Change `productionSlotName` in [production.yml](../variables/production.yml)
  if the existing slot has a different name.
- After deployment, the workflow queries the slot's actual hostname and calls
  `https://<slot-hostname>/api/TodoItems`. It requires HTTP 200 within five
  attempts, with a 15-second request timeout and 10 seconds between attempts.
  An unavailable endpoint fails the job.
- For the slot named `rollback`, the expected endpoint is
  `https://as-devops-upskilling-production-rollback.azurewebsites.net/api/TodoItems`.
  Use the queried hostname if Azure assigns a different one.
- There is no slot swap or traffic-routing change. Live production keeps serving
  its current deployment. Configure slot-specific application settings and
  approved test data before running the workflow.
- Despite its name, the `rollback` slot receives the new version in this
  workflow. It holds the previous production version only after a slot swap;
  deploying to it again would overwrite that version.

## Test results and coverage

The `build` job uploads the TRX test results and Cobertura coverage report as the
`test-results` workflow artifact. Download it from the workflow run summary.