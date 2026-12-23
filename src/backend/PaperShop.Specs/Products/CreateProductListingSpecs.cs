using Bobcat;
using Bobcat.Xunit;
using Microsoft.AspNetCore.Mvc;
using PaperShop.Api.Products;
using Xunit;

namespace PaperShop.Specs.Products;

[BobcatFeature("Creating a product listing")]
[BobcatSlice(SliceType = typeof(CreateProductListing), Chapter = "Product catalog")]
public sealed class CreateProductListingSpecs(ShopFixture shop) : ShopSpec(shop)
{
    [BobcatSpec(Rule = ProductCatalogModel.Create)]
    public async Task creating_a_listing_returns_the_saved_product()
    {
        var listing = await WhenPosted<ProductListing>(
            new CreateProductListing("  Sketchbook ", " A5, unlined  ", 12.50m, 8), "/products");

        ThenResponseIs(201);
        Assert.NotNull(listing);
        var id = listing.Id;
        ThenLocationIdentifiesTheListing(id);
        ThenMatches(listing, new ProductListing(id, "Sketchbook", "A5, unlined", 12.50m, 8));
        await ThenEventsOn<ProductListing>(id, 0L,
            new ProductListingCreated(id, "Sketchbook", "A5, unlined", 12.50m, 8));
        await ThenReadModel<ProductListing>(id, listing);
    }

    [BobcatSpec(Rule = ProductCatalogModel.NonNegative)]
    public async Task a_free_sample_can_be_out_of_stock()
    {
        var listing = await WhenPosted<ProductListing>(
            new CreateProductListing("Sample", "Linen paper", 0m, 0), "/products");

        ThenResponseIs(201);
        Assert.NotNull(listing);
        var id = listing.Id;
        await ThenEventsOn<ProductListing>(id, 0L,
            new ProductListingCreated(id, "Sample", "Linen paper", 0m, 0));
    }

    [BobcatSpec(Rule = ProductCatalogModel.Required)]
    public async Task missing_fields_are_reported_together()
    {
        await WhenPosted(new CreateProductListing(null, null, null, null), "/products");

        ThenResponseIs(400);
        await ThenRefusedWithProblem();
        await ThenValidationErrors("name", "description", "price", "stock");
        ThenNothingCaused();
    }

    [BobcatSpec(Rule = ProductCatalogModel.Required)]
    public async Task whitespace_does_not_count_as_a_name_or_description()
    {
        await WhenPosted(new CreateProductListing(" ", "  ", 3m, 2), "/products");

        ThenResponseIs(400);
        await ThenRefusedWithProblem();
        await ThenValidationErrors("name", "description");
        ThenNothingCaused();
    }

    [BobcatSpec(Rule = ProductCatalogModel.NonNegative)]
    public async Task negative_price_and_stock_are_rejected()
    {
        await WhenPosted(new CreateProductListing("Refill", "Grid paper", -0.01m, -1), "/products");

        ThenResponseIs(400);
        await ThenRefusedWithProblem();
        await ThenValidationErrors("price", "stock");
        ThenNothingCaused();
    }

    [Then("The Location header identifies the new listing")]
    internal void ThenLocationIdentifiesTheListing(Guid id)
    {
        Assert.NotEqual(Guid.Empty, id);
        Assert.Equal($"/products/{id}", LastResponse!.Context.Response.Headers.Location.ToString());
    }

    [Then("Validation errors identify {fields}")]
    internal async Task ThenValidationErrors(params string[] fields)
    {
        var problem = await LastResponse!.ReadAsJsonAsync<ValidationProblemDetails>();
        Assert.NotNull(problem);
        Assert.Equal(fields.Order(), problem.Errors.Keys.Order());
    }
}
