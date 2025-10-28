@description('The name of the Event Hub namespace')
param eventHubNamespaceName string = 'eh-${uniqueString(resourceGroup().id)}'

@description('The location for the Event Hub namespace')
param location string = resourceGroup().location

@description('The location for the Geo Replica Event Hub namespace')
param secondaryRegion string = 'ukwest'

@description('The SKU tier for the Event Hub namespace')
@allowed([
    'Premium'
])
param skuTier string = 'Premium'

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

output eventHubNamespaceName string = eventHubNamespace.name
output eventHubNamespaceId string = eventHubNamespace.id
output eventHubNamespaceEndpoint string = eventHubNamespace.properties.serviceBusEndpoint
