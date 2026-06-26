---
name: dtctl-dfa-optimize
description: >-
  Optimized Dynatrace querying from Claude in VSCode. Self-contained distribution that
  bundles dtctl CLI knowledge and all Dynatrace-for-AI observability skills. Use this
  skill whenever working with Dynatrace — it handles intent routing, enforces JSON output,
  runs the DQL validation loop, and provides deep-dive references for every domain.
  Trigger: "query Dynatrace", "DQL", "dtctl", "show error logs", "error rate", "latency",
  "service health", "pod crashes", "K8s workload", "host CPU", "memory usage", "SLO status",
  "open problems", "root cause", "trace analysis", "log patterns", "dashboard", "notebook",
  "workflow", "alert", "anomaly detector", "web vitals", "RUM", "AWS", "Azure", "GCP",
  "CloudWatch", "Lambda", "AKS", "GKE", "predictive analytics", "forecast capacity",
  "JS function", "DT app", "migrate classic entity", "smartscape".
  Do NOT use for non-Dynatrace questions or general coding questions.
license: Apache-2.0
---

<!-- Distribution: dtctl@f6d87901 + dynatrace-for-ai@9b399fac — updated 2026-06-21 -->
<!-- To refresh: run ./update.sh from this directory -->

# Dynatrace Optimized Query Skill (dtctl + DFA Distribution)

This is a **self-contained distribution** that bundles:
- [`dtctl`](https://github.com/dynatrace-oss/dtctl) — the kubectl-style Dynatrace CLI
- [`dynatrace-for-ai`](https://github.com/Dynatrace/dynatrace-for-ai) — all 17 observability knowledge skills

No other skills need to be installed. Run `./update.sh` to pull the latest from both upstream repos.

---

## Step 0 — Session Initialization

Run at the start of every Dynatrace session:

```bash
# Establish context and permissions
dtctl config current-context
dtctl auth status --plain
```

> Do NOT use `dtctl auth whoami` to verify connectivity — it requires OAuth/JWT with
> `app-engine:apps:run` scope and returns a spurious 403 on API tokens even when
> read access works. Use your first real query to confirm connectivity.

**Also read**: [LOCAL-OVERRIDES.md](LOCAL-OVERRIDES.md) — environment-specific pitfalls, OTel vs OneAgent metric namespaces, and learned DQL patterns not in the upstream distribution. Load this before writing any query.

---

## Step 1 — Intent Routing

Before writing any query or command, identify the domain and load the matching deep-dive reference.

| User intent | Domain | Deep-dive reference |
|---|---|---|
| Logs, errors, log patterns, log search | Logs | [references/dfa/dt-obs-logs/SKILL.md](references/dfa/dt-obs-logs/SKILL.md) |
| Service latency, error rate, throughput, RED metrics | Services | [references/dfa/dt-obs-services/SKILL.md](references/dfa/dt-obs-services/SKILL.md) |
| Distributed traces, spans, dependencies | Tracing | [references/dfa/dt-obs-tracing/SKILL.md](references/dfa/dt-obs-tracing/SKILL.md) |
| K8s pods, nodes, workloads, namespaces, deployments | Kubernetes | [references/dfa/dt-obs-kubernetes/SKILL.md](references/dfa/dt-obs-kubernetes/SKILL.md) |
| Host CPU, memory, disk, network, processes | Hosts | [references/dfa/dt-obs-hosts/SKILL.md](references/dfa/dt-obs-hosts/SKILL.md) |
| Open problems, root cause, Davis AI, impact | Problems | [references/dfa/dt-obs-problems/SKILL.md](references/dfa/dt-obs-problems/SKILL.md) |
| Anomaly detectors, alert events, notifications | Alerting | [references/dfa/dt-alerting/SKILL.md](references/dfa/dt-alerting/SKILL.md) |
| Web vitals, RUM, user sessions, frontend errors, mobile | Frontends | [references/dfa/dt-obs-frontends/SKILL.md](references/dfa/dt-obs-frontends/SKILL.md) |
| Forecasting, capacity saturation, trend detection | Predictive | [references/dfa/dt-obs-predictive-analytics/SKILL.md](references/dfa/dt-obs-predictive-analytics/SKILL.md) |
| AWS EC2, RDS, Lambda, ECS/EKS, CloudWatch | AWS | [references/dfa/dt-obs-aws/SKILL.md](references/dfa/dt-obs-aws/SKILL.md) |
| Azure VMs, AKS, SQL Database, App Service | Azure | [references/dfa/dt-obs-azure/SKILL.md](references/dfa/dt-obs-azure/SKILL.md) |
| GCP Compute, GKE, Cloud Run, Pub/Sub | GCP | [references/dfa/dt-obs-gcp/SKILL.md](references/dfa/dt-obs-gcp/SKILL.md) |
| Dashboards, tiles, visualizations, DQL tiles | Dashboards | [references/dfa/dt-app-dashboards/SKILL.md](references/dfa/dt-app-dashboards/SKILL.md) |
| Notebooks, analytics sections, markdown cells | Notebooks | [references/dfa/dt-app-notebooks/SKILL.md](references/dfa/dt-app-notebooks/SKILL.md) |
| JS functions, DT apps, server-side runtime | JS Runtime | [references/dfa/dt-js-runtime/SKILL.md](references/dfa/dt-js-runtime/SKILL.md) |
| Migrate classic entities, dt.entity.* deprecation | Migration | [references/dfa/dt-migration/SKILL.md](references/dfa/dt-migration/SKILL.md) |
| Any DQL query write, fix, or validate | DQL syntax | [references/dfa/dt-dql-essentials/SKILL.md](references/dfa/dt-dql-essentials/SKILL.md) |
| dtctl commands, auth, contexts, resources | CLI | [references/dtctl/SKILL.md](references/dtctl/SKILL.md) |

**DQL writing rule**: For any query you write (regardless of domain), also consult:
- [references/dfa/dt-dql-essentials/references/semantic-dictionary.md](references/dfa/dt-dql-essentials/references/semantic-dictionary.md) — field names and namespaces
- [references/dtctl/references/DQL-reference.md](references/dtctl/references/DQL-reference.md) — syntax templates

---

## Step 2 — Output Contract (Non-Negotiable)

**All dtctl output must be JSON or agent-envelope. Never use table output.**

```bash
# Queries — always JSON + plain
dtctl query "fetch logs | filter loglevel == 'ERROR' | limit 100" -o json --plain

# Resource listing — always JSON + plain
dtctl get workflows -o json --plain
dtctl get problems -o json --plain
dtctl get dashboards -o json --plain

# Preferred for resource ops: agent envelope (adds context + suggestions)
dtctl get workflows --agent
dtctl describe workflow <id> --agent

# Timeseries — chart is acceptable when user is browsing visually
dtctl query "timeseries avg(dt.host.cpu.usage)" -o chart --plain

# Parse JSON results with jq for targeted extraction
dtctl get workflows -o json --plain | jq '.[] | {id, name, owner}'
dtctl get problems -o json --plain | jq '.[] | {id: .problemId, title, status, rootCauseEntity}'
```

The `--agent` envelope provides structured metadata:

```json
{
  "ok": true,
  "result": [ ... ],
  "context": {
    "verb": "get", "resource": "workflow",
    "total": 5, "has_more": false,
    "suggestions": ["Run 'dtctl describe workflow <id>' for details"]
  }
}
```

---

## Step 3 — DQL Execution Loop

For every DQL query, follow this three-step sequence:

```bash
# 1. Draft — use nl2dql copilot for first draft if starting from natural language
dtctl exec copilot nl2dql "error rate by service last 2h" --plain

# 2. Verify — catch syntax errors and warnings before spending quota
dtctl verify query 'fetch logs | filter loglevel == "ERROR" | limit 10' --fail-on-warn

# 3. Execute — always with JSON output
dtctl query 'fetch logs | filter loglevel == "ERROR" | limit 100' -o json --plain
```

For file-based queries with variables:

```bash
dtctl query -f query.dql --set host=h-123 --set timerange=2h -o json --plain
```

---

## DQL Critical Rules (Embedded)

These are the most common causes of silent failures and wrong results. Apply them before executing any query.

### Data Sources

```dql
fetch logs, from:now()-1h           -- log records
fetch events                         -- system events
fetch bizevents                      -- business events
fetch spans                          -- trace spans
fetch security.events                -- security/vulnerability events
smartscapeNodes HOST                 -- hosts (preferred over dt.entity.host)
smartscapeNodes SERVICE              -- services (preferred over dt.entity.service)
smartscapeNodes PROCESS              -- processes
timeseries avg(dt.host.cpu.usage)   -- metrics (NOT fetch metrics)
```

### Syntax Pitfalls

| Wrong | Right | Issue |
|---|---|---|
| `filter field in ["a", "b"]` | `filter in(field, {"a", "b"})` | `[]` wraps sub-queries; use `{}` for static array literals |
| `by: severity, status` | `by: {severity, status}` | Multi-field `by:` requires curly braces |
| `contains(toLowercase(field), "err")` | `contains(field, "err", false)` | Use the built-in `caseSensitive` param; no `toLowercase()` |
| `filter name == "*serv*"` | `filter matchesValue(name, "*serv*")` | `==` does not support wildcards |
| `matchesValue(field, "prod")` (substring intent) | `contains(field, "prod")` | Without wildcards, `matchesValue` is exact match |
| `toLowercase(field)` | `lower(field)` | The function is `lower()` |
| `arrayAvg(field[])` | `arrayAvg(field)` | Never mix element-wise `[]` with aggregate array functions |
| `filter host = "A"` | `filter host == "A"` | DQL uses `==` for equality, `=` is assignment |
| `fetch logs, from: toTimestamp('2026-01-01')` | `fetch logs, from: -24h` | `from:` takes duration literals; use `timeframe:` for absolute ISO 8601 |
| `filter log.level == "ERROR"` | `filter loglevel == "ERROR"` | Log severity field is `loglevel` (no dot) |
| `sort count() desc` | `` sort `count()` desc `` | Fields with parens must be backtick-quoted |
| `length(field)` | `stringLength(field)` | No `length()` function in DQL |
| `metrics dt.host.cpu.usage` | `timeseries avg(dt.host.cpu.usage)` | `metrics` = metadata; use `timeseries` for values |
| `by: {dt.entity.host}` | `by: {dt.smartscape.host}` | `dt.entity.*` is deprecated; use `dt.smartscape.*` |
| `substring(field, 0, 200)` | `substring(field, from: 0, to: 200)` | `from:` and `to:` are named params |
| `join on: {left.a.b == right.a.b}` | `` join on: {left[`a.b`] == right[`a.b`]} `` | Dotted field names in join conditions need bracket+backtick notation |
| `timeseries` with `percentile`/`median` — empty results | Add `rollup: avg` | These functions require `rollup:` on gauge/count metrics |
| `data record(key: "val")` | `data record(key = "val")` | `record()` uses `=` for named fields, not `:` |

### Essential Patterns

```dql
-- Filter logs by severity
fetch logs, from:now()-1h
| filter loglevel == "ERROR"
| fields timestamp, content, loglevel
| sort timestamp desc
| limit 100

-- Count by dimension
fetch logs, from:now()-2h
| summarize cnt = count(), by:{loglevel}
| sort cnt desc

-- Error rate timeseries
fetch spans, from:now()-1h
| makeTimeseries
    total = count(),
    errors = countIf(status == "ERROR"),
    by:{dt.entity.service}
| fieldsAdd error_rate = errors / total * 100

-- Service RED metrics
timeseries
    req = avg(dt.service.request.count),
    err = avg(dt.service.error.count),
    lat = avg(dt.service.response.time),
    by:{dt.smartscape.service}

-- Host CPU
timeseries avg(dt.host.cpu.usage), by:{dt.smartscape.host}

-- K8s pod restarts
fetch events, from:now()-1h
| filter event.type == "KUBERNETES_POD_RESTART_HIGH"
| summarize restarts = count(), by:{k8s.pod.name, k8s.namespace.name}
| sort restarts desc
```

---

## dtctl Quick Reference

### Available Resources

| Resource | Aliases | Common ops |
|---|---|---|
| workflow | wf | get, describe, exec, logs, history |
| dashboard | dash | get, describe, apply, share |
| notebook | nb | get, describe, apply, share |
| slo | — | get, describe, evaluate |
| bucket | bkt | get, describe, create, delete |
| settings | setting | get, describe, create, update, delete |
| problem | — | get, describe |
| segment | — | get, describe, apply |
| workflow-execution | wfe | get, describe, logs |
| copilot-skill | copilot-skills | get, exec |
| function | fn | get, exec |
| analyzer | analyzers | get, exec |

### Key Flags

```bash
--agent          # Structured JSON envelope (preferred for AI consumption)
-o json --plain  # Raw JSON, no colors or prompts
--mine           # Filter to resources you own
--watch          # Real-time updates
--fail-on-warn   # Treat DQL warnings as errors (use with verify)
```

### Permission Check Before Destructive Ops

```bash
dtctl auth can-i create workflows
dtctl auth can-i delete dashboards
dtctl config describe-context $(dtctl config current-context) --plain
```

### ID Resolution (avoid name ambiguity)

```bash
dtctl get workflows -o json --plain | jq -r '.[] | "\(.id)  \(.name)"'
dtctl get dashboards -o json --plain | jq -r '.[] | "\(.id)  \(.name)"'
```

---

## Deep-Dive Reference Index

All content is local — no network required after `./update.sh`.

### DQL Language

| Topic | File |
|---|---|
| Field names, namespaces, stability levels | [references/dfa/dt-dql-essentials/references/semantic-dictionary.md](references/dfa/dt-dql-essentials/references/semantic-dictionary.md) |
| Query optimization (filter early, time ranges) | [references/dfa/dt-dql-essentials/references/optimization.md](references/dfa/dt-dql-essentials/references/optimization.md) |
| Smartscape topology navigation | [references/dfa/dt-dql-essentials/references/smartscape-topology-navigation.md](references/dfa/dt-dql-essentials/references/smartscape-topology-navigation.md) |
| `summarize` and `makeTimeseries` patterns | [references/dfa/dt-dql-essentials/references/summarization.md](references/dfa/dt-dql-essentials/references/summarization.md) |
| Array and iterative expressions | [references/dfa/dt-dql-essentials/references/iterative-expressions.md](references/dfa/dt-dql-essentials/references/iterative-expressions.md) |
| Conditional logic, `coalesce`, string/date helpers | [references/dfa/dt-dql-essentials/references/useful-expressions.md](references/dfa/dt-dql-essentials/references/useful-expressions.md) |
| `in` operator, time alignment units | [references/dfa/dt-dql-essentials/references/operators.md](references/dfa/dt-dql-essentials/references/operators.md) |
| Full DQL syntax and templates | [references/dtctl/references/DQL-reference.md](references/dtctl/references/DQL-reference.md) |

### dtctl CLI

| Topic | File |
|---|---|
| Full command reference | [references/dtctl/SKILL.md](references/dtctl/SKILL.md) |
| Multi-environment / context management | [references/dtctl/references/config-management.md](references/dtctl/references/config-management.md) |
| Troubleshooting / installation | [references/dtctl/references/troubleshooting.md](references/dtctl/references/troubleshooting.md) |
| Dashboard YAML schema | [references/dtctl/references/resources/dashboards.md](references/dtctl/references/resources/dashboards.md) |
| Notebook YAML schema | [references/dtctl/references/resources/notebooks.md](references/dtctl/references/resources/notebooks.md) |
| Extensions | [references/dtctl/references/resources/extensions.md](references/dtctl/references/resources/extensions.md) |

### Observability Domains

| Domain | SKILL.md | References |
|---|---|---|
| Logs | [dt-obs-logs](references/dfa/dt-obs-logs/SKILL.md) | — |
| Services (RED) | [dt-obs-services](references/dfa/dt-obs-services/SKILL.md) | [references/](references/dfa/dt-obs-services/references/) |
| Distributed Tracing | [dt-obs-tracing](references/dfa/dt-obs-tracing/SKILL.md) | [references/](references/dfa/dt-obs-tracing/references/) |
| Kubernetes | [dt-obs-kubernetes](references/dfa/dt-obs-kubernetes/SKILL.md) | [references/](references/dfa/dt-obs-kubernetes/references/) |
| Hosts & Infrastructure | [dt-obs-hosts](references/dfa/dt-obs-hosts/SKILL.md) | [references/](references/dfa/dt-obs-hosts/references/) |
| Problems & Root Cause | [dt-obs-problems](references/dfa/dt-obs-problems/SKILL.md) | [references/](references/dfa/dt-obs-problems/references/) |
| Alerting & Anomaly Detectors | [dt-alerting](references/dfa/dt-alerting/SKILL.md) | [references/](references/dfa/dt-alerting/references/) |
| Frontend / RUM / Web Vitals | [dt-obs-frontends](references/dfa/dt-obs-frontends/SKILL.md) | [references/](references/dfa/dt-obs-frontends/references/) |
| Predictive Analytics | [dt-obs-predictive-analytics](references/dfa/dt-obs-predictive-analytics/SKILL.md) | [references/](references/dfa/dt-obs-predictive-analytics/references/) |
| AWS | [dt-obs-aws](references/dfa/dt-obs-aws/SKILL.md) | [references/](references/dfa/dt-obs-aws/references/) |
| Azure | [dt-obs-azure](references/dfa/dt-obs-azure/SKILL.md) | [references/](references/dfa/dt-obs-azure/references/) |
| GCP | [dt-obs-gcp](references/dfa/dt-obs-gcp/SKILL.md) | [references/](references/dfa/dt-obs-gcp/references/) |
| Dashboards | [dt-app-dashboards](references/dfa/dt-app-dashboards/SKILL.md) | [references/](references/dfa/dt-app-dashboards/references/) |
| Notebooks | [dt-app-notebooks](references/dfa/dt-app-notebooks/SKILL.md) | [references/](references/dfa/dt-app-notebooks/references/) |
| JS Runtime / DT Apps | [dt-js-runtime](references/dfa/dt-js-runtime/SKILL.md) | [references/](references/dfa/dt-js-runtime/references/) |
| Classic Entity Migration | [dt-migration](references/dfa/dt-migration/SKILL.md) | [references/](references/dfa/dt-migration/references/) |

---

## Updating This Distribution

```bash
# Pull latest from both upstream repos
cd /path/to/dtrace-ai-tools-customize
./update.sh
```

This refreshes all files in `references/` and updates `.dist-manifest.json` with the new commit SHAs. The distribution header comment in this `SKILL.md` should be updated manually after a major update.

**Current pins** (from `.dist-manifest.json`):
- `dtctl` @ `f6d87901`
- `dynatrace-for-ai` @ `9b399fac`
- Last updated: `2026-06-21T00:05:24Z`
