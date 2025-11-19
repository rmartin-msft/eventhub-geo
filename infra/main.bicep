targetScope = 'subscription'

// The main bicep module to provision Azure resources.
// For a more complete walkthrough to understand how this file works with azd,
// see https://learn.microsoft.com/en-us/azure/developer/azure-developer-cli/make-azd-compatible?pivots=azd-create

@minLength(1)
@maxLength(64)
@description('Name of the the environment which is used to generate a short unique hash used in all resources.')
param environmentName string

@minLength(1)
@description('Primary location for all resources')
param location string

@minLength(1)
@description('Location for hub1 resources')
param hub1Location string

@secure()
@description('Admin password for the virtual machine')
param adminPassword string

@minLength(1)
@description('Location for hub2 resources')
param hub2Location string

@description('SKU tier for the Event Hub namespaces')
@allowed([
    'Standard'
    'Premium'
])
param skuTier string = 'Premium'

@description('Admin username for the VMs')
param adminUsername string 

param clientIPAllowList string[] 

// Optional parameters to override the default azd resource naming conventions.
// Add the following to main.parameters.json to provide values:
// "resourceGroupName": {
//      "value": "myGroupName"
// }
param resourceGroupName string = ''

var abbrs = loadJsonContent('./abbreviations.json')

// tags that should be applied to all resources.
var tags = {
  // Tag all resources with the environment name.
  'azd-env-name': environmentName
}

// Generate a unique token to be used in naming resources.
// Remove linter suppression after using.
#disable-next-line no-unused-vars
var resourceToken = toLower(uniqueString(subscription().id, environmentName, location))

// Name of the service defined in azure.yaml
// A tag named azd-service-name with this value should be applied to the service host resource, such as:
//   Microsoft.Web/sites for appservice, function
// Example usage:
//   tags: union(tags, { 'azd-service-name': apiServiceName })
#disable-next-line no-unused-vars
var apiServiceName = 'python-api'

// Organize resources in a resource group (network hub components)
resource rg 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourcesResourceGroups}network-${environmentName}'
  location: location
  tags: tags
}

// Organize resources in a resource group (VM components)
resource rgVM1 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourcesResourceGroups}vm1-${environmentName}'
  location: location
  tags: tags
}

// Organize resources in a resource group (VM components)
resource rgVM2 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourcesResourceGroups}vm2-${environmentName}'
  location: location
  tags: tags
}

resource rgEventHub 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourcesResourceGroups}eventhub-${environmentName}'
  location: location
  tags: tags
}

resource rgSharedStorage 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourcesResourceGroups}deployment-storage-${environmentName}'
  location: location
  tags: tags
}

resource rgVnet1 'Microsoft.resources/resourceGroups@2021-04-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourcesResourceGroups}vnet1-${environmentName}'
  location: 'uksouth'
}

resource rgVnet2 'Microsoft.resources/resourceGroups@2021-04-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourcesResourceGroups}vnet1-${environmentName}'
  location: 'ukwest'
}

module hubNetworks 'deploy-hub-networks.bicep' = {
  name: 'deployHubNetworks'
  scope: resourceGroup(rg.name)
  params: {
    tags: tags
    hub1Location: hub1Location
    hub2Location: hub2Location
  }
}

module deployVm 'deploy-vm.bicep' = {
  name: 'deployVm'
  scope: resourceGroup(rgVM1.name)
  params: {
    vmName: '${abbrs.computeVirtualMachines}${environmentName}'
    vnetName: hubNetworks.outputs.hub1VNetName
    subnetName: hubNetworks.outputs.hub1VMSubnetName
    vnetResourceGroupName: rg.name
    adminUsername: adminUsername
    adminPassword: adminPassword // In production, use a secure method to provide passwords.
    location: hub1Location    
    tags: tags
  }
}

module sharedStorage 'shared-storage.bicep' = {
  name: 'sharedStorage'
  scope: resourceGroup(rgSharedStorage.name)
  params: {
    storageAccountName: toLower('stg${resourceToken}')
    location: location
    storageAccountSku: 'Standard_LRS'
    accessTier: 'Hot'
    clientIPAllowList: clientIPAllowList
    storageAllowAccess: [
      {networkResourceGroupName: rg.name, subnetName: hubNetworks.outputs.hub1VMSubnetName, vnetName: hubNetworks.outputs.hub1VNetName}
      {networkResourceGroupName: rg.name, subnetName: hubNetworks.outputs.hub2VMSubnetName, vnetName: hubNetworks.outputs.hub2VNetName}
    ]
    tags: tags
  }
}

module deployVm2 'deploy-vm.bicep' = {
  name: 'deployVm2'
  scope: resourceGroup(rgVM2.name)
  params: {
    vmName: '${abbrs.computeVirtualMachines}${environmentName}2'
    vnetName: hubNetworks.outputs.hub2VNetName
    subnetName: hubNetworks.outputs.hub2VMSubnetName
    vnetResourceGroupName: rg.name
    adminUsername: adminUsername
    adminPassword: adminPassword // In production, use a secure method to provide passwords.
    location: hub2Location    
    tags: tags
  }
}

module deployEventHubPremium 'eventhub-premium.bicep' = if (skuTier == 'Premium') {
  name: 'deployEventHubPremium'
  scope: resourceGroup(rgEventHub.name)
  params: {
    location: hub1Location
    secondaryRegion: hub2Location
    primaryVNetId: hubNetworks.outputs.hub1VNetId
    secondaryVNetId: hubNetworks.outputs.hub2VNetId
    primarySubnetName: hubNetworks.outputs.hub1PrivateSubnetName
    secondarySubnetName: hubNetworks.outputs.hub2PrivateSubnetName
    tags: tags
    capacity: 2
  }
}

module region1PrivateLinkZone 'core/privatelink.servicebus.bicep' = {
  name: 'createPrivateLinkZone-R1'
  scope: resourceGroup(rgVnet1.name)
  params: {
    vnetName: hubNetworks.outputs.hub1VNetName
    vnetResourceGroup: rg.name
  }
}

module region2PrivateLinkZone 'core/privatelink.servicebus.bicep' = {
  name: 'createPrivateLinkZone-R2'
  scope: resourceGroup(rgVnet2.name)
  params: {
    vnetName: hubNetworks.outputs.hub2VNetName
    vnetResourceGroup: rg.name
  }
}



module updateHub1Dns 'update-privateendpoints.bicep' = {
  name: 'updateHub1Dns'
  scope: resourceGroup(rgVnet1.name)
  params: {
    privateDnsZoneName: 'privatelink.servicebus.windows.net'
    recordName: deployEventHubPremium.outputs.eventHubNamespaceName
    fqdn: '${deployEventHubPremium.outputs.eventHubNamespaceName}-{hub2Location}.privatelink.servicebus.windows.net'
    ipAddress: deployEventHubPremium.outputs.primaryPrivateEndpointIP
  }
}


module updateHub2Dns 'update-privateendpoints.bicep' = {
  name: 'updateHub2Dns'
  scope: resourceGroup(rgVnet2.name)
  params: {
    privateDnsZoneName: 'privatelink.servicebus.windows.net'
    recordName: deployEventHubPremium.outputs.eventHubNamespaceName
    fqdn: '${deployEventHubPremium.outputs.eventHubNamespaceName}-{hub2Location}.privatelink.servicebus.windows.net'
    ipAddress: deployEventHubPremium.outputs.primaryPrivateEndpointIP
  }
}




// Outputs are automatically saved in the local azd environment .env file.
// To see these outputs, run `azd env get-values`,  or `azd env get-values --output json` for json output.
output AZURE_LOCATION string = location
output AZURE_TENANT_ID string = tenant().tenantId
output SHARED_STORAGE_ACCOUNT_NAME string = sharedStorage.outputs.storageAccountName
output SHARED_STORAGE_PRIMARY_BLOB_ENDPOINT string = sharedStorage.outputs.primaryEndpoints.blob
output AZURE_RESOURCE_GROUP string = rgSharedStorage.name
