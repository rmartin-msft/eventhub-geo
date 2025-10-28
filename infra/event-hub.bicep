@description('Primary region for the Event Hub namespace')
param primaryRegion string = 'East US'

@description('Secondary region for the Event Hub namespace')
param secondaryRegion string = 'West US 2'

@description('Name prefix for the Event Hub namespaces')
param namespacePrefix string = 'eventhub'

@description('Event Hub namespace SKU')
@allowed([
    'Standard'
    'Premium'
])
param sku string = 'Premium'

@description('Name of the existing virtual network to deploy the VM into')
param primaryVnetName string
@description('Name of the existing subnet network to deploy the VM into')
param primarySubnetName string
@description('Name of the resource group where the virtual network is located')
param primaryVnetResourceGroupName string

@description('Name of the existing virtual network to deploy the VM into')
param secondaryVnetName string
@description('Name of the existing subnet network to deploy the VM into')
param secondarySubnetName string
@description('Name of the resource group where the virtual network is located')
param secondaryVnetResourceGroupName string

@description('Tags to apply to resources')
param tags object = {}

@description('Event Hub namespace capacity')
param capacity int = 1

var primaryNamespaceName = '${namespacePrefix}-primary-${uniqueString(resourceGroup().id)}'
var secondaryNamespaceName = '${namespacePrefix}-secondary-${uniqueString(resourceGroup().id)}'

@description('Zone redundancy for the Event Hub namespaces')
param zoneRedundant bool = false

resource primaryVnet 'Microsoft.Network/virtualNetworks@2023-09-01' existing = {
  name: primaryVnetName
  scope: resourceGroup(primaryVnetResourceGroupName)
}

resource primarySubnet 'Microsoft.Network/virtualNetworks/subnets@2023-09-01' existing = {
  parent: primaryVnet
  name: primarySubnetName
}

resource secondaryVnet 'Microsoft.Network/virtualNetworks@2023-09-01' existing = {
  name: secondaryVnetName
  scope: resourceGroup(secondaryVnetResourceGroupName)
}

resource secondarySubnet 'Microsoft.Network/virtualNetworks/subnets@2023-09-01' existing = {
  parent: secondaryVnet
  name: secondarySubnetName
}


// Primary Event Hub Namespace
resource primaryEventHubNamespace 'Microsoft.EventHub/namespaces@2023-01-01-preview' = {
    name: primaryNamespaceName
    location: primaryRegion
    sku: {
        name: sku
        tier: sku
        capacity: capacity
    }
    properties: {
        minimumTlsVersion: '1.2'
        publicNetworkAccess: 'Disabled'
        disableLocalAuth: false
        zoneRedundant: zoneRedundant
    }
}

// Secondary Event Hub Namespace
resource secondaryEventHubNamespace 'Microsoft.EventHub/namespaces@2023-01-01-preview' = {
    name: secondaryNamespaceName
    location: secondaryRegion
    sku: {
        name: sku
        tier: sku
        capacity: capacity
    }
    properties: {
        minimumTlsVersion: '1.2'
        publicNetworkAccess: 'Disabled'
        disableLocalAuth: false
        zoneRedundant: zoneRedundant
    }
}

// Geo-Disaster Recovery configuration
resource geoRecovery 'Microsoft.EventHub/namespaces/disasterRecoveryConfigs@2023-01-01-preview' = {
    parent: primaryEventHubNamespace
    name: 'geo-recovery'
    properties: {
        partnerNamespace: secondaryEventHubNamespace.id
    }
}

// Sample Event Hub in primary namespace
resource sampleEventHub 'Microsoft.EventHub/namespaces/eventhubs@2023-01-01-preview' = {
    parent: primaryEventHubNamespace
    name: 'sample-hub'
    properties: {
        messageRetentionInDays: 7
        partitionCount: 4
    }
}

// Authorization rule for the sample event hub
resource eventHubAuthRule 'Microsoft.EventHub/namespaces/eventhubs/authorizationRules@2023-01-01-preview' = {
    parent: sampleEventHub
    name: 'RootManageSharedAccessKey'
    properties: {
        rights: [
            'Listen'
            'Manage'
            'Send'
        ]
    }
}

// Outputs
output hub1VNetId string = primaryVnet.id
output hub2VNetId string = secondaryVnet.id
output primaryNamespaceName string = primaryEventHubNamespace.name
output secondaryNamespaceName string = secondaryEventHubNamespace.name
output primaryConnectionString string = listKeys(eventHubAuthRule.id, eventHubAuthRule.apiVersion).primaryConnectionString
output geoRecoveryAlias string = geoRecovery.name
