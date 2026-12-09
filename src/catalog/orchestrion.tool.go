// This file was created by `orchestrion pin`, and is used to ensure the
// `go.mod` file contains the necessary entries to ensure repeatable builds when
// using `orchestrion`. It is also used to set up which integrations are enabled.

//go:build tools

//go:generate go run github.com/DataDog/orchestrion pin -generate

// Note: `orchestrion pin`, which the go:generate directive above runs, adds the import of
// github.com/DataDog/dd-trace-go/orchestrion/all/v2 back: remove it again, see the comment of the imports below.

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

	// The integrations of the libraries that the catalog service uses, instead of all of them
	// (github.com/DataDog/dd-trace-go/orchestrion/all/v2): the net/http integration wraps the handler of every
	// http.Server, so with the Gin integration, each request got two http.server.request spans, which counted it
	// twice in the trace.http.server.request.hits metric. Gin creates the server spans, with the route as resource.
	_ "github.com/DataDog/dd-trace-go/contrib/database/sql/v2"    // integration
	_ "github.com/DataDog/dd-trace-go/contrib/gin-gonic/gin/v2"   // integration
	_ "github.com/DataDog/dd-trace-go/contrib/gorm.io/gorm.v1/v2" // integration
	_ "github.com/DataDog/dd-trace-go/v2/ddtrace/tracer"          // integration
	_ "github.com/DataDog/dd-trace-go/v2/orchestrion"             // integration
	_ "github.com/DataDog/dd-trace-go/v2/profiler"                // integration
)
