/**
 * Copyright Amazon.com, Inc. or its affiliates. All Rights Reserved.
 * SPDX-License-Identifier: MIT-0
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy of this
 * software and associated documentation files (the "Software"), to deal in the Software
 * without restriction, including without limitation the rights to use, copy, modify,
 * merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
 * permit persons to whom the Software is furnished to do so.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
 * INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A
 * PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
 * HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
 * OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
 * SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
 */

package com.amazon.sample.orders.messaging.rabbitmq;

import com.amazon.sample.events.orders.OrderCreatedEvent;
import com.amazon.sample.orders.config.messaging.RabbitMQMessagingConfig;
import lombok.extern.slf4j.Slf4j;
import org.springframework.amqp.rabbit.annotation.RabbitListener;

/**
 * Consumes the order events that orders publishes to RabbitMQ, from the queue bound to the orders exchange, and logs
 * them. It stands for a downstream service, such as fulfillment, so that the messages don't pile up in the queue,
 * and so that the messaging instrumentation sees both the producer and the consumer of each message.
 */
@Slf4j
public class RabbitMQOrdersEventConsumer {

  @RabbitListener(queues = RabbitMQMessagingConfig.ORDERS_ORDERS_QUEUE)
  public void onOrderCreated(OrderCreatedEvent event) {
    log.info(
      "Received the order created event of order {}",
      event.getOrder() == null ? null : event.getOrder().getId()
    );
  }
}
