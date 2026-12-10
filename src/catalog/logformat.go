// Copyright Amazon.com, Inc. or its affiliates. All Rights Reserved.
// SPDX-License-Identifier: MIT-0

package main

import (
	"encoding/json"
	"fmt"
	"time"

	"github.com/DataDog/dd-trace-go/v2/ddtrace/tracer"
	"github.com/gin-gonic/gin"
	"go.opentelemetry.io/otel/trace"
)

// jsonLogFormatter writes the Gin access log as one JSON object per line, with the trace and span IDs of the request,
// so that Datadog links the log lines that the OpenTelemetry Collector tails from the standard output to their traces.
// The IDs come from dd-trace-go when the binary is built with Orchestrion: the spans of the OpenTelemetry API aren't
// bridged to it yet (https://github.com/DataDog/orchestrion/issues/936). Otherwise, from the OpenTelemetry API.
func jsonLogFormatter(param gin.LogFormatterParams) string {
	entry := map[string]any{
		"timestamp":   param.TimeStamp.Format(time.RFC3339Nano),
		"level":       "info",
		"message":     fmt.Sprintf("%s %s %d", param.Method, param.Path, param.StatusCode),
		"http.method": param.Method,
		"http.path":   param.Path,
		"http.status": param.StatusCode,
		"duration_ms": float64(param.Latency.Microseconds()) / 1000,
		"client_ip":   param.ClientIP,
	}
	if param.ErrorMessage != "" {
		entry["level"] = "error"
		entry["error"] = param.ErrorMessage
	}
	if param.Request != nil {
		ctx := param.Request.Context()
		if span, ok := tracer.SpanFromContext(ctx); ok {
			entry["trace_id"] = span.Context().TraceID()
			entry["span_id"] = fmt.Sprintf("%016x", span.Context().SpanID())
		} else if sc := trace.SpanContextFromContext(ctx); sc.IsValid() {
			entry["trace_id"] = sc.TraceID().String()
			entry["span_id"] = sc.SpanID().String()
		}
	}
	line, err := json.Marshal(entry)
	if err != nil {
		return fmt.Sprintf("{\"message\":%q}\n", err.Error())
	}
	return string(line) + "\n"
}
