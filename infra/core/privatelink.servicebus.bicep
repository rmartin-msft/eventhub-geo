
param vnetName string 
param vnetResourceGroup string

param tags object = {}

resource VNet 'Microsoft.Network/virtualNetworks@2023-05-01' existing = {
  scope: resourceGroup(vnetResourceGroup)
  name: vnetName  
}

// Private DNS Zone for hub1
resource privateLinkPrivateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.servicebus.windows.net'
  location: 'global'
  tags: union(tags, { 'component-type': 'network' })
}

// Link hub1PrivateDnsZone to hub1 VNet
resource hub1PrivateLinkDnsZoneLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  name: '{vnetName}-vnet-privatelink'
  parent: privateLinkPrivateDnsZone
  location: 'global'
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: VNet.id
    }
  }
}