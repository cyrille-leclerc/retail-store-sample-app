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
const ddTraceLoaded = Boolean((globalThis as { _ddtrace?: unknown })._ddtrace);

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
