import { LoggerService, LogLevel } from '@nestjs/common';
import { trace } from '@opentelemetry/api';

// Writes one JSON object per line, with the trace and span IDs of the active span of the OpenTelemetry API, so that
// the log lines that the OpenTelemetry Collector tails from the standard output are linked to their traces.
// Selected with RETAIL_CHECKOUT_LOG_FORMAT=json.
export class JsonLogger implements LoggerService {
  log(message: unknown, ...optionalParams: unknown[]) {
    this.write('info', message, optionalParams);
  }

  error(message: unknown, ...optionalParams: unknown[]) {
    this.write('error', message, optionalParams);
  }

  warn(message: unknown, ...optionalParams: unknown[]) {
    this.write('warn', message, optionalParams);
  }

  debug(message: unknown, ...optionalParams: unknown[]) {
    this.write('debug', message, optionalParams);
  }

  verbose(message: unknown, ...optionalParams: unknown[]) {
    this.write('trace', message, optionalParams);
  }

  fatal(message: unknown, ...optionalParams: unknown[]) {
    this.write('fatal', message, optionalParams);
  }

  setLogLevels?(levels: LogLevel[]) {
    void levels;
  }

  private write(level: string, message: unknown, optionalParams: unknown[]) {
    const params = [...optionalParams];
    // Nest passes the context as the last parameter, and the stack of an error before it
    const context =
      params.length > 0 && typeof params[params.length - 1] === 'string'
        ? (params.pop() as string)
        : undefined;
    const record: Record<string, unknown> = {
      timestamp: new Date().toISOString(),
      level,
      message:
        message instanceof Error
          ? message.message
          : typeof message === 'string'
            ? message
            : JSON.stringify(message),
    };
    if (context) {
      record.context = context;
    }
    if (level === 'error' && params.length > 0) {
      record.stack = params.join('\n');
    }
    const span = trace.getActiveSpan();
    if (span) {
      const { traceId, spanId } = span.spanContext();
      record.trace_id = traceId;
      record.span_id = spanId;
    }
    process.stdout.write(JSON.stringify(record) + '\n');
  }
}
