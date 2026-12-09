import { getNodeAutoInstrumentations } from '@opentelemetry/auto-instrumentations-node';
import { NodeSDK } from '@opentelemetry/sdk-node';
import { OTLPTraceExporter } from '@opentelemetry/exporter-trace-otlp-http';
import { AWSXRayIdGenerator } from '@opentelemetry/id-generator-aws-xray';
import process from 'node:process';

// import { diag, DiagConsoleLogger, DiagLogLevel } from '@opentelemetry/api';

// diag.setLogger(new DiagConsoleLogger(), DiagLogLevel.DEBUG);

/**
 * Starts the upstream OpenTelemetry SDK for Node.js, unless a DDOT SDK for Node.js is loaded, for example injected
 * by the OpenTelemetry Operator with `NODE_OPTIONS=--require ...`. The DDOT SDK sets `global._ddtrace` when it loads,
 * before this module runs. The SDK and the instrumentations are only created when the upstream SDK starts: the
 * instrumentations patch the modules as soon as they're created, and would duplicate the DDOT SDK's spans.
 */
export function startTracing(): void {
  if ((globalThis as { _ddtrace?: unknown })._ddtrace) {
    console.log('DDOT SDK for Node.js loaded: the upstream OpenTelemetry SDK stays off');
    return;
  }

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
