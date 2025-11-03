# Setting up the infrastructure and building the code.

The project is configured to use `azd` to create the infrastructure. Typically AZD deployed cloud native applications and isn't intended for deploying to VMs. To get around this, the build is configured as a scripts in the hooks folders. 

The code is built and as part of the script a ZIP is created and uploaded to the storage account provisioned as part of the infra section.

```pwsh
azd up
```

# Setting up the Dev VMs

The VMs will need to install AZCOPY and Dotnet. This is easiest done with `winget` 


```
winget install azcopy
winget install Microsoft.Dotnet.SDK.9
```

To download the code will use AZCOPY 

```
azcopy copy https://{STORAGEACCOUNTNAME}.blob.core.windows.net/data/SendToHub.zip SendToHub.zip

azcopy copy https://{STORAGEACCOUNTNAME}.blob.core.windows.net/data/SendToHub.zip SendToHub.zip
```

## Failover process


