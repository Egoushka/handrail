using System.ComponentModel;
using Handrail;
using Handrail.AspNetCore;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddWebMcp();
builder.Services.AddWebMcpTools<HelloTools>();

var app = builder.Build();
app.MapWebMcp();
app.MapGet("/", () => "Hello from a Handrail app");
app.Run();

public class HelloTools
{
    /// <summary>Greet someone by name.</summary>
    [WebMcpTool("say_hello", ReadOnly = true)]
    public string SayHello([Description("Who to greet")] string name) => $"Hello, {name}";
}
