@description('The name of the existing private DNS zone')
param privateDnsZoneName string

@description('The name for the A record')
param recordName string

@description('The FQDN for the A record')
param fqdn string

@description('The IP address for the A record')
param ipAddress string

// Reference the existing private DNS zone
resource privateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' existing = {
  name: privateDnsZoneName  
}

// Create the A record
resource aRecord 'Microsoft.Network/privateDnsZones/A@2020-06-01' = {
  name: '${privateDnsZoneName}/${recordName}'  
  properties: {
    ttl: 3600
    aRecords: [
      {
        ipv4Address: ipAddress
      }
    ]
  }
}

output recordFqdn string = '${recordName}.${privateDnsZoneName}'
output recordId string = aRecord.id
