using Bobcat;
using Bobcat.Xunit;
using PaperShop.Api.Products;

namespace PaperShop.Specs.Products;

[BobcatFeature("Projecting a listing")]
[BobcatSlice(SliceType = typeof(ProductListing), Chapter = "Product catalog", Pattern = "View")]
public sealed class ProductListingSpecs(ShopFixture shop) : ShopSpec(shop)
{
    [BobcatSpec(Rule = ProductCatalogModel.Project)]
    public async Task a_creation_event_builds_the_listing_immediately()
    {
        var id = Guid.CreateVersion7();
        await GivenEvents<ProductListing>(id, new ProductListingCreated(id, "Pad", "A4", 5m, 10));

        await ThenReadModel<ProductListing>(id, new ProductListing(id, "Pad", "A4", 5m, 10));
    }
}
