using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using TodoApi.Models;

namespace TodoApi.Tests;

public class TodoDatabaseConfigurationTests
{
    [Theory]
    [InlineData("InMemory", "Microsoft.EntityFrameworkCore.InMemory")]
    [InlineData("SqlServer", "Microsoft.EntityFrameworkCore.SqlServer")]
    public void AddTodoDatabase_ConfiguresSelectedProvider(string provider, string expectedProvider)
    {
        var configuration = CreateConfiguration(provider, "Server=localhost;Database=TodoDb");
        using var services = new ServiceCollection().AddTodoDatabase(configuration).BuildServiceProvider();
        using var context = services.GetRequiredService<TodoContext>();

        Assert.Equal(expectedProvider, context.Database.ProviderName);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("unknown")]
    public void AddTodoDatabase_RejectsInvalidProvider(string? provider)
    {
        var configuration = CreateConfiguration(provider, null);

        Assert.Throws<InvalidOperationException>(() => new ServiceCollection().AddTodoDatabase(configuration));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData(" ")]
    public void AddTodoDatabase_RequiresSqlConnectionString(string? connectionString)
    {
        var configuration = CreateConfiguration("SqlServer", connectionString);

        Assert.Throws<InvalidOperationException>(() => new ServiceCollection().AddTodoDatabase(configuration));
    }

    private static IConfiguration CreateConfiguration(string? provider, string? connectionString) =>
        new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["Storage:Provider"] = provider,
            ["ConnectionStrings:TodoDb"] = connectionString
        }).Build();
}
