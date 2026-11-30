// Módulo de red: NSG, VNet con subred e IP pública para la VM.

@description('Ubicación de los recursos de red.')
param location string

@description('Prefijo de nombres, p. ej. az400-dev.')
param namePrefix string

@description('Espacio de direcciones de la VNet.')
param addressPrefix string = '10.0.0.0/16'

@description('Rango de la subred por defecto.')
param subnetPrefix string = '10.0.0.0/24'

@description('Origen permitido para RDP (IP/CIDR, o * en laboratorio).')
param rdpSourceAddressPrefix string

@description('Etiqueta DNS única para la IP pública.')
param dnsLabelPrefix string

@description('Etiquetas aplicadas a los recursos.')
param tags object = {}

var subnetName = 'snet-default'

resource nsg 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: 'nsg-${namePrefix}'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'Allow-RDP-Inbound'
        properties: {
          priority: 1000
          access: 'Allow'
          direction: 'Inbound'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '3389'
          sourceAddressPrefix: rdpSourceAddressPrefix
          destinationAddressPrefix: '*'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: 'vnet-${namePrefix}'
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: subnetPrefix
          networkSecurityGroup: {
            id: nsg.id
          }
        }
      }
    ]
  }
}

resource pip 'Microsoft.Network/publicIPAddresses@2023-11-01' = {
  name: 'pip-${namePrefix}'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    dnsSettings: {
      domainNameLabel: dnsLabelPrefix
    }
  }
}

output subnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, subnetName)
output publicIpId string = pip.id
output fqdn string = pip.properties.dnsSettings.fqdn
