// Parámetros del entorno DEV.
// Los valores sensibles se leen de variables de entorno en tiempo de despliegue:
//   VM_ADMIN_PASSWORD  (obligatoria)
//   RDP_SOURCE_IP      (opcional, por defecto *)
using '../bicep/main.bicep'

param environment = 'dev'
param workload = 'az400'

param storageSku = 'Standard_LRS'

param deployVm = true
param vmSize = 'Standard_B2als_v2'
param OSVersion = '2022-datacenter-azure-edition'
param adminUsername = 'azureadmin'
param adminPassword = readEnvironmentVariable('VM_ADMIN_PASSWORD')

param vnetAddressPrefix = '10.10.0.0/16'
param subnetAddressPrefix = '10.10.1.0/24'
param rdpSourceAddressPrefix = readEnvironmentVariable('RDP_SOURCE_IP', '*')

param tags = {
  owner: 'Carlos Jurado'
  course: 'AZ-400'
  task: 'Tarea1'
  costCenter: 'DIPLOMADO'
}
