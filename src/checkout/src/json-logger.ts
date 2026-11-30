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

import { ConsoleLogger, LogLevel } from '@nestjs/common';
import { trace } from '@opentelemetry/api';

/**
 * Logs one JSON object per line, with the trace_id and span_id of the active span, so that the log lines link to
 * their traces. The active span comes from the OpenTelemetry API, which both the OpenTelemetry SDK of the application
 * and the DDOT SDK for Node.js implement. Enabled with RETAIL_CHECKOUT_LOGGING_JSON=true.
 */
export class JsonLogger extends ConsoleLogger {
  constructor() {
    super({ json: true });
  }

  protected printAsJson(
    message: unknown,
    options: {
      context: string;
      logLevel: LogLevel;
      writeStreamType?: 'stdout' | 'stderr';
      errorStack?: unknown;
    },
  ) {
    const spanContext = trace.getActiveSpan()?.spanContext();
    const logObject: Record<string, unknown> = {
      timestamp: new Date().toISOString(),
      level: options.logLevel,
      message,
    };
    if (options.context) {
      logObject.context = options.context;
    }
    if (options.errorStack) {
      logObject.stack = options.errorStack;
    }
    if (spanContext && trace.isSpanContextValid(spanContext)) {
      logObject.trace_id = spanContext.traceId;
      logObject.span_id = spanContext.spanId;
    }
    process[options.writeStreamType ?? 'stdout'].write(
      `${JSON.stringify(logObject)}\n`,
    );
  }
}
