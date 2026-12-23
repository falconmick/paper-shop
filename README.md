# Paper Shop

## Try the Bobcat specifications

From the repository root, preview the catalog rules, then run their examples against PostgreSQL.

```bash
bash scripts/specs.sh preview
bash scripts/specs.sh
```

The preview needs the .NET 11 SDK and no database. The run uses the same Docker Compose setup as `bash scripts/api.sh test`. The script restores the pinned Bobcat CLI. **Run Bobcat specs** in T3 runs the same suite.

The latest run writes a [standalone HTML report](artifacts/bobcat/results.html) and [Markdown examples](artifacts/bobcat/docs/index.md). Both are generated locally. A filtered run reports just the selected examples.

## How the catalog is specified

This follows JasperFx's [Event Modeling the Critter Stack Way](https://www.youtube.com/watch?v=cGLAy2BS5kQ) and [Wolverine 7 walkthrough](https://jasperfx.net/news/event-model-board-to-running-specs). The [event model](src/backend/PaperShop.Api/Products/ProductCatalogModel.cs) declares the existing catalog directly in C#. Each rule has executable examples. Bobcat renders the steps from those xUnit tests, so edits to an example also change its documentation.

| Slice | Example |
| --- | --- |
| [CreateProductListing](src/backend/PaperShop.Specs/Products/CreateProductListingSpecs.cs) | Posting a sketchbook with extra whitespace returns the trimmed listing and saves one creation event on the returned ID. Invalid input reports the fields and emits nothing. |
| [ProductListing](src/backend/PaperShop.Specs/Products/ProductListingSpecs.cs) | Saving a creation event makes its listing available immediately through Marten's inline projection. |
| [GET /products](src/backend/PaperShop.Specs/Products/ListProductsSpecs.cs) | Given two listings created in reverse ID order, the catalog returns both in ascending ID order, including the one with no stock. |

[Alba hosts the actual API](src/backend/PaperShop.Specs/ShopFixture.cs) in the test process. Each host gets a fresh database on the disposable PostgreSQL server. The tests share a host and reset its stores between examples. The wrapper removes the containers and volume on exit.

The POST endpoint invokes a Wolverine handler. The handler writes the event, so the creation example checks the entire stream from version zero with `ThenEventsOn`. The query examples seed events directly to exercise the read side independently.

## Change a rule

1. Declare the rule in the event model. Add a `[BobcatSpec(Rule = ...)]` example to the corresponding `[BobcatSlice]` class.
2. Read the preview with someone who knows the business rule. Run the example and check that it fails for the expected reason.
3. Implement the behavior, rerun the slice, then inspect the merged model for uncovered rules and disagreements.

```bash
bash scripts/specs.sh preview --slice CreateProductListing
bash scripts/specs.sh run --slice CreateProductListing
bash scripts/specs.sh model
```

The model currently flags a delivery question for `ProductListing`. Wolverine infers a published message from the handler's return type. The endpoint consumes that value as the reply to `InvokeAsync<ProductListing>`. The outgoing message in the handler is `ProductListingCreated`.

For the standard .NET test runner, use `bash scripts/api.sh test dotnet test`. The wrapper supplies the test database connection.

## See the model and run together

Start `bash scripts/specs.sh ui` in one terminal. In a second terminal, run the following commands. Live publishing also uses `jq` and `curl`.

```bash
bash scripts/specs.sh live
dotnet bobcat slice-coverage
```

Open the [run board](http://localhost:5525/) or the [event model](http://localhost:5525/event-model) on the machine running Bobcat. Stop the viewer with Ctrl+C. The live command sends the API model and Bobcat sends the examples and verdicts under the same name, `PaperShop.Api`.

Bobcat.Console 1.5.2 uses an older JasperFx.Events reader. The live command omits the unsupported `claimedBy.ViewLifecycle` metadata key from the upload. The full export stays in `artifacts/bobcat/event-model.json`.
