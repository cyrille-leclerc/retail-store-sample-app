# Datadog APM: operation names of the Compose dry run

Queried from Datadog (site `datadoghq.eu`) on 2026-12-14, between 15:36 and 16:26 UTC, for `env:ddot-compose-dryrun`, with the
Datadog MCP server. The Java services sent spans from 16:13 UTC only, after `OTEL_SDK_DISABLED=true` was removed from their
environment (see `out/compose/README.md`). The span counts are indexed spans, and the trace metric counts cover all the
requests: compare names, not counts.

SDKs: `dd-java-agent` 1.69.1 (cart, orders, ui), `dd-trace` 6.23.0 (checkout), and the upstream OpenTelemetry SDK for Go
(catalog), through `datadog/ddot-collector:7.86.0` and its `datadog` connector.

## Operation names and span kinds

| Service  | Operation name                      | Span kind   | Indexed spans |
| -------- | ----------------------------------- | ----------- | ------------- |
| cart     | `aws.http`                          | client      | 268           |
| cart     | `servlet.request`                   | server      | 284           |
| cart     | `spring.handler`                    | server      | 284           |
| catalog  | `http.server.request`               | server      | 323           |
| catalog  | `mysql.query`                       | client      | 789           |
| checkout | `Internal`                          | unspecified | 1713          |
| checkout | `client.request`                    | client      | 216           |
| checkout | `http.client.request`               | client      | 39            |
| checkout | `http.server.request`               | server      | 224           |
| orders   | `amqp.command`                      | client      | 3             |
| orders   | `amqp.command`                      | producer    | 29            |
| orders   | `postgresql.query`                  | client      | 269           |
| orders   | `repository.operation`              | client      | 29            |
| orders   | `servlet.request`                   | server      | 95            |
| orders   | `spring.handler`                    | server      | 95            |
| ui       | `cartcontroller.add`                | server      | 15            |
| ui       | `cartcontroller.cart`               | server      | 8             |
| ui       | `catalogcontroller.catalog`         | server      | 15            |
| ui       | `catalogcontroller.item`            | server      | 31            |
| ui       | `checkoutcontroller.checkout`       | server      | 12            |
| ui       | `checkoutcontroller.handledelivery` | server      | 18            |
| ui       | `checkoutcontroller.handlepayment`  | server      | 29            |
| ui       | `checkoutcontroller.handleshipping` | server      | 17            |
| ui       | `homecontroller.home`               | server      | 11            |
| ui       | `http.request`                      | client      | 6             |
| ui       | `internal`                          | internal    | 4332          |
| ui       | `netty.request`                     | server      | 215           |
| ui       | `okhttp.request`                    | client      | 610           |
| ui       | `readoperationhandler.handle`       | server      | 59            |

## Main resources per operation

The most frequent resources, up to 8 per operation.

| Service  | Operation name                     | Resource                                                             | Indexed spans |
| -------- | ---------------------------------- | -------------------------------------------------------------------- | ------------- |
| cart     | `aws.http`                         | `DynamoDb.Query`                                                     | 206           |
| cart     | `aws.http`                         | `DynamoDb.DeleteItem`                                                | 29            |
| cart     | `aws.http`                         | `DynamoDb.GetItem`                                                   | 15            |
| cart     | `aws.http`                         | `DynamoDb.PutItem`                                                   | 15            |
| cart     | `servlet.request`                  | `GET /carts/{customerId}`                                            | 176           |
| cart     | `servlet.request`                  | `GET /actuator/health`                                               | 64            |
| cart     | `servlet.request`                  | `DELETE /carts/{customerId}`                                         | 29            |
| cart     | `servlet.request`                  | `POST /carts/{customerId}/items`                                     | 15            |
| cart     | `spring.handler`                   | `CartsController.get`                                                | 176           |
| cart     | `spring.handler`                   | `OperationHandler.handle`                                            | 64            |
| cart     | `spring.handler`                   | `CartsController.delete`                                             | 29            |
| cart     | `spring.handler`                   | `CartsController.addToCart`                                          | 15            |
| catalog  | `http.server.request`              | `GET /catalog/products/:id`                                          | 167           |
| catalog  | `http.server.request`              | `GET /catalog/size`                                                  | 70            |
| catalog  | `http.server.request`              | `GET /catalog/products`                                              | 66            |
| catalog  | `http.server.request`              | `GET /catalog/tags`                                                  | 20            |
| catalog  | `mysql.query`                      | `SELECT * FROM products WHERE id = ? ORDER BY products . id LIMIT ?` | 167           |
| catalog  | `mysql.query`                      | `SELECT * FROM tags WHERE tags . name = ?`                           | 167           |
| catalog  | `mysql.query`                      | `SELECT count ( * ) FROM products`                                   | 70            |
| checkout | `Internal`                         | `<anonymous>`                                                        | 1041          |
| checkout | `Internal`                         | `handle`                                                             | 224           |
| checkout | `Internal`                         | `jsonParser`                                                         | 224           |
| checkout | `Internal`                         | `urlencodedParser`                                                   | 224           |
| checkout | `client.request`                   | `get`                                                                | 86            |
| checkout | `client.request`                   | `del`                                                                | 39            |
| checkout | `client.request`                   | `client`                                                             | 8             |
| checkout | `client.request`                   | `orders:8080`                                                        | 3             |
| checkout | `http.client.request`              | `POST`                                                               | 39            |
| checkout | `http.server.request`              | `GET /health`                                                        | 79            |
| checkout | `http.server.request`              | `POST /checkout/:customerId/update`                                  | 61            |
| checkout | `http.server.request`              | `GET /checkout/:customerId`                                          | 45            |
| checkout | `http.server.request`              | `POST /checkout/:customerId/submit`                                  | 39            |
| orders   | `amqp.command`                     | `basic.publish orders-exchange -> <all>`                             | 29            |
| orders   | `postgresql.query`                 | `INSERT INTO orders ( created_date, id ) VALUES ( ? )`               | 29            |
| orders   | `repository.operation`             | `OrderRepository.save`                                               | 29            |
| orders   | `servlet.request`                  | `GET /actuator/health`                                               | 66            |
| orders   | `servlet.request`                  | `POST /orders`                                                       | 29            |
| orders   | `spring.handler`                   | `OrderController.order`                                              | 29            |
| ui       | `internal`                         | `getHttpResponseMessage`                                             | 610           |
| ui       | `internal`                         | `getRequestFromRequestInformation`                                   | 610           |
| ui       | `internal`                         | `getRootParseNode`                                                   | 610           |
| ui       | `internal`                         | `retryCAEResponseIfRequired`                                         | 610           |
| ui       | `internal`                         | `getObjectValue`                                                     | 538           |
| ui       | `internal`                         | `send - {+baseurl}/carts/{customerId}`                               | 205           |
| ui       | `netty.request`                    | `GET /actuator/health`                                               | 59            |
| ui       | `netty.request`                    | `GET /catalog/{id}`                                                  | 31            |
| ui       | `netty.request`                    | `POST /checkout`                                                     | 17            |
| ui       | `netty.request`                    | `POST /cart`                                                         | 15            |
| ui       | `netty.request`                    | `GET /catalog`                                                       | 15            |
| ui       | `okhttp.request`                   | `GET`                                                                | 490           |
| ui       | `okhttp.request`                   | `POST`                                                               | 91            |
| ui       | `okhttp.request`                   | `DELETE`                                                             | 29            |
| ui       | `http.request`                     | `GET`                                                                | 3             |
| ui       | `http.request`                     | `PUT`                                                                | 3             |
| ui       | `checkoutcontroller.handlepayment` | `CheckoutController.handlePayment`                                   | 29            |
| ui       | `readoperationhandler.handle`      | `ReadOperationHandler.handle`                                        | 59            |

## Trace metrics computed by the `datadog` connector

The `trace.<operation name>.hits` metrics found for the operation names above.

| Metric                           | Service  | Hits  |
| -------------------------------- | -------- | ----- |
| `trace.servlet.request.hits`     | cart     | 1462  |
| `trace.servlet.request.hits`     | orders   | 140   |
| `trace.http.server.request.hits` | catalog  | 4322  |
| `trace.http.server.request.hits` | checkout | 744   |
| `trace.netty.request.hits`       | ui       | 1195  |
| `trace.spring.handler.hits`      | cart     | 1462  |
| `trace.spring.handler.hits`      | orders   | 140   |
| `trace.http.request.hits`        | ui       | 12    |
| `trace.client.request.hits`      | checkout | 788   |
| `trace.http.client.request.hits` | checkout | 108   |
| `trace.aws.http.hits`            | cart     | 1524  |
| `trace.okhttp.request.hits`      | ui       | 4420  |
| `trace.postgresql.query.hits`    | orders   | 477   |
| `trace.mysql.query.hits`         | catalog  | 10372 |
| `trace.amqp.command.hits`        | orders   | 68    |

## Second run: orders consumes its order events

Queried on 2026-12-14 from 20:14 UTC, after `RETAIL_ORDERS_MESSAGING_RABBITMQ_CONSUMER_ENABLED=true` was added to orders
in `docker-compose.ddot.yml`, and after cart was renamed `carts`. The other operation names are unchanged.

| Operation name   | Span kind   | Resource                                     | Indexed spans |
| ---------------- | ----------- | -------------------------------------------- | ------------- |
| `amqp.command`   | producer    | `basic.publish orders-exchange -> <all>`     | 19            |
| `amqp.command`   | consumer    | `basic.deliver orders-orders-queue`          | 19            |
| `amqp.command`   | client      | `basic.ack`, `queue.declare`, `basic.qos`, … | 11            |
| `spring.consume` | consumer    | `RabbitMQOrdersEventConsumer.onOrderCreated` | 19            |
| `amqp.consume`   | unspecified | `amqp.consume orders-orders-queue`           | 23            |

| Metric                      | Service | Hits |
| --------------------------- | ------- | ---- |
| `trace.amqp.command.hits`   | orders  | 197  |
| `trace.spring.consume.hits` | orders  | 61   |

- **The trace context goes through RabbitMQ:** a single trace, such as `6b204e870000000004f63ff28221aec5`, goes from ui
  to orders, with the publish, the deliver, and the consume spans.
- **No `trace.amqp.consume.hits`:** the `amqp.consume` span has no span kind and starts no service, and the `datadog`
  connector only computes trace metrics for spans that start a service and for the server, client, producer, and
  consumer kinds.
- **Data Streams Monitoring:** the publish and deliver spans carry `pathway.hash`, so `dd-java-agent` computes the
  checkpoints. Its startup line has `"data_streams_enabled":true`, `"agent_url":"http://dd-agent:8126"`, and
  `"agent_error":false`. The delivery of the pathway stats to Datadog wasn't checked: the Datadog MCP server has no
  Data Streams Monitoring query. Check the Data Streams Monitoring page for `service:orders`.

## Observations

- **Comparison with the Kubernetes dry runs** of this application (`env:production`, 2026-11-30 to 2026-12-10, `dd-java-agent` 1.69.1 with `DD_TRACE_OTEL_SEMANTICS_ENABLED=true`): the same Java operation names. Differences: the cart service is `carts` on Kubernetes (renamed in `docker-compose.ddot.yml` after this snapshot); `http.client.request` spans on ui and carts until 2026-12-10, the duplicate client spans of the upstream OkHttp and AWS SDK library instrumentations on the branches without commit 9d41261; and `amqp.consume`, `spring.consume`, and `dispatcherhandler.handle` on 2026-11-30 only.
- **Java operation names keep the Datadog names,** such as `servlet.request`, `spring.handler`, `netty.request`, `okhttp.request`, and `aws.http`, with `DD_TRACE_OTEL_SEMANTICS_ENABLED=true`. catalog (upstream OpenTelemetry SDK) and checkout (`dd-trace` with OpenTelemetry semantics) have `http.server.request`. The trace metrics follow: `trace.servlet.request.hits` for cart and orders, `trace.netty.request.hits` for ui, and `trace.http.server.request.hits` for catalog and checkout. The Kubernetes dry runs have the same names (see the comparison above).
- **ui has many `internal` spans** (`getHttpResponseMessage`, `getRootParseNode`, `send - {+baseurl}/carts/{customerId}`): their names are the ones of the Kiota HTTP client of the cart API, which creates spans with the OpenTelemetry API that the DDOT SDK Java agent implements. To check. Each call to cart also has its `okhttp.request` client span.
- **checkout has `Internal` spans with an unspecified kind** (`<anonymous>`, `handle`, `jsonParser`, `urlencodedParser`): middleware spans, such as the Express body parsers. To check which instrumentation creates them.
- **The Redis calls of checkout are `client.request` spans,** with the Redis command as the resource (`get`, `del`).
- **ui Spring handler spans have the `server` kind,** such as `catalogcontroller.item`, under the `netty.request` server span.
