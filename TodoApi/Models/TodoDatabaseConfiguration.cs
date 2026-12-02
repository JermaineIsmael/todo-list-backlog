using Microsoft.EntityFrameworkCore;

namespace TodoApi.Models;

public static class TodoDatabaseConfiguration
{
    public static IServiceCollection AddTodoDatabase(
        this IServiceCollection services, IConfiguration configuration)
    {
        switch (configuration["Storage:Provider"])
        {
            case "InMemory":
                services.AddDbContext<TodoContext>(options => options.UseInMemoryDatabase("TodoList"));
                break;
            case "SqlServer":
                var connectionString = configuration.GetConnectionString("TodoDb");
                if (string.IsNullOrWhiteSpace(connectionString))
                    throw new InvalidOperationException("ConnectionStrings:TodoDb is required when Storage:Provider is SqlServer.");
                services.AddDbContext<TodoContext>(options =>
                    options.UseSqlServer(connectionString, sql => sql.EnableRetryOnFailure()));
                break;
            default:
                throw new InvalidOperationException("Storage:Provider must be InMemory or SqlServer.");
        }

        return services;
    }
}
