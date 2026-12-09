/*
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

package com.amazon.sample.orders.config.messaging;

import com.amazon.sample.orders.messaging.sqs.SqsMessagingProvider;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.awspring.cloud.autoconfigure.sqs.SqsAutoConfiguration;
import io.awspring.cloud.autoconfigure.sqs.SqsProperties;
import io.awspring.cloud.sqs.operations.SqsTemplate;
import io.opentelemetry.api.OpenTelemetry;
import io.opentelemetry.instrumentation.awssdk.v2_2.AwsSdkTelemetry;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import software.amazon.awssdk.services.sqs.SqsAsyncClient;
import software.amazon.awssdk.services.sqs.SqsAsyncClientBuilder;

@Configuration
@ConditionalOnProperty(
  prefix = MessagingProperties.PREFIX,
  name = "provider",
  havingValue = "sqs"
)
@Slf4j
public class SqsMessagingConfig extends SqsAutoConfiguration {

  public SqsMessagingConfig(SqsProperties sqsProperties) {
    super(sqsProperties);
  }

  @Value("${retail.orders.messaging.sqs.topic}")
  private String messageQueueTopic;

  @Bean
  public SqsAsyncClient sqsQueue(
    OpenTelemetry openTelemetry,
    @Value("${otel.sdk.disabled:false}") boolean otelSdkDisabled
  ) {
    SqsAsyncClientBuilder builder = SqsAsyncClient.builder();
    // The upstream OpenTelemetry AWS SDK instrumentation, only when the OpenTelemetry SDK of the Spring Boot starter
    // runs. Otherwise, an injected Java agent, such as the DDOT SDK Java agent, instruments the AWS SDK itself, and this
    // interceptor, which calls the OpenTelemetry API that the agent implements, would create a second span per call.
    if (!otelSdkDisabled) {
      builder.overrideConfiguration(c ->
        c.addExecutionInterceptor(
          AwsSdkTelemetry.create(openTelemetry).newExecutionInterceptor()
        )
      );
    }
    return builder.build();
  }

  @Bean
  public SqsMessagingProvider messagingProvider(
    SqsAsyncClient amazonSqs,
    ObjectMapper mapper
  ) {
    log.info("Creating SQS messaging provider");

    return new SqsMessagingProvider(
      messageQueueTopic,
      SqsTemplate.newSyncTemplate(amazonSqs),
      mapper
    );
  }
}
