using Microsoft.EntityFrameworkCore;
using TodoApi.Controllers;
using TodoApi.Models;

namespace TodoApi.Tests;

public class TodoItemsControllerTests
{
    /// <summary>
    /// Verifies title lookup returns the matching item from an isolated in-memory database.
    /// </summary>
    [Fact]
    public async Task GetTodoItemTitle_WhenNameMatches_ReturnsMatchingItem()
    {
        var options = new DbContextOptionsBuilder<TodoContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        await using var context = new TodoContext(options);
        var expectedItem = new TodoItem
        {
            Name = "Write documentation",
            IsComplete = false
        };
        context.TodoItems.AddRange(
            new TodoItem { Name = "Unrelated task", IsComplete = true },
            expectedItem);
        await context.SaveChangesAsync();
        var controller = new TodoItemsController(context);

        var result = await controller.GetTodoItemTitle("Write documentation");

        Assert.Null(result.Result);
        var actualItem = Assert.IsType<TodoItem>(result.Value);
        Assert.Equal(expectedItem.Id, actualItem.Id);
        Assert.Equal("Write documentation", actualItem.Name);
        Assert.False(actualItem.IsComplete);
    }
}
