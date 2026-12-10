# What the DDOT migration deployed

`collect.sh` collects a snapshot of a deployment for review, from the current kubectl context. It collects:

- the workloads, pods, and ConfigMaps of the application and of the DDOT components, and their `kubectl describe` output;
- the values of each Helm release;
- the `Instrumentation` and `OpenTelemetryCollector` resources, with the effective configuration of each Collector;
- the `DatadogAgent` resource.

It never collects Secrets, removes noisy metadata, and checks that the Datadog API key appears in no file.

**No snapshot of this branch yet.** This branch is the dry run of the dd-apm skill before datadog-labs/agent-skills#249 (PR #2). Its `rancher-desktop` cluster was reset for later dry runs before `collect.sh` existed, so there's no snapshot of what it deployed. To produce one, deploy this branch as its pull request describes, then run:

```sh
out/collect.sh            # writes out/<kubectl context>/
```

For an example of the snapshot and of where to look first, see `out/` on the `ddot-skill-dry-run-5` branch (PR #5).
