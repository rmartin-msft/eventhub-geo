namespace SendToHub;

using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Configuration.Json;
using Azure.Identity;
using Azure.Messaging.EventHubs.Producer;
using Azure.Messaging.EventHubs;

class Program
{
    public static int baseCount = 0;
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


        while (true)
        {
            ConsoleColor originalColor = Console.ForegroundColor;
            ConsoleColor originalBgColor = Console.BackgroundColor;

            while (Console.KeyAvailable == false)
            {
                Console.Write("\r>> PRESS ENTER TO SEND MESSAGES (ESC TO EXIT) <<");
                await Task.Delay(500);
                Console.ForegroundColor = originalBgColor;
                Console.BackgroundColor = originalColor;
                ConsoleColor temp = originalBgColor;
                originalBgColor = originalColor;
                originalColor = temp;
            }

            Console.ResetColor();
            Console.WriteLine();

            var key = Console.ReadKey(true);
            if (key.Key == ConsoleKey.Enter)
            {
                Console.WriteLine("Sending messages...");
                await SendMessages(eventHubNamespace, eventHubName, tenantId, 10);
            }
            else if (key.Key == ConsoleKey.Escape)
            {
                Console.WriteLine("ESCAPING...");
                break;
            }
        }
    }
    
    static async Task SendMessages(string eventHubNamespace, string eventHubName, string tenantId, int numEvents)
    {
        EventHubProducerClient producer = new EventHubProducerClient(
            $"{eventHubNamespace}.servicebus.windows.net",
            eventHubName,
            new DefaultAzureCredential(
                new DefaultAzureCredentialOptions()
                {
                    TenantId = tenantId
                }
            ));
            
        try
        {
            Console.Write("[    ] - Connecting to EventHub...");
            var properties = await producer.GetEventHubPropertiesAsync();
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

        using EventDataBatch eventBatch = await producer.CreateBatchAsync();

        for (int i = 0; i < numEvents; i++)
        {
            string message = $"Event {DateTime.UtcNow} {i + baseCount} from EventHubSender";
            if (!eventBatch.TryAdd(new EventData(message)))
            {
                Console.Error.WriteLine($"Event is too large for the batch and will not be sent.");
            }
        }
        
        baseCount += numEvents;

        try
        {
            await producer.SendAsync(eventBatch);

            Console.WriteLine($"Sent {numEvents} events to Event Hub '{eventHubName}' in namespace '{eventHubNamespace}'.");
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"An error occurred while sending events to Event Hub: {ex.Message}");
        }
        finally
        {
            await producer.DisposeAsync();
        }                
    }
}
