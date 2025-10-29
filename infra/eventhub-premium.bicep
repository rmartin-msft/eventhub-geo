@description('The name of the Event Hub namespace')
param eventHubNamespaceName string = 'eh-${uniqueString(resourceGroup().id)}'

@description('The location for the Event Hub namespace')
param location string = resourceGroup().location

@description('The location for the Geo Replica Event Hub namespace')
param secondaryRegion string = 'ukwest'

@description('The resource ID of the primary VNet')
param primaryVNetId string

@description('The resource ID of the secondary VNet')
param secondaryVNetId string

@description('The subnet name for private endpoints in primary VNet')
param primarySubnetName string = 'private-endpoints'

@description('The subnet name for private endpoints in secondary VNet')
param secondarySubnetName string = 'private-endpoints'

@description('The SKU tier for the Event Hub namespace')
@allowed([
    'Premium'
])
param skuTier string = 'Premium'

@description('The name of the default Event Hub (topic) to create')
param defaultTopicName string = 'default'

@description('The capacity (throughput units) for the Premium namespace')
@minValue(1)
@maxValue(100)
param capacity int = 1

@description('Tags to apply to the Event Hub namespace')
param tags object = {}

resource eventHubNamespace 'Microsoft.EventHub/namespaces@2025-05-01-preview' = {
    name: eventHubNamespaceName
    location: location
    tags: tags
    sku: {
        name: skuTier
        tier: skuTier
        capacity: capacity
    }
    properties: {
        minimumTlsVersion: '1.2'
        publicNetworkAccess: 'Enabled'
        disableLocalAuth: false
        zoneRedundant: true
        isAutoInflateEnabled: false
        kafkaEnabled: true        
        geoDataReplication: {
          locations: [
            {

                locationName: secondaryRegion
                roleType: 'Secondary'
            }            
            {

                locationName: location
                roleType: 'Primary'
            }
          ]
          maxReplicationLagDurationInSeconds: 300
      }
    }
}

resource eventHub 'Microsoft.EventHub/namespaces/eventhubs@2022-10-01-preview' = {
  parent: eventHubNamespace
  name: defaultTopicName
  properties: {
    messageRetentionInDays: 1
    partitionCount: 1
  }
}

resource primaryPrivateEndpoint 'Microsoft.Network/privateEndpoints@2023-09-01' = {
  name: '${eventHubNamespaceName}-pe-primary'
  location: location
  tags: tags
  properties: {
    subnet: {
      id: '${primaryVNetId}/subnets/${primarySubnetName}'
    }
    privateLinkServiceConnections: [
      {
        name: '${eventHubNamespaceName}-pe-primary-connection'
        properties: {
          privateLinkServiceId: eventHubNamespace.id
          groupIds: [
            'namespace'
          ]
        }
      }
    ]
  }
}

resource secondaryPrivateEndpoint 'Microsoft.Network/privateEndpoints@2023-09-01' = {
  name: '${eventHubNamespaceName}-pe-secondary'
  location: secondaryRegion
  tags: tags
  properties: {
    subnet: {
      id: '${secondaryVNetId}/subnets/${secondarySubnetName}'
    }
    privateLinkServiceConnections: [
      {
        name: '${eventHubNamespaceName}-pe-secondary-connection'
        properties: {
          privateLinkServiceId: eventHubNamespace.id
          groupIds: [
            'namespace'
          ]
        }
      }
    ]
  }
}

output eventHubNamespaceName string = eventHubNamespace.name
output eventHubNamespaceId string = eventHubNamespace.id
output eventHubNamespaceEndpoint string = eventHubNamespace.properties.serviceBusEndpoint

output primaryPrivateEndpointIP string = primaryPrivateEndpoint.properties.customDnsConfigs[0].ipAddresses[0]
output secondaryPrivateEndpointIP string = secondaryPrivateEndpoint.properties.customDnsConfigs[0].ipAddresses[0]
