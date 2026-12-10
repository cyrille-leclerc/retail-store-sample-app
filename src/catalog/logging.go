package main

import (
	"encoding/json"
	"fmt"
	"time"

	"github.com/DataDog/dd-trace-go/v2/ddtrace/tracer"
	"github.com/DataDog/orchestrion/runtime/built"
	"github.com/gin-gonic/gin"
	"go.opentelemetry.io/otel/trace"
)

// jsonLogFormatter writes the access log of gin as one JSON object per line, with the trace and span IDs of the
// request, so that the log lines that the OpenTelemetry Collector tails from the standard output are linked to their
// traces. Selected with RETAIL_CATALOG_LOG_FORMAT=json.
func jsonLogFormatter(param gin.LogFormatterParams) string {
	record := map[string]any{
		"timestamp":   param.TimeStamp.UTC().Format(time.RFC3339Nano),
		"level":       "info",
		"message":     fmt.Sprintf("%s %s %d", param.Method, param.Path, param.StatusCode),
		"http.method": param.Method,
		"http.path":   param.Path,
		"http.status": param.StatusCode,
		"duration_ms": float64(param.Latency.Microseconds()) / 1000,
		"client_ip":   param.ClientIP,
	}
	if param.ErrorMessage != "" {
		record["level"] = "error"
		record["error"] = param.ErrorMessage
	}
	if param.Request != nil {
		ctx := param.Request.Context()
		if built.WithOrchestrion {
			// The OpenTelemetry API isn't bridged to the DDOT SDK for Go compiled with Orchestrion
			// (DataDog/orchestrion#936, fixed after v1.15.0): read the IDs from dd-trace-go
			if span, ok := tracer.SpanFromContext(ctx); ok {
				record["trace_id"] = span.Context().TraceID()
				record["span_id"] = fmt.Sprintf("%016x", span.Context().SpanID())
			}
		} else if sc := trace.SpanContextFromContext(ctx); sc.IsValid() {
			record["trace_id"] = sc.TraceID().String()
			record["span_id"] = sc.SpanID().String()
		}
	}
	line, err := json.Marshal(record)
	if err != nil {
		return fmt.Sprintf("{\"message\":%q}\n", err.Error())
	}
	return string(line) + "\n"
}
