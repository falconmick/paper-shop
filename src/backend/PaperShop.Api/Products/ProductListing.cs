namespace PaperShop.Api.Products;

public sealed record ProductListing(Guid Id, string Name, string Description, decimal Price, int Stock)
{
    public static ProductListing Create(ProductListingCreated created) =>
        new(created.Id, created.Name, created.Description, created.Price, created.Stock);
}
