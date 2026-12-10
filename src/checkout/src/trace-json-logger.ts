import { ConsoleLogger, LogLevel } from '@nestjs/common';
import { isSpanContextValid, trace } from '@opentelemetry/api';

/**
 * Writes one JSON object per line, with the trace and span IDs of the active span, read from the OpenTelemetry API.
 * The DDOT SDK for Node.js doesn't inject them into the NestJS logger, and Datadog links the log lines that the
 * OpenTelemetry Collector tails from the standard output to their traces with the trace_id and span_id keys.
 */
export class TraceJsonLogger extends ConsoleLogger {
  protected getJsonLogObject(
    message: unknown,
    options: {
      context: string;
      logLevel: LogLevel;
      writeStreamType?: 'stdout' | 'stderr';
      errorStack?: unknown;
    },
  ) {
    const logObject = super.getJsonLogObject(message, options);
    const spanContext = trace.getActiveSpan()?.spanContext();
    if (!spanContext || !isSpanContextValid(spanContext)) {
      return logObject;
    }
    return {
      ...logObject,
      trace_id: spanContext.traceId,
      span_id: spanContext.spanId,
    };
  }
}
