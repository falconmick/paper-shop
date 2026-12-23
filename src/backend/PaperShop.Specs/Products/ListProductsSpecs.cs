using Bobcat;
using Bobcat.Xunit;
using PaperShop.Api.Products;

namespace PaperShop.Specs.Products;

[BobcatFeature("Browsing the catalog")]
[BobcatSlice(SliceName = "GET /products", Chapter = "Product catalog")]
public sealed class ListProductsSpecs(ShopFixture shop) : ShopSpec(shop)
{
    [BobcatSpec(Rule = ProductCatalogModel.Browse)]
    public async Task an_empty_catalog_returns_an_empty_list()
    {
        var products = await WhenReading<ProductListing[]>("/products");

        ThenResponseIs(200);
        ThenMatches(products, new ProductListing[] { });
    }

    [BobcatSpec(Rule = ProductCatalogModel.Browse)]
    public async Task products_are_listed_by_id_even_when_created_in_reverse_order()
    {
        var first = Guid.Parse("00000000-0000-0000-0000-000000000001");
        var second = Guid.Parse("00000000-0000-0000-0000-000000000002");
        await GivenEvents<ProductListing>(second, new ProductListingCreated(second, "Card", "A6", 1m, 0));
        await GivenEvents<ProductListing>(first, new ProductListingCreated(first, "Pad", "A4", 5m, 10));

        var products = await WhenReading<ProductListing[]>("/products");

        ThenResponseIs(200);
        ThenMatches(products, new[]
        {
            new ProductListing(first, "Pad", "A4", 5m, 10),
            new ProductListing(second, "Card", "A6", 1m, 0)
        });
    }
}
