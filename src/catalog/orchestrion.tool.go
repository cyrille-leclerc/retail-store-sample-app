// This file was created by `orchestrion pin`, and is used to ensure the
// `go.mod` file contains the necessary entries to ensure repeatable builds when
// using `orchestrion`. It is also used to set up which integrations are enabled.

//go:build tools

//go:generate go run github.com/DataDog/orchestrion pin -generate -validate

package tools

// Imports in this file determine which tracer integrations are enabled in
// orchestrion. New integrations can be automatically discovered by running
// `orchestrion pin` again. You can also manually add new imports here to
// enable additional integrations. When doing so, you can run `orchestrion pin`
// to make sure manually added integrations are valid (i.e, the imported package
// includes a valid `orchestrion.yml` file).
import (
	// Ensures `orchestrion` is present in `go.mod` so that builds are repeatable.
	// Do not remove.
	_ "github.com/DataDog/orchestrion" // integration

	// Only the integrations that catalog uses. Not all/v2, and not net/http: with Gin, the net/http integration would
	// create a second server span for each request (O-06 of Datadog's guide for coding agents). Add net/http back for
	// the OpenSearch client spans, which catalog only uses with RETAIL_CATALOG_SEARCH_ENABLED=true. Don't run
	// `orchestrion pin` again: it adds orchestrion/all/v2 back.
	_ "github.com/DataDog/dd-trace-go/contrib/database/sql/v2"    // integration
	_ "github.com/DataDog/dd-trace-go/contrib/gin-gonic/gin/v2"   // integration
	_ "github.com/DataDog/dd-trace-go/contrib/gorm.io/gorm.v1/v2" // integration
	_ "github.com/DataDog/dd-trace-go/v2/ddtrace/tracer"          // integration
	_ "github.com/DataDog/dd-trace-go/v2/orchestrion"             // integration
)
