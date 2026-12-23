using JasperFx.Events.Projections;
using PaperShop.Api.Products;
using JasperFx;
using Marten;
using Npgsql;
using Wolverine;
using Wolverine.FluentValidation;
using Wolverine.Http;
using Wolverine.Marten;

var builder = WebApplication.CreateBuilder(args);
var connectionString = builder.Configuration.GetConnectionString("Postgres");
if (string.IsNullOrWhiteSpace(connectionString))
    throw new InvalidOperationException("ConnectionStrings:Postgres is required.");

var autoCreate = builder.Environment.IsDevelopment() ? AutoCreate.CreateOrUpdate : AutoCreate.None;

var marten = builder.Services.AddMarten(options =>
{
    options.Connection(connectionString);
    options.DatabaseSchemaName = "marten";
    options.Projections.Snapshot<ProductListing>(SnapshotLifecycle.Inline);
    options.AutoCreateSchemaObjects = autoCreate;
});
marten.UseLightweightSessions()
    .IntegrateWithWolverine(options =>
    {
        // If multiple services share this database, give each its own inbox/outbox schema.
        // Services exchanging messages through PostgreSQL queues must share the transport schema.
        options.MessageStorageSchemaName = "wolverine";
        options.TransportSchemaName = "wolverine";
    });

if (builder.Environment.IsDevelopment())
    marten.ApplyAllDatabaseChangesOnStartup();

builder.Host.UseWolverine(options =>
{
    options.AutoBuildMessageStorageOnStartup = autoCreate;
    options.UseFluentValidation();

    options.Policies.AutoApplyTransactions();
    options.Policies.UseDurableLocalQueues();
    options.Policies.UseDurableInboxOnAllListeners();
    options.Policies.UseDurableOutboxOnAllSendingEndpoints();
});

builder.Services.AddWolverineHttp();

var app = builder.Build();

app.MapGet("/", () => "Hello World!");
app.MapWolverineEndpoints();

app.MapGet("/health/db", async (CancellationToken cancellationToken) =>
{
    try
    {
        await using var connection = new NpgsqlConnection(connectionString);
        await connection.OpenAsync(cancellationToken);
        await using var command = new NpgsqlCommand("""
            SELECT current_database(), ARRAY(
                SELECT schemaname || '.' || tablename
                FROM pg_catalog.pg_tables
                WHERE schemaname NOT LIKE 'pg_%' AND schemaname <> 'information_schema'
                ORDER BY schemaname, tablename
            )
            """, connection);
        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        await reader.ReadAsync(cancellationToken);
        return Results.Ok(new { database = reader.GetString(0), tables = reader.GetFieldValue<string[]>(1) });
    }
    catch (NpgsqlException)
    {
        return Results.StatusCode(StatusCodes.Status503ServiceUnavailable);
    }
});

return await app.RunJasperFxCommands(args);
