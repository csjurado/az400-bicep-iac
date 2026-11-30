// =============================================================================
// AZ-400 · Infraestructura como Código con Bicep
// Plantilla principal (orquestador). Parte del laboratorio simple-windows-vm y
// lo evoluciona a una solución modular y parametrizada por entorno.
//
//   modules/storage.bicep  -> cuenta de almacenamiento (boot diagnostics)
//   modules/network.bicep  -> NSG + VNet/subred + IP pública
//   modules/vm.bicep       -> NIC + VM Windows Server
//
// Los nombres se derivan de forma determinista (workload + entorno +
// uniqueString del grupo de recursos), por lo que redesplegar la misma
// plantilla con los mismos parámetros es idempotente.
// =============================================================================

targetScope = 'resourceGroup'

// ---------- Parámetros generales ----------
@description('Entorno de despliegue.')
@allowed([
  'dev'
  'test'
  'prod'
])
param environment string

@description('Nombre corto de la carga de trabajo (minúsculas, sin guiones).')
@minLength(3)
@maxLength(8)
param workload string = 'az400'

@description('Región de Azure. Por defecto, la del grupo de recursos.')
param location string = resourceGroup().location

@description('Etiquetas adicionales que se combinan con las etiquetas comunes.')
param tags object = {}

// ---------- Almacenamiento ----------
@description('SKU de la cuenta de almacenamiento.')
@allowed([
  'Standard_LRS'
  'Standard_ZRS'
  'Standard_GRS'
])
param storageSku string = 'Standard_LRS'

// ---------- Cómputo ----------
@description('Desplegar la VM y su red. false = solo almacenamiento (útil si el sandbox restringe VMs).')
param deployVm bool = true

@description('Tamaño de la VM.')
param vmSize string = 'Standard_B2s'

@description('Versión de Windows Server.')
@allowed([
  '2019-datacenter-gensecond'
  '2022-datacenter-azure-edition'
  '2022-datacenter-g2'
])
param OSVersion string = '2022-datacenter-azure-edition'

@description('Usuario administrador de la VM.')
param adminUsername string

@description('Contraseña del administrador. Se inyecta desde variable de entorno, nunca se versiona.')
@minLength(12)
@secure()
param adminPassword string

// ---------- Red ----------
@description('Espacio de direcciones de la VNet.')
param vnetAddressPrefix string = '10.0.0.0/16'

@description('Rango de la subred.')
param subnetAddressPrefix string = '10.0.0.0/24'

@description('Origen permitido para RDP (tu IP pública en /32, o * solo en laboratorio).')
param rdpSourceAddressPrefix string = '*'

// ---------- Variables derivadas ----------
var namePrefix = '${workload}-${environment}'
var suffix = uniqueString(resourceGroup().id)
var storageAccountName = take(toLower('st${workload}${environment}${suffix}'), 24)
var vmName = take(toLower('vm${workload}${environment}'), 15)
var dnsLabelPrefix = toLower('${vmName}-${suffix}')

var commonTags = union(
  {
    environment: environment
    workload: workload
    managedBy: 'bicep'
    source: 'az400-bicep-iac'
  },
  tags
)

// ---------- Módulos ----------
module storage 'modules/storage.bicep' = {
  name: 'storage-${namePrefix}'
  params: {
    location: location
    storageAccountName: storageAccountName
    skuName: storageSku
    tags: commonTags
  }
}

module network 'modules/network.bicep' = if (deployVm) {
  name: 'network-${namePrefix}'
  params: {
    location: location
    namePrefix: namePrefix
    addressPrefix: vnetAddressPrefix
    subnetPrefix: subnetAddressPrefix
    rdpSourceAddressPrefix: rdpSourceAddressPrefix
    dnsLabelPrefix: dnsLabelPrefix
    tags: commonTags
  }
}

module vm 'modules/vm.bicep' = if (deployVm) {
  name: 'vm-${namePrefix}'
  params: {
    location: location
    namePrefix: namePrefix
    vmName: vmName
    vmSize: vmSize
    OSVersion: OSVersion
    adminUsername: adminUsername
    adminPassword: adminPassword
    subnetId: network!.outputs.subnetId
    publicIpId: network!.outputs.publicIpId
    bootDiagnosticsStorageUri: storage.outputs.storageURI
    tags: commonTags
  }
}

// ---------- Salidas ----------
output environment string = environment
output storageAccountName string = storage.outputs.storageAccountName
output storageURI string = storage.outputs.storageURI
output vmName string = deployVm ? vm!.outputs.vmName : 'no-desplegada'
output hostname string = deployVm ? network!.outputs.fqdn : 'no-desplegada'
