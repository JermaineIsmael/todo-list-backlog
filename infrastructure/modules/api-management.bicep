@description('API Management service name, globally unique, 1-50 characters.')
param name string

@description('Azure region for API Management.')
param location string

@description('Object (principal) ID of the identity that manages the API Management service.')
param appIdentityPrincipalId string

@description('Publisher email for API Management. Receives administrative notifications.')
param publisherEmail string

@description('Publisher (organization) name shown by API Management.')
param publisherName string

// API Management Service Contributor
var apimContributorRoleId = '312a565d-c81f-4fd8-895a-4e21e48d571c'

// Developer tier has no SLA and takes roughly 30-45 minutes to deploy.
resource apiManagement 'Microsoft.ApiManagement/service@2024-05-01' = {
  name: name
  location: location
  sku: {
    name: 'Developer'
    capacity: 1
  }
  properties: {
    publisherEmail: publisherEmail
    publisherName: publisherName
  }
}

resource appIdentityApimAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(apiManagement.id, appIdentityPrincipalId, apimContributorRoleId)
  scope: apiManagement
  properties: {
    principalId: appIdentityPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', apimContributorRoleId)
  }
}

output name string = apiManagement.name
