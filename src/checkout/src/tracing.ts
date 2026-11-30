import { getNodeAutoInstrumentations } from '@opentelemetry/auto-instrumentations-node';
import { NodeSDK } from '@opentelemetry/sdk-node';
import { OTLPTraceExporter } from '@opentelemetry/exporter-trace-otlp-http';
import { AWSXRayIdGenerator } from '@opentelemetry/id-generator-aws-xray';
import process from 'node:process';

// import { diag, DiagConsoleLogger, DiagLogLevel } from '@opentelemetry/api';

// diag.setLogger(new DiagConsoleLogger(), DiagLogLevel.DEBUG);

// The DDOT SDK for Node.js (dd-trace) sets global._ddtrace when it's loaded before the application, for example by
// the OpenTelemetry Operator with NODE_OPTIONS=--require (the inject-nodejs annotation). It then instruments the
// application and implements the OpenTelemetry API: don't create the OpenTelemetry SDK of the application, so that
// only one SDK instruments the same libraries. The instrumentations patch the modules as soon as they're created,
// so the check also covers them.
const ddTrace = (
  globalThis as { _ddtrace?: { TracerProvider: new () => { register(): void } } }
)._ddtrace;
const ddTraceLoaded = Boolean(ddTrace);

// The DDOT SDK for Node.js registers the OpenTelemetry metrics and logs APIs by itself, but not the tracing API: the
// application registers its TracerProvider, so that the spans and the active span of the OpenTelemetry API, such as
// the ones of nestjs-otel and of the JSON logger, are the ones of the DDOT SDK.
// https://docs.datadoghq.com/opentelemetry/instrument/dd_sdks/api_support/
// Workaround: remove this registration once the DDOT SDK for Node.js registers its TracerProvider automatically
// (https://datadoghq.atlassian.net/browse/OTEL-3490).
ddTrace && new ddTrace.TracerProvider().register();

const otelSDK = ddTraceLoaded
  ? undefined
  : new NodeSDK({
      traceExporter: new OTLPTraceExporter(),
      instrumentations: [getNodeAutoInstrumentations()],
      idGenerator: new AWSXRayIdGenerator(),
    });

export default otelSDK;

// You can also use the shutdown method to gracefully shut down the SDK before process shutdown
// or on some operating system signal.
if (otelSDK) {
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
