using MySqlConnector;

namespace StockEngine.Api.Tests.Integration;

public sealed class WmsSchemaIntegrationTests(StockEngineApiFactory factory) : IClassFixture<StockEngineApiFactory>
{
    [Fact]
    public async Task Test_host_leaves_WMS_schema_applied_after_startup()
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
        Assert.Equal(1, Convert.ToInt32(await inventory.ExecuteScalarAsync()));

        await using var migrations = new MySqlCommand(
            """
            SELECT COUNT(*)
            FROM schema_migrations
            """,
            connection);
        var applied = Convert.ToInt64(await migrations.ExecuteScalarAsync());
        Assert.True(applied > 0, "Expected at least one WMS migration in schema_migrations.");
    }
}
