import { getNodeAutoInstrumentations } from '@opentelemetry/auto-instrumentations-node';
import { NodeSDK } from '@opentelemetry/sdk-node';
import { OTLPTraceExporter } from '@opentelemetry/exporter-trace-otlp-http';
import { AWSXRayIdGenerator } from '@opentelemetry/id-generator-aws-xray';
import process from 'node:process';

// import { diag, DiagConsoleLogger, DiagLogLevel } from '@opentelemetry/api';

// diag.setLogger(new DiagConsoleLogger(), DiagLogLevel.DEBUG);

// The DDOT SDK for Node.js (dd-trace), when the OpenTelemetry Operator injected it: it loads before the application
// and sets global._ddtrace.
// eslint-disable-next-line @typescript-eslint/no-explicit-any
const ddtrace = (globalThis as any)._ddtrace;

let otelSDK: NodeSDK | undefined;

if (ddtrace) {
  // The DDOT SDK registers the OpenTelemetry metrics and logs APIs, but not the tracing API: register its
  // TracerProvider, so that the spans of nestjs-otel and the active span read by the logger aren't no-ops.
  // Workaround: remove this registration once the DDOT SDK registers its TracerProvider itself (OTEL-3490).
  new ddtrace.TracerProvider().register();
} else {
  // Without a DDOT SDK, for example with Docker Compose or the ADOT Instrumentation of the EKS deployment: the
  // upstream OpenTelemetry SDK. Its instrumentations are only created here, because they patch the modules as soon
  // as they're created, and would duplicate the spans of the DDOT SDK.
  const sdk = new NodeSDK({
    traceExporter: new OTLPTraceExporter(),
    instrumentations: [getNodeAutoInstrumentations()],
    idGenerator: new AWSXRayIdGenerator(),
  });
  otelSDK = sdk;

  // You can also use the shutdown method to gracefully shut down the SDK before process shutdown
  // or on some operating system signal.
  process.on('SIGTERM', () => {
    sdk
      .shutdown()
      .then(
        () => console.log('SDK shut down successfully'),
        (err) => console.log('Error shutting down SDK', err),
      )
      .finally(() => process.exit(0));
  });
}

export async function startTracing(): Promise<void> {
  await otelSDK?.start();
}
