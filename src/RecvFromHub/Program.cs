namespace RecvFromHub;

using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Configuration.Json;
using Azure.Messaging.EventHubs;
using Azure.Messaging.EventHubs.Consumer;
class Program
{
    static async Task Main(string[] args)
    {
        IConfiguration configuration = new ConfigurationBuilder()
        .AddJsonFile("appsettings.json", optional: false, reloadOnChange: true)
        .AddUserSecrets<Program>()
        .AddEnvironmentVariables()
        .Build();

        var eventHubNamespace = configuration["EventHub:Namespace"] ?? "DefaultValue"; // Example of accessing a configuration value
        var eventHubName = configuration["EventHub:HubName"] ?? "DefaultValue"; // Example of accessing a configuration value
        var tenantId = configuration["EventHub:TenantId"] ?? "DefaultValue"; // Example of accessing a configuration value

        Console.WriteLine($"{eventHubNamespace} {eventHubName} {tenantId}");

        var eventHubConnection = new EventHubConnection(
            $"{eventHubNamespace}.servicebus.windows.net",
            eventHubName,

            new Azure.Identity.DefaultAzureCredential
            (
                new Azure.Identity.DefaultAzureCredentialOptions
                {
                    TenantId = tenantId
                }
            )

        );

        var consumer = new EventHubConsumerClient(
            EventHubConsumerClient.DefaultConsumerGroupName,
            eventHubConnection,
            new EventHubConsumerClientOptions()
            {
                RetryOptions = new EventHubsRetryOptions()
                {
                    MaximumRetries = 4,
                    TryTimeout = TimeSpan.FromSeconds(60)
                }
            }
        );

        try
        {
            Console.Write("[    ] - Connecting to EventHub...");
            var properties = await consumer.GetEventHubPropertiesAsync();
            Console.Write($"\e[3GOK\e[1E");
            Console.WriteLine();
        }
        catch (Exception ex)
        {
            Console.Write($"\e[2GFAIL");
            Console.WriteLine();
            Console.WriteLine($"Error connecting to EventHub: {ex.Message}");
            return;
        }

        CancellationTokenSource cancellationSource = new CancellationTokenSource();

        Task receiveTask = Task.Run(async () =>
        {            
            await foreach (PartitionEvent partitionEvent in consumer.ReadEventsAsync(cancellationSource.Token))
            {
                string data = System.Text.Encoding.UTF8.GetString(partitionEvent.Data.Body.ToArray());
                Console.WriteLine($"[{partitionEvent.Partition.PartitionId}] Received event: {data}");
            }
        });

        while (true)
        {
            while (Console.KeyAvailable == false)
            {
                Console.Write("* \e[KListening for messages...(PRESS \e[7mESC\e[0m TO EXIT)\r");

                await Task.Delay(250);

                Console.Write("* \e[KListening for messages...(PRESS ESC TO EXIT)\r");

                await Task.Delay(250);

            }

            var key = Console.ReadKey(true);

            if (key.Key == ConsoleKey.Escape)
            {
                Console.WriteLine("ESCAPING...");
                cancellationSource.Cancel();
                break;
            }
        }

        Console.WriteLine("Stopped");
        
        consumer.DisposeAsync().AsTask().Wait();
    }
    
    
}


/*

namespace EventHubRecv;

using System.Threading.Tasks;
using Azure.Identity;
using Azure.Messaging.EventHubs;
using Azure.Messaging.EventHubs.Consumer;
using Azure.Messaging.EventHubs.Processor;
using Azure.Storage.Blobs;
using System.Text;

class Program
{
    static async Task Main(string[] args)
    {
        string? eventHubNamespace = Environment.GetEnvironmentVariable("EVENTHUB_NAMESPACE");
        string? eventHubName = Environment.GetEnvironmentVariable("EVENTHUB_NAME");
        string? tenantId = Environment.GetEnvironmentVariable("AZURE_TENANT_ID");
        string? storageAccountName = Environment.GetEnvironmentVariable("STORAGE_ACCOUNT_NAME");

        BlobContainerClient storageClient = new BlobContainerClient(
            new Uri($"https://{storageAccountName}.blob.core.windows.net/default"),
            new DefaultAzureCredential
            (
                new DefaultAzureCredentialOptions { TenantId = tenantId }
            )
        );

        var processor = new EventProcessorClient(
            storageClient,
            EventHubConsumerClient.DefaultConsumerGroupName,
            $"{eventHubNamespace}.servicebus.windows.net",
            eventHubName,
            new DefaultAzureCredential
            (
                new DefaultAzureCredentialOptions { TenantId = tenantId }
            )
        );
        

        processor.ProcessEventAsync += ProcessEventHandler;
        processor.ProcessErrorAsync += ProcessErrorHandler;

        Console.WriteLine("Event Processor Started...");
        Console.WriteLine("Press any key to stop processing. Press Escape to exit.");

        await processor.StartProcessingAsync();
        

        while (Console.ReadKey().Key != ConsoleKey.Escape) { }        

        await processor.StopProcessingAsync();

        Console.WriteLine("Stopped");        
    }

    public static Task ProcessEventHandler(ProcessEventArgs eventArgs)
    {
        string data = Encoding.UTF8.GetString(eventArgs.Data.Body.ToArray());
        Console.WriteLine($"[{eventArgs.Partition.PartitionId}] Received event: {data}");        
        return Task.CompletedTask;
    }

    public static Task ProcessErrorHandler(ProcessErrorEventArgs eventArgs)
    {
        Console.WriteLine($"Error processing event: {eventArgs.Exception.Message}");
        return Task.CompletedTask;
    }
}


*/