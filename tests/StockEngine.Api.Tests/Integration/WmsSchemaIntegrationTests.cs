using MySqlConnector;

namespace StockEngine.Api.Tests.Integration;

public sealed class WmsSchemaIntegrationTests(StockEngineApiFactory factory) : IClassFixture<StockEngineApiFactory>
{
    [Fact]
    public async Task Development_host_startup_creates_WMS_tables()
    {
        _ = factory.CreateClient();

        await using var connection = new MySqlConnection(factory.ConnectionString);
        await connection.OpenAsync();

        await using var inventory = new MySqlCommand(
            """
            SELECT 1
            FROM information_schema.tables
            WHERE table_schema = DATABASE() AND table_name = 'inventory'
            LIMIT 1
            """,
            connection);
        Assert.NotNull(await inventory.ExecuteScalarAsync());

        await using var migrations = new MySqlCommand(
            """
            SELECT COUNT(*)
            FROM schema_migrations
            """,
            connection);
        var applied = (long)(await migrations.ExecuteScalarAsync() ?? 0L);
        Assert.True(applied > 0);
    }
}