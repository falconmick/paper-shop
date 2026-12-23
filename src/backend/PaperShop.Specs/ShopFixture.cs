using Alba;
using Bobcat;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.Logging;
using Npgsql;
using PaperShop.Api.Products;
using Wolverine.Bobcat.Http;
using Xunit;

[assembly: EventModelName("PaperShop.Api")]

namespace PaperShop.Specs;

[CollectionDefinition]
public sealed class ShopCollection : ICollectionFixture<ShopFixture>;

public sealed class ShopFixture : IAsyncLifetime
{
    public IAlbaHost Host { get; private set; } = null!;

    public async ValueTask InitializeAsync()
    {
        var connectionString = Environment.GetEnvironmentVariable("PAPER_SHOP_TEST_POSTGRES")
            ?? throw new InvalidOperationException("Run with bash scripts/api.sh test dotnet test");

        // The Compose API has its own Wolverine workers. Create a separate database per
        // test host on the same disposable server, removed with the volume on exit.
        var specs = new NpgsqlConnectionStringBuilder(connectionString) { Database = $"specs_{Guid.NewGuid():N}" };
        await using var connection = new NpgsqlConnection(connectionString);
        await connection.OpenAsync();
        await using var create = new NpgsqlCommand($"CREATE DATABASE {specs.Database}", connection);
        await create.ExecuteNonQueryAsync();

        Host = await AlbaHost.For<CreateProductListing>(builder =>
        {
            builder.UseSetting("ConnectionStrings:Postgres", specs.ConnectionString);
            builder.ConfigureLogging(logging => logging
                .AddFilter("Marten", LogLevel.Warning)
                .AddFilter("Wolverine", LogLevel.Warning));
        });
    }

    public async ValueTask DisposeAsync()
    {
        if (Host is not null) await Host.DisposeAsync();
    }
}

// List assertions observe the whole catalog. Serialize the specs that share it.
[Collection<ShopCollection>]
public abstract class ShopSpec(ShopFixture shop) : WolverineHttpSpec(shop.Host), IAsyncLifetime
{
    public async ValueTask InitializeAsync() => await ResetAsync();
    public ValueTask DisposeAsync() => ValueTask.CompletedTask;
}
