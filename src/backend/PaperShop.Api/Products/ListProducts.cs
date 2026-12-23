using Marten;
using Wolverine.Http;

namespace PaperShop.Api.Products;

public static class ListProductsEndpoint
{
    [WolverineGet("/products")]
    public static Task<IReadOnlyList<ProductListing>> Get(IQuerySession session, CancellationToken ct) =>
        session.Query<ProductListing>().OrderBy(product => product.Id).ToListAsync(ct);
}
