// Package telemetry selects the OpenTelemetry SDK of the catalog service, and writes the access log.
package telemetry

import (
	"encoding/json"
	"fmt"
	"os"
	"time"

	"github.com/DataDog/dd-trace-go/v2/ddtrace/tracer"
	"github.com/gin-gonic/gin"
	"go.opentelemetry.io/otel/trace"
)

// DDOTEnabled tells whether the DDOT SDK for Go, which Orchestrion compiles into the binary, instruments the service.
// The OpenTelemetry Operator injects DD_TRACE_OTEL_ENABLED=true with the DDOT Instrumentation and the inject-sdk
// annotation. Otherwise, as in Docker Compose or with ADOT, the service keeps the upstream OpenTelemetry SDK, and its
// otelgin and gorm instrumentations: with the DDOT SDK, they would instrument the same libraries a second time.
func DDOTEnabled() bool {
	return os.Getenv("DD_TRACE_OTEL_ENABLED") == "true"
}

// StopDDOTUnlessEnabled stops the DDOT SDK for Go that Orchestrion starts at the beginning of main, when the
// deployment doesn't select it, so that the deployments on the upstream OpenTelemetry SDK, such as Docker Compose,
// don't also run the DDOT SDK, which would send to a Datadog Agent that doesn't exist.
func StopDDOTUnlessEnabled() {
	if !DDOTEnabled() {
		tracer.Stop()
	}
}

// JSONLogFormatter writes the access log of Gin as one JSON object per line, with the trace and span IDs of the
// request, so that Datadog links the log lines that the daemon OpenTelemetry Collector tails to their traces (S-10 of
// Datadog's guide for coding agents). It reads them from the DDOT SDK for Go, whose spans Orchestrion creates and
// doesn't bridge to the OpenTelemetry API yet (orchestrion#936), and otherwise from the OpenTelemetry API.
func JSONLogFormatter(param gin.LogFormatterParams) string {
	record := map[string]any{
		"timestamp":   param.TimeStamp.UTC().Format(time.RFC3339Nano),
		"level":       "info",
		"message":     fmt.Sprintf("%s %s %d %s", param.Method, param.Path, param.StatusCode, param.Latency),
		"http.method": param.Method,
		"http.path":   param.Path,
		"http.status": param.StatusCode,
		"duration_ms": float64(param.Latency.Microseconds()) / 1000,
		"client_ip":   param.ClientIP,
	}
	if param.StatusCode >= 500 {
		record["level"] = "error"
	}
	if param.ErrorMessage != "" {
		record["error"] = param.ErrorMessage
	}
	if param.Request != nil {
		ctx := param.Request.Context()
		if span, ok := tracer.SpanFromContext(ctx); ok && span != nil {
			record["trace_id"] = span.Context().TraceID()
			record["span_id"] = fmt.Sprintf("%016x", span.Context().SpanID())
		} else if sc := trace.SpanContextFromContext(ctx); sc.IsValid() {
			record["trace_id"] = sc.TraceID().String()
			record["span_id"] = sc.SpanID().String()
		}
	}
	line, err := json.Marshal(record)
	if err != nil {
		return fmt.Sprintf("%v\n", record)
	}
	return string(line) + "\n"
}
