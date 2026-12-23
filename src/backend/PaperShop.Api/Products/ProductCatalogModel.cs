using JasperFx.Events.EventModeling;

namespace PaperShop.Api.Products;

public sealed class ProductCatalogModel : EventModelDefinition
{
    public const string Create = "Creating a listing trims its name and description and starts its own stream";
    public const string Required = "Every listing needs a name, description, price and stock count";
    public const string NonNegative = "Price and stock may be zero but cannot be negative";
    public const string Project = "A listing is available as soon as its creation event is saved";
    public const string Browse = "The catalog shows every listing in ascending ID order";

    public override void Configure(EventModelBuilder model)
    {
        model.InChapter("Product catalog");

        model.Command<CreateProductListing>()
            .StartsStream<ProductListing>()
            .Emits<ProductListingCreated>()
            .Rule(Create)
            .Rule(Required)
            .Rule(NonNegative);

        model.View<ProductListing>()
            .On<ProductListingCreated>()
            .AsSingleStream().Inline()
            .Rule(Project);

        model.Query<ProductListing>("GET /products")
            .Rule(Browse);
    }
}
