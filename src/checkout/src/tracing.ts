import process from 'node:process';

// import { diag, DiagConsoleLogger, DiagLogLevel } from '@opentelemetry/api';

// diag.setLogger(new DiagConsoleLogger(), DiagLogLevel.DEBUG);

// The DDOT SDK for Node.js (dd-trace) sets global._ddtrace when it's loaded before the application, for example when
// the OpenTelemetry Operator injects it with the instrumentation.opentelemetry.io/inject-nodejs annotation.
// eslint-disable-next-line @typescript-eslint/no-explicit-any
const ddtrace = (global as any)._ddtrace;

// Without the DDOT SDK: the upstream OpenTelemetry SDK, as for the deployments that aren't migrated to DDOT, such as
// Docker Compose and ADOT. It's created when this module is imported, before the other modules of the application,
// because the upstream instrumentations patch the modules as soon as they're created. With the DDOT SDK, it isn't
// created at all: its instrumentations would instrument the same libraries as the DDOT SDK.
// eslint-disable-next-line @typescript-eslint/no-explicit-any
let otelSDK: any;
if (!ddtrace) {
  /* eslint-disable @typescript-eslint/no-require-imports */
  const { getNodeAutoInstrumentations } = require('@opentelemetry/auto-instrumentations-node');
  const { NodeSDK } = require('@opentelemetry/sdk-node');
  const { OTLPTraceExporter } = require('@opentelemetry/exporter-trace-otlp-http');
  const { AWSXRayIdGenerator } = require('@opentelemetry/id-generator-aws-xray');
  /* eslint-enable @typescript-eslint/no-require-imports */

  otelSDK = new NodeSDK({
    traceExporter: new OTLPTraceExporter(),
    instrumentations: [getNodeAutoInstrumentations()],
    idGenerator: new AWSXRayIdGenerator(),
  });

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

/**
 * Starts the telemetry of the application, before the NestJS factory creates the application.
 *
 * With the DDOT SDK for Node.js, registers its TracerProvider in the OpenTelemetry API, so that the spans and the
 * active span of the OpenTelemetry API, such as the ones of nestjs-otel and of the JSON logger, aren't no-ops.
 * Workaround: the DDOT SDK registers the metrics and logs APIs by itself, but not the tracing API (OTEL-3490).
 * Remove the registration once the DDOT SDK does it.
 */
export async function startTracing(): Promise<void> {
  if (ddtrace) {
    new ddtrace.TracerProvider().register();
    return;
  }
  await otelSDK.start();
}
