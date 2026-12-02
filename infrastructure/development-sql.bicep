@description('Globally unique Azure SQL logical server name.')
param sqlServerName string

@description('Development database name.')
param databaseName string

@description('Microsoft Entra administrator display name.')
param administratorLogin string

@description('Microsoft Entra administrator user or group object ID.')
param administratorObjectId string

@description('Microsoft Entra tenant ID.')
param tenantId string = subscription().tenantId

@description('Azure region for the SQL server.')
param location string = resourceGroup().location

@description('Explicit firewall rules, each with name, startIpAddress, and endIpAddress. Do not use 0.0.0.0.')
param firewallRules array = []

resource sqlServer 'Microsoft.Sql/servers@2023-08-01-preview' = {
  name: sqlServerName
  location: location
  properties: {
    publicNetworkAccess: 'Enabled'
    minimalTlsVersion: '1.2'
    administrators: {
      administratorType: 'ActiveDirectory'
      login: administratorLogin
      sid: administratorObjectId
      tenantId: tenantId
      azureADOnlyAuthentication: true
    }
  }
}

resource database 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: databaseName
  location: location
  sku: {
    name: 'Basic'
    tier: 'Basic'
  }
  properties: {}
}

resource firewall 'Microsoft.Sql/servers/firewallRules@2023-08-01-preview' = [for rule in firewallRules: {
  parent: sqlServer
  name: rule.name
  properties: {
    startIpAddress: rule.startIpAddress
    endIpAddress: rule.endIpAddress
  }
}]

output serverName string = sqlServer.name
output databaseName string = database.name
