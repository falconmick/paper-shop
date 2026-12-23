using Npgsql;

var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

app.MapGet("/", () => "Hello World!");

app.MapGet("/health/db", async (IConfiguration configuration, CancellationToken cancellationToken) =>
{
    var connectionString = configuration.GetConnectionString("Postgres");
    if (string.IsNullOrWhiteSpace(connectionString))
        return Results.StatusCode(StatusCodes.Status503ServiceUnavailable);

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

app.Run();
