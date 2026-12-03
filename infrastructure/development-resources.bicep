targetScope = 'resourceGroup'

@description('Azure region for all Development resources, for example westus3.')
param location string = resourceGroup().location

@description('Object (principal) ID of the App Service user-assigned managed identity that is granted access to these resources.')
param appIdentityPrincipalId string

@description('Publisher email for API Management. Receives administrative notifications.')
param apimPublisherEmail string

@description('Publisher (organization) name shown by API Management.')
param apimPublisherName string

@description('Service Bus queue names to create in the Development namespace.')
param serviceBusQueueNames array = []

@description('Deploy the Storage account.')
param deployStorage bool = true

@description('Deploy the Data Factory.')
param deployDataFactory bool = true

@description('Deploy the API Management instance.')
param deployApiManagement bool = true

@description('Deploy the Service Bus namespace and queues.')
param deployServiceBus bool = true

@description('Deploy the Logic App.')
param deployLogicApp bool = true

var nameSuffix = uniqueString(resourceGroup().id)

module storageAccount 'modules/storage-account.bicep' = if (deployStorage) {
  name: 'storage-account'
  params: {
    name: 'stdevopsdev${take(nameSuffix, 8)}'
    location: location
    appIdentityPrincipalId: appIdentityPrincipalId
  }
}

module serviceBus 'modules/service-bus.bicep' = if (deployServiceBus) {
  name: 'service-bus'
  params: {
    name: 'sb-devops-upskilling-dev-${nameSuffix}'
    location: location
    appIdentityPrincipalId: appIdentityPrincipalId
    queueNames: serviceBusQueueNames
  }
}

module dataFactory 'modules/data-factory.bicep' = if (deployDataFactory) {
  name: 'data-factory'
  params: {
    name: 'adf-devops-upskilling-dev-${nameSuffix}'
    location: location
    appIdentityPrincipalId: appIdentityPrincipalId
  }
}

module apiManagement 'modules/api-management.bicep' = if (deployApiManagement) {
  name: 'api-management'
  params: {
    name: 'apim-devops-upskilling-dev-${nameSuffix}'
    location: location
    appIdentityPrincipalId: appIdentityPrincipalId
    publisherEmail: apimPublisherEmail
    publisherName: apimPublisherName
  }
}

module logicApp 'modules/logic-app.bicep' = if (deployLogicApp) {
  name: 'logic-app'
  params: {
    name: 'logic-devops-upskilling-dev-${nameSuffix}'
    location: location
    appIdentityPrincipalId: appIdentityPrincipalId
  }
}

output storageAccountName string = storageAccount.?outputs.name ?? ''
output serviceBusNamespaceName string = serviceBus.?outputs.name ?? ''
output dataFactoryName string = dataFactory.?outputs.name ?? ''
output apiManagementName string = apiManagement.?outputs.name ?? ''
output logicAppName string = logicApp.?outputs.name ?? ''
