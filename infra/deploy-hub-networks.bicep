@description('Location for hub1 resources')
@allowed([
  'uksouth'
  'ukwest'
])
param hub1Location string

@description('Location for hub2 resources')
@allowed([
  'uksouth'
  'ukwest'
])
param hub2Location string

@description('Address space for hub1 VNet')
param hub1AddressSpace string = '10.1.0.0/16'

@description('Address space for hub2 VNet')
param hub2AddressSpace string = '10.2.0.0/16'

@description('Name for hub1 VNet')
param hub1VNetName string = 'hub1-vnet'

@description('Name for hub2 VNet')
param hub2VNetName string = 'hub2-vnet'

param tags object = {}

// Hub1 VNet
resource hub1VNet 'Microsoft.Network/virtualNetworks@2023-05-01' = {
  name: hub1VNetName
  location: hub1Location  
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    addressSpace: {
      addressPrefixes: [
        hub1AddressSpace
      ]
    }
    subnets: [
      {
        name: 'GatewaySubnet'
        properties: {
          addressPrefix: '10.1.0.0/24'
        }
      }
      {
        name: 'AzureFirewallSubnet'
        properties: {
          addressPrefix: '10.1.1.0/24'
        }
      }
      {
        name: 'default'
        properties: {
          addressPrefix: '10.1.2.0/24'
          delegations: [
            {
              name: 'delegation'
              properties: {
                serviceName: 'Microsoft.Network/dnsResolvers'
              }
            }
          ]
        }
      }
      {
        name: 'private-endpoints'
        properties: {
          addressPrefix: '10.1.3.0/24'
        }
      }
      {
        name: 'vmsubnet'
        properties: {
          addressPrefix: '10.1.4.0/24'
          serviceEndpoints: [
            {
              service: 'Microsoft.Storage'
            }
          ]
        }
      }      
    ]
  }
}

// Hub2 VNet
resource hub2VNet 'Microsoft.Network/virtualNetworks@2023-05-01' = {
  name: hub2VNetName
  location: hub2Location
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    addressSpace: {
      addressPrefixes: [
        hub2AddressSpace
      ]
    }
    subnets: [
      {
        name: 'GatewaySubnet'
        properties: {
          addressPrefix: '10.2.0.0/24'
        }
      }
      {
        name: 'AzureFirewallSubnet'
        properties: {
          addressPrefix: '10.2.1.0/24'
        }
      }
      {
        name: 'default'
        properties: {
          addressPrefix: '10.2.2.0/24'
          delegations: [
            {
              name: 'delegation'
              properties: {
                serviceName: 'Microsoft.Network/dnsResolvers'
              }
            }
          ]
        }
      }
      {
        name: 'private-endpoints'
        properties: {
          addressPrefix: '10.2.3.0/24'
        }
      }
      {
        name: 'vmsubnet'
        properties: {
          addressPrefix: '10.2.4.0/24'
          serviceEndpoints: [
            {
              service: 'Microsoft.Storage'
            }
          ]
        }
      }      
    ]
  }
}

// VNet Peering from hub1 to hub2
resource hub1ToHub2Peering 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2023-05-01' = {
  name: 'hub1-to-hub2-peering'
  parent: hub1VNet
  properties: {
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    allowGatewayTransit: false
    useRemoteGateways: false
    remoteVirtualNetwork: {
      id: hub2VNet.id
    }
  }
}

// VNet Peering from hub2 to hub1
resource hub2ToHub1Peering 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2023-05-01' = {
  name: 'hub2-to-hub1-peering'
  parent: hub2VNet
  properties: {
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    allowGatewayTransit: false
    useRemoteGateways: false
    remoteVirtualNetwork: {
      id: hub1VNet.id
    }
  }
}

// Private DNS Zone for hub1
resource hub1PrivateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'internal.contoso.com'
  location: 'global'
  tags: union(tags, { 'component-type': 'network' })
}


// Private DNS Zone for hub1
resource privateLinkPrivateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.servicebus.windows.net'
  location: 'global'
  tags: union(tags, { 'component-type': 'network' })
}

// Link hub1PrivateDnsZone to hub1 VNet
resource hub1PrivateLinkDnsZoneLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  name: 'hub1-vnet-privatelink'
  parent: privateLinkPrivateDnsZone
  location: 'global'
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: hub1VNet.id
    }
  }
}

// Link hub1PrivateDnsZone to hub1 VNet
resource hub2PrivateLinkDnsZoneLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  name: 'hub2-vnet-privatelink'
  parent: privateLinkPrivateDnsZone
  location: 'global'
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: hub2VNet.id
    }
  }
}



// Link hub1PrivateDnsZone to hub1 VNet
resource hub1PrivateDnsZoneLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  name: 'hub1-vnet-link'
  parent: hub1PrivateDnsZone
  location: 'global'
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    registrationEnabled: true
    virtualNetwork: {
      id: hub1VNet.id
    }
  }
}

// Link hub1PrivateDnsZone to hub2 VNet
resource hub2PrivateDnsZoneLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  name: 'hub2-vnet-link'
  parent: hub1PrivateDnsZone
  location: 'global'
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    registrationEnabled: true
    virtualNetwork: {
      id: hub2VNet.id
    }
  }
}
// Private DNS Resolver for hub1
resource hub1PrivateDnsResolver 'Microsoft.Network/dnsResolvers@2022-07-01' = {
  name: '${hub1VNetName}-dns-resolver'
  location: hub1Location
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    virtualNetwork: {
      id: hub1VNet.id
    }
  }
}

// Inbound endpoint for hub1 DNS resolver
resource hub1InboundEndpoint 'Microsoft.Network/dnsResolvers/inboundEndpoints@2022-07-01' = {
  name: 'inbound-endpoint'
  parent: hub1PrivateDnsResolver
  location: hub1Location
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    ipConfigurations: [
      {
        privateIpAllocationMethod: 'Dynamic'
        subnet: {
          id: '${hub1VNet.id}/subnets/default'
        }
      }
    ]
  }
}

// Private DNS Resolver for hub2
resource hub2PrivateDnsResolver 'Microsoft.Network/dnsResolvers@2022-07-01' = {
  name: '${hub2VNetName}-dns-resolver'
  location: hub2Location
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    virtualNetwork: {
      id: hub2VNet.id
    }
  }
}

// Inbound endpoint for hub2 DNS resolver
resource hub2InboundEndpoint 'Microsoft.Network/dnsResolvers/inboundEndpoints@2022-07-01' = {
  name: 'inbound-endpoint'
  parent: hub2PrivateDnsResolver
  location: hub2Location
  tags: union(tags, { 'component-type': 'network' })
  properties: {
    ipConfigurations: [
      {
        privateIpAllocationMethod: 'Dynamic'
        subnet: {
          id: '${hub2VNet.id}/subnets/default'
        }
      }
    ]
  }
}

// Outputs
output hub1VNetId string = hub1VNet.id
output hub2VNetId string = hub2VNet.id
output hub1VNetName string = hub1VNet.name
output hub2VNetName string = hub2VNet.name
output hub1DefaultSubnetName string = hub1VNet.properties.subnets[2].name
output hub2DefaultSubnetName string = hub2VNet.properties.subnets[2].name

output hub1PrivateSubnetName string = hub1VNet.properties.subnets[3].name
output hub2PrivateSubnetName string = hub2VNet.properties.subnets[3].name

output hub1VMSubnetName string = hub1VNet.properties.subnets[4].name
output hub2VMSubnetName string = hub2VNet.properties.subnets[4].name
