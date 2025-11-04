dotnet build src/RecvFromHub/RecvFromHub.csproj -c Release
Compress-Archive src/RecvFromHub/bin/Release/net9.0 -DestinationPath .\RecvFromHub.zip -Force
Write-Host "Uploading RecvFromHub.zip to $($env:SHARED_STORAGE_PRIMARY_BLOB_ENDPOINT)data/RecvFromHub.zip"
azcopy.exe copy .\RecvFromHub.zip "$($Env:SHARED_STORAGE_PRIMARY_BLOB_ENDPOINT)data/RecvFromHub.zip" --overwrite=true