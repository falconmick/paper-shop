using FluentValidation;
using Marten;
using Wolverine;
using Wolverine.Http;

namespace PaperShop.Api.Products;

public sealed record ProductListing(Guid Id, string Name, string Description, decimal Price, int Stock);

public sealed record CreateProductListing(
    string? Name, string? Description, decimal? Price, int? Stock);

public sealed class CreateProductListingValidator : AbstractValidator<CreateProductListing>
{
    public CreateProductListingValidator()
    {
        RuleFor(x => x.Name).NotEmpty().OverridePropertyName("name");
        RuleFor(x => x.Description).NotEmpty().OverridePropertyName("description");
        RuleFor(x => x.Price).NotNull().GreaterThanOrEqualTo(0m).OverridePropertyName("price");
        RuleFor(x => x.Stock).NotNull().GreaterThanOrEqualTo(0).OverridePropertyName("stock");
    }
}

public static class CreateProductListingHandler
{
    public static ProductListing Handle(CreateProductListing command, IDocumentSession session)
    {
        var listing = new ProductListing(Guid.CreateVersion7(), command.Name!.Trim(),
            command.Description!.Trim(), command.Price!.Value, command.Stock!.Value);
        session.Insert(listing);
        return listing;
    }
}

public static class CreateProductListingEndpoint
{
    [WolverinePost("/products")]
    public static async Task<IResult> Post(CreateProductListing command, IMessageBus bus, CancellationToken ct)
    {
        var listing = await bus.InvokeAsync<ProductListing>(command, ct);
        return Results.Created($"/products/{listing.Id}", listing);
    }
}
