import { LoggerService, LogLevel } from '@nestjs/common';
import { trace } from '@opentelemetry/api';

/**
 * Writes one JSON object per line to the standard output, with the trace and span IDs of the active span of the
 * OpenTelemetry API, so that Datadog links the log lines that the daemon OpenTelemetry Collector tails to their traces
 * (S-10 of Datadog's guide for coding agents). Selected with LOG_FORMAT=json.
 */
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
    // Nest passes the context as the last parameter, and the stack trace before it for errors
    const params = [...optionalParams];
    const context =
      params.length > 0 && typeof params[params.length - 1] === 'string'
        ? (params.pop() as string)
        : undefined;
    const record: Record<string, unknown> = {
      timestamp: new Date().toISOString(),
      level,
      message: typeof message === 'string' ? message : JSON.stringify(message),
    };
    if (context) {
      record.context = context;
    }
    if (params.length > 0) {
      record.stack = params.map((p) => String(p)).join('\n');
    }
    const spanContext = trace.getActiveSpan()?.spanContext();
    if (spanContext) {
      record.trace_id = spanContext.traceId;
      record.span_id = spanContext.spanId;
    }
    process.stdout.write(JSON.stringify(record) + '\n');
  }
}
