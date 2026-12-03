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

Use Swagger UI or send a request to `GET /api/TodoItems`. By default, the local in-memory database starts empty, so the response is initially an empty array. Create todo items with `POST /api/TodoItems`; local data is cleared when the application process ends.

## Run the unit tests

See [Unit Testing](unittest.md) for the test command, current coverage, and
details about the test setup.

## Configuration notes

- `Storage:Provider` selects `InMemory` or `SqlServer`. The default is the
  `TodoList` in-memory database. SQL Server requires the `TodoDb` connection
  string and fails at startup if it is missing. The Development App Service
  deployment configures SQL Server explicitly; other environments retain their
  existing configuration until they are set up separately.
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

Deployment jobs run only for pushes to `main`. Currently only Development is
enabled in the workflow; QA, Staging, and Production are commented out.
When enabled, their intended order is:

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

Add a federated credential to the Entra application or managed identity for each
environment. Copy the exact `subject claim` from that environment's Azure login
step: its format can include immutable repository and owner IDs. Use issuer
`https://token.actions.githubusercontent.com` and audience `api://AzureADTokenExchange`.
All three values must match the token. The workflow authenticates with OpenID
Connect, so no client secret is stored in GitHub.

The identity needs permission to create resources in `rg-devops-upskilling-2026`
for the Development, QA, and Staging jobs, and permission to read and deploy to the
web apps and the Production slot. Configure required reviewers on the `Production`
environment, and restrict deployment branches to `main` for the deployment
environments.

### Development Azure SQL setup

The Development deployment uses Azure SQL Database with a user-assigned managed
identity. The API remains publicly accessible and has no authentication: **anyone
who can reach it can read, create, update, and delete persisted todo items.**
Use only disposable demo data; add access controls before using sensitive data.
Azure SQL Database and networking resources incur charges.

1. **Provision the database separately.** Use the manually triggered
   [Development SQL infrastructure workflow](../.github/workflows/development-sql-infrastructure.yml)
   or deploy [development-sql.bicep](../infrastructure/development-sql.bicep)
   with Azure CLI. The template creates an Entra-only SQL server and a Basic
   database, with public networking enabled and no firewall rules by default.
   The resource group must already exist.

   For the GitHub workflow, first create a `Development-Infrastructure`
   environment in **Settings > Environments**. Add the `AZURE_CLIENT_ID`,
   `AZURE_TENANT_ID`, and `AZURE_SUBSCRIPTION_ID` environment secrets. Use a
   user-assigned managed identity with permissions to deploy resources and
   configure the SQL server's Entra administrator in the target resource group.
   Add an OIDC federated credential to that identity for the exact
   `Development-Infrastructure` environment subject, issuer
   `https://token.actions.githubusercontent.com`, and audience
   `api://AzureADTokenExchange`. The subject format can include immutable owner
   and repository IDs; verify the exact subject in the Azure login log.
   Configure required reviewers and restrict deployment branches to `main`;
   check that these protection rules are available for your repository.

   After the workflow is on the default branch, open **Actions > Development
   SQL infrastructure > Run workflow** and select `main`. Supply the existing
   resource group, an Azure SQL region (for example `westus3`), a globally
   unique SQL server name, a database name, and an existing Entra administrator's
   login and object ID. The region can differ from the resource group's location;
   consider data residency, latency, and cost when choosing it. Select `preview`
   first and inspect the Azure what-if output. A successful preview does not
   guarantee that Azure will allow resource creation in that region. Run it again
   with the same inputs and select `deploy` to apply the template. A deployment also prints a what-if
   result, but does not pause between that preview and applying changes. Each
   run uses the template and inputs selected for that run; review the template
   and what-if output again before reapplying to existing resources. An existing
   SQL server cannot be moved to another region by changing this input; inspect
   any resource left by a failed deployment before retrying with a different
   region or server name.

   Alternatively, sign in with `az login`, select the target subscription, and
   run the following command from the repository root:

   ```powershell
   az deployment group create `
     --resource-group "<sql-resource-group>" `
     --template-file .\infrastructure\development-sql.bicep `
     --parameters sqlServerName="<unique-sql-server-name>" `
                  databaseName="<development-database-name>" `
                  location="<azure-region>" `
                  administratorLogin="<entra-admin-display-name>" `
                  administratorObjectId="<entra-admin-object-id>"
   ```

   The signed-in tenant is used by default. If `location` is omitted from the
   CLI command, the template uses the resource group's location.
   `administratorObjectId` is the Entra
   object ID, not an application client ID. Provisioning needs appropriate Azure
   permissions, including permission to configure the Entra administrator.
   The template's `firewallRules` parameter can also be used for explicit IP
   ranges; never add the `0.0.0.0` Azure-services-wide rule.

2. **Configure network access.** Add individual SQL server firewall rules for
   the Development App Service's possible outbound IP addresses and the IP
   address of the administrator's workstation. Use the portal or
   `az sql server firewall-rule create`. To list the App Service addresses:

   ```powershell
   az webapp show --resource-group "rg-devops-upskilling-2026" `
     --name "as-devops-upskilling-dev" --query possibleOutboundIpAddresses -o tsv
   ```

   The App Service must already exist for this command. Its outbound addresses
   can change, so review the rules after changes. If SQL redirect connectivity is
   used, the network must permit the required outbound ports as well as 1433.
   The migration action temporarily adds a rule for the GitHub-hosted runner;
   verify it is removed after the run, especially if a run is cancelled.

3. **Create the SQL user.** Connect to the new database as the configured Entra
   administrator using a SQL client supporting Entra authentication. Replace the
   placeholder below with the exact display name of the user-assigned managed
   identity used by both the app and GitHub Actions:

   ```sql
   CREATE USER [<managed-identity-name>] FROM EXTERNAL PROVIDER;
   ALTER ROLE db_datareader ADD MEMBER [<managed-identity-name>];
   ALTER ROLE db_datawriter ADD MEMBER [<managed-identity-name>];
   ALTER ROLE db_ddladmin ADD MEMBER [<managed-identity-name>];
   ```

   Entra identity resolution may require directory permissions; see Azure SQL's
   guidance for creating Entra users. Because the same identity is used for
   deployment and runtime, the app also has schema-change permissions. This is
   a temporary demo trade-off; use separate identities to limit runtime access.
   Existing in-memory todo items are not migrated.

4. **Configure GitHub.** In **Settings > Environments > Development**, add
   environment variables `SQL_SERVER_NAME`, `SQL_DATABASE_NAME`,
   `APP_IDENTITY_RESOURCE_ID`, and `APP_IDENTITY_CLIENT_ID`. The last two refer
   to the user-assigned identity attached to the App Service; its resource ID and
   client ID can be obtained with `az identity show`. The deployment identity
   needs permission to assign that identity to the App Service.

   Create a separate `Development-Migrations` environment with required
   reviewers and a `main` branch restriction. Set its `SQL_SERVER_NAME` and
   `SQL_DATABASE_NAME` variables to the same values. Add the same three Azure
   identity secrets listed above, and add another federated credential on the
   identity for this environment's exact OIDC subject. Required reviewers and
   other protection rules depend on your GitHub plan and repository visibility;
   verify the approval rule is available and active before proceeding.

   The GitHub identity also needs permission to create and remove SQL server
   firewall rules, such as an appropriately scoped `SQL Security Manager` role.
   This Azure role is separate from the SQL database roles in step 3.

5. **Apply the initial migration and deploy.** A push to `main` runs
   [the CI/CD workflow](../.github/workflows/todo-api-ci-cd.yml). Its build
   job publishes the idempotent SQL script as the `development-migration-sql`
   artifact. Inspect it, then approve the protected `Development-Migrations`
   job. The Development app deployment runs only after the migration succeeds
   and checks that both environments point to the same database. Verify its
   smoke test passes. If the run starts before setup is complete, finish setup
   and rerun the failed jobs.

For future model changes, create an EF Core SQL Server migration with
`Storage__Provider=SqlServer` and a `ConnectionStrings__TodoDb` value set in
the shell and commit the generated migration. The approved migration job runs
before the Development deployment on `main`. The generated
script uses migration history; it does not automatically undo changes. Plan
backups and rollback separately.

### Development integration resources

The manually triggered
[Deploy Development resources workflow](../.github/workflows/development-resources-infrastructure.yml)
provisions a Storage account (Standard LRS), Data Factory (Git integration off),
API Management (Developer tier), Service Bus namespace (Basic) with queues, and a
Logic App (Consumption) into the existing `rg-devops-upskilling-2026` group. The
entry point is [development-resources.bicep](../infrastructure/development-resources.bicep)
with modules under `infrastructure/modules/`. Resource names use a suffix derived
from the resource group ID.

- Create the `APIM_PUBLISHER_EMAIL` variable in the `Development-Infrastructure`
  environment. The workflow fails before deploying if it is empty and API Management
  is selected.
- Choose resources with the checkboxes (`deploy_storage`, `deploy_data_factory`,
  `deploy_api_management`, `deploy_service_bus`, `deploy_logic_app`). All are selected
  by default. Uncheck the others, for example to deploy only Service Bus. At least one
  must be selected. The queue list applies only when Service Bus is selected.
- Run with `preview` first to review the what-if output. `deploy` applies the
  same template.
- Deployments use Incremental mode. Unchecking a resource skips it but does not delete
  it if it already exists. Remove deselected resources manually in the portal if needed.
- The App Service identity `mi-devops-upskilling` receives a built-in role on each
  resource. The roles are Contributor-level (Data Factory Contributor, API
  Management Service Contributor, Logic App Contributor) and Storage Blob Data
  Contributor, Service Bus Data Sender and Receiver. Narrow them if the app only needs
  part of each resource.
- API Management Developer tier has no SLA and can take 30–45 minutes to deploy.
  The job timeout is 90 minutes. Developer tier is for non-production use.
- The Logic App contains only a placeholder HTTP trigger and no actions yet.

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