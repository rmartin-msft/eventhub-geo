@description('The name of the storage account')
param storageAccountName string

@description('The location for the storage account')
param location string = resourceGroup().location

@description('The SKU for the storage account')
@allowed([
  'Standard_LRS'
  'Standard_GRS'
  'Standard_RAGRS'
  'Standard_ZRS'
  'Premium_LRS'
  'Premium_ZRS'
])
param storageAccountSku string = 'Standard_LRS'

type NetworkAccessRules = {
  vnetName: string
  subnetName: string
  networkResourceGroupName: string
}

param storageAllowAccess NetworkAccessRules[] = []
param clientIPAllowList string[] = []

@description('The access tier for the storage account')
@allowed([
  'Hot'
  'Cool'
])
param accessTier string = 'Hot'

@description('Tags to apply to the storage account')
param tags object = {}

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: storageAccountName
  location: location
  tags: tags
  sku: {
    name: storageAccountSku
  }
  kind: 'StorageV2'
  properties: {
    accessTier: accessTier
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    publicNetworkAccess: 'Enabled'
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices,Logging,Metrics'
      ipRules: [for allowIPAccess in clientIPAllowList: {        
          value: allowIPAccess
          action: 'Allow'          
        }
      ]
      virtualNetworkRules: [for rule in storageAllowAccess: {
          id: resourceId(rule.networkResourceGroupName, 'Microsoft.Network/virtualNetworks/subnets', rule.vnetName, rule.subnetName)
          action: 'Allow'
        }
      ]
    }
  }
}

resource storageContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-01-01' = {
  name: '${storageAccount.name}/default/data'  
  properties: {
    publicAccess: 'None'
  }  
}



@description('The storage account resource')
output storageAccount object = storageAccount

@description('The storage account name')
output storageAccountName string = storageAccount.name

@description('The primary endpoints')
output primaryEndpoints object = storageAccount.properties.primaryEndpoints
