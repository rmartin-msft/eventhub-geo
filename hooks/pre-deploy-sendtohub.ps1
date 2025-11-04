dotnet build src/SendToHub/SendToHub.csproj -c Release
Compress-Archive src/SendToHub/bin/Release/net9.0 -DestinationPath .\SendToHub.zip -Force
Write-Host "Uploading SendToHub.zip to $($env:SHARED_STORAGE_PRIMARY_BLOB_ENDPOINT)data/SendToHub.zip"
azcopy.exe copy .\SendToHub.zip "$($Env:SHARED_STORAGE_PRIMARY_BLOB_ENDPOINT)data/SendToHub.zip" --overwrite=true