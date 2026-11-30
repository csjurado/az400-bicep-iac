// Módulo reutilizable: cuenta de almacenamiento (usada para boot diagnostics).

@description('Ubicación de la cuenta de almacenamiento.')
param location string

@description('Nombre global único de la cuenta (3-24 caracteres, minúsculas y números).')
@minLength(3)
@maxLength(24)
param storageAccountName string

@description('SKU de replicación.')
@allowed([
  'Standard_LRS'
  'Standard_ZRS'
  'Standard_GRS'
])
param skuName string = 'Standard_LRS'

@description('Etiquetas aplicadas al recurso.')
param tags object = {}

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageAccountName
  location: location
  tags: tags
  sku: {
    name: skuName
  }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowBlobPublicAccess: false
  }
}

@description('Endpoint blob, usado como storageUri de boot diagnostics.')
output storageURI string = storageAccount.properties.primaryEndpoints.blob

@description('Nombre final de la cuenta.')
output storageAccountName string = storageAccount.name
