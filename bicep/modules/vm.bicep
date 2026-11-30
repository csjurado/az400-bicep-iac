// Módulo de cómputo: NIC y máquina virtual Windows con boot diagnostics.

@description('Ubicación de la VM.')
param location string

@description('Prefijo de nombres, p. ej. az400-dev.')
param namePrefix string

@description('Nombre de la VM (máx. 15 caracteres por ser Windows).')
@maxLength(15)
param vmName string

@description('Tamaño de la VM.')
param vmSize string

@description('Usuario administrador.')
param adminUsername string

@description('Contraseña del administrador.')
@secure()
param adminPassword string

@description('SKU de la imagen de Windows Server.')
param OSVersion string

@description('Id de la subred donde se conecta la NIC.')
param subnetId string

@description('Id de la IP pública asociada a la NIC.')
param publicIpId string

@description('Endpoint blob para boot diagnostics.')
param bootDiagnosticsStorageUri string

@description('Etiquetas aplicadas a los recursos.')
param tags object = {}

resource nic 'Microsoft.Network/networkInterfaces@2023-11-01' = {
  name: 'nic-${namePrefix}'
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: publicIpId
          }
          subnet: {
            id: subnetId
          }
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2024-03-01' = {
  name: vmName
  location: location
  tags: tags
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: OSVersion
        version: 'latest'
      }
      osDisk: {
        name: 'osdisk-${namePrefix}'
        createOption: 'FromImage'
        deleteOption: 'Delete'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
          properties: {
            deleteOption: 'Delete'
          }
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
        storageUri: bootDiagnosticsStorageUri
      }
    }
  }
}

output vmName string = vm.name
output vmId string = vm.id
