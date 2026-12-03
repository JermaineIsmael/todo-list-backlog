@description('Logic App (Consumption) workflow name.')
param name string

@description('Azure region for the Logic App.')
param location string

@description('Object (principal) ID of the identity that manages the Logic App.')
param appIdentityPrincipalId string

// Logic App Contributor
var logicAppContributorRoleId = '87a39d53-fc1b-424a-814c-f7e04687dc9e'

// Consumption plan: this creates only the workflow resource. The placeholder workflow has a manual HTTP trigger and no actions.
resource logicApp 'Microsoft.Logic/workflows@2019-05-01' = {
  name: name
  location: location
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      contentVersion: '1.0.0.0'
      parameters: {}
      triggers: {
        manual: {
          type: 'Request'
          kind: 'Http'
          inputs: {
            schema: {}
          }
        }
      }
      actions: {}
      outputs: {}
    }
  }
}

resource appIdentityLogicAppAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(logicApp.id, appIdentityPrincipalId, logicAppContributorRoleId)
  scope: logicApp
  properties: {
    principalId: appIdentityPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', logicAppContributorRoleId)
  }
}

output name string = logicApp.name
