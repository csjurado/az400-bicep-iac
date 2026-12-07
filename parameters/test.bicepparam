// Parámetros del entorno TEST.
// Misma plantilla que DEV, cambia solo la configuración: así se demuestra que
// la infraestructura es reproducible en otro grupo de recursos/entorno.
using '../bicep/main.bicep'

param environment = 'test'
param workload = 'az400'

param storageSku = 'Standard_LRS'

param deployVm = true
param vmSize = 'Standard_B2als_v2'
param OSVersion = '2022-datacenter-azure-edition'
param adminUsername = 'azureadmin'
param adminPassword = readEnvironmentVariable('VM_ADMIN_PASSWORD')

param vnetAddressPrefix = '10.20.0.0/16'
param subnetAddressPrefix = '10.20.1.0/24'
param rdpSourceAddressPrefix = readEnvironmentVariable('RDP_SOURCE_IP', '*')

param tags = {
  owner: 'Carlos Jurado'
  course: 'AZ-400'
  task: 'Tarea1'
}
