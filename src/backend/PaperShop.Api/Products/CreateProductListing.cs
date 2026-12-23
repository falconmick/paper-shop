using Marten;
using Wolverine;
using Wolverine.Http;

namespace PaperShop.Api.Products;

public sealed record ProductListing(Guid Id, string Name, string Description, decimal Price, int Stock);

public sealed record CreateProductListing(
    string? Name, string? Description, decimal? Price, int? Stock);

public sealed record CreateProductListingResult(
    ProductListing? Listing, Dictionary<string, string[]> Errors);

public static class CreateProductListingHandler
{
    public static CreateProductListingResult Handle(CreateProductListing command, IDocumentSession session)
    {
        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrWhiteSpace(command.Name))
            errors["name"] = ["Name is required."];
        if (string.IsNullOrWhiteSpace(command.Description))
            errors["description"] = ["Description is required."];
        if (command.Price is null or < 0)
            errors["price"] = ["Price is required and must be non-negative."];
        if (command.Stock is null or < 0)
            errors["stock"] = ["Stock is required and must be non-negative."];

        if (errors.Count > 0)
            return new(null, errors);

        var listing = new ProductListing(Guid.CreateVersion7(), command.Name!.Trim(),
            command.Description!.Trim(), command.Price!.Value, command.Stock!.Value);
        session.Insert(listing);
        return new(listing, errors);
    }
}

public static class CreateProductListingEndpoint
{
    [WolverinePost("/products")]
    public static async Task<IResult> Post(CreateProductListing command, IMessageBus bus, CancellationToken ct)
    {
        var result = await bus.InvokeAsync<CreateProductListingResult>(command, ct);
        return result.Listing is { } listing
            ? Results.Created($"/products/{listing.Id}", listing)
            : Results.ValidationProblem(result.Errors);
    }
}
