@description('Data Factory name, 3-63 characters, letters, numbers, and hyphens.')
param name string

@description('Azure region for the Data Factory.')
param location string

@description('Object (principal) ID of the identity that manages the Data Factory.')
param appIdentityPrincipalId string

// Data Factory Contributor
var dataFactoryContributorRoleId = '673868aa-7521-48a0-acc6-0f60742d39f5'

resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' = {
  name: name
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  properties: {}
}

resource appIdentityFactoryAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(dataFactory.id, appIdentityPrincipalId, dataFactoryContributorRoleId)
  scope: dataFactory
  properties: {
    principalId: appIdentityPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', dataFactoryContributorRoleId)
  }
}

output name string = dataFactory.name
