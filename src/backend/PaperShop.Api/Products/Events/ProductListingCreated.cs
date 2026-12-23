namespace PaperShop.Api.Products;

public sealed record ProductListingCreated(Guid Id, string Name, string Description, decimal Price, int Stock);
