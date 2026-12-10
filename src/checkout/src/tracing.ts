import process from 'node:process';

// The DDOT SDK for Node.js, which the OpenTelemetry Operator injects with the
// instrumentation.opentelemetry.io/inject-nodejs annotation, loads before the application and sets global._ddtrace.
// eslint-disable-next-line @typescript-eslint/no-explicit-any
const ddtrace = (global as any)._ddtrace;

export function startTracing(): void {
  if (ddtrace) {
    // Workaround: the DDOT SDK for Node.js doesn't register the TracerProvider of the OpenTelemetry API by itself,
    // so the spans of nestjs-otel and trace.getActiveSpan(), which the JSON logs read their trace IDs from, would be
    // no-ops. Remove this registration once the SDK does it (OTEL-3490).
    new ddtrace.TracerProvider().register();
    return;
  }

  // Without a DDOT SDK, for example with Docker Compose, start the upstream OpenTelemetry SDK. The instrumentations
  // patch the modules as soon as they're created, so create them only here, never next to a DDOT SDK.
  /* eslint-disable @typescript-eslint/no-require-imports */
  const {
    getNodeAutoInstrumentations,
  } = require('@opentelemetry/auto-instrumentations-node');
  const { NodeSDK } = require('@opentelemetry/sdk-node');
  const {
    OTLPTraceExporter,
  } = require('@opentelemetry/exporter-trace-otlp-http');
  const {
    AWSXRayIdGenerator,
  } = require('@opentelemetry/id-generator-aws-xray');
  /* eslint-enable @typescript-eslint/no-require-imports */

  // import { diag, DiagConsoleLogger, DiagLogLevel } from '@opentelemetry/api';
  // diag.setLogger(new DiagConsoleLogger(), DiagLogLevel.DEBUG);

  const otelSDK = new NodeSDK({
    traceExporter: new OTLPTraceExporter(),
    instrumentations: [getNodeAutoInstrumentations()],
    idGenerator: new AWSXRayIdGenerator(),
  });

  otelSDK.start();

  // You can also use the shutdown method to gracefully shut down the SDK before process shutdown
  // or on some operating system signal.
  process.on('SIGTERM', () => {
    otelSDK
      .shutdown()
      .then(
        () => console.log('SDK shut down successfully'),
        (err) => console.log('Error shutting down SDK', err),
      )
      .finally(() => process.exit(0));
  });
}
