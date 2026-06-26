# dtrace-ai-tools-customize

A Claude Code skill distribution that gives Claude deep Dynatrace observability knowledge — one `@` import activates DQL query writing, intent routing, output enforcement, and 17 domain-specific reference skills.

[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![Upstream: dtctl](https://img.shields.io/badge/upstream-dynatrace--oss%2Fdtctl-orange)](https://github.com/dynatrace-oss/dtctl)
[![Upstream: dynatrace-for-ai](https://img.shields.io/badge/upstream-Dynatrace%2Fdynatrace--for--ai-teal)](https://github.com/Dynatrace/dynatrace-for-ai)

## Overview

`dtrace-ai-tools-customize` bundles two upstream sources into a single self-contained distribution:

- **[dtctl](https://github.com/dynatrace-oss/dtctl)** — a kubectl-style CLI for Dynatrace. Runs DQL queries, manages workflows, dashboards, notebooks, SLOs, problems, and more via the Dynatrace Platform API.
- **[dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai)** — 17 observability domain skills covering logs, services, Kubernetes, hosts, traces, problems, alerting, frontends, predictive analytics, AWS/Azure/GCP, dashboards, notebooks, JS runtime, and entity migration.

When you import `SKILL.md` into Claude Code, Claude gains:

- Accurate DQL syntax rules with a curated list of silent failure patterns and wrong field names
- Intent routing — Claude reads the right domain reference before writing any query
- Output contract enforcement — all `dtctl` output is JSON or agent-envelope, never table format
- A three-step DQL execution loop: draft with `nl2dql`, verify with `dtctl verify`, then execute
- Environment-specific overrides via `LOCAL-OVERRIDES.md` (not overwritten on update)

The `references/` directory is entirely local. After `./update.sh` runs, Claude requires no network access to use any skill.

## Features

- **Single import** — one line in `CLAUDE.md` activates the full distribution
- **17 DFA observability skills** — logs, services (RED metrics), distributed tracing, Kubernetes, hosts, problems, alerting, RUM/frontends, predictive analytics, AWS, Azure, GCP, dashboards, notebooks, JS runtime, classic entity migration
- **Embedded DQL critical rules** — 15+ common pitfalls with wrong/right examples (array literals, field naming, filter scoping, join syntax, `timeseries` constraints)
- **Intent routing table** — Claude automatically selects the correct domain reference based on query intent before writing DQL
- **Output contract** — `--agent` envelope for AI consumption; `-o json --plain` for all queries; `jq` extraction patterns
- **Self-updating** — `./update.sh` does a shallow clone of both upstream repos, syncs `references/`, and writes `.dist-manifest.json` with pinned commit SHAs
- **Customizable** — `LOCAL-OVERRIDES.md` holds environment-specific patterns (OTel namespaces, gRPC error fields, learned pitfalls) and is never touched by `update.sh`

## Prerequisites

- **[dtctl](https://github.com/dynatrace-oss/dtctl)** installed and on your `PATH`
- A configured `dtctl` context pointing at your Dynatrace environment
- **Claude Code** (`claude` CLI) with VSCode or terminal
- `git` (for `./update.sh`)
- `jq` (recommended — used in output extraction examples)

## Installation

### 1. Clone this repository

```bash
git clone https://github.com/svm253/dtrace-ai-tools-customize.git
cd dtrace-ai-tools-customize
```

### 2. Verify dtctl is installed and configured

```bash
dtctl --version
dtctl config current-context    # should print your active context name
dtctl auth status --plain       # should show token scopes without error
```

If `dtctl` is not installed, follow the [dtctl installation guide](https://github.com/dynatrace-oss/dtctl#installation).

### 3. Add SKILL.md to your project's CLAUDE.md

In the `CLAUDE.md` of any project where you want Dynatrace observability access, add:

```markdown
@/absolute/path/to/dtrace-ai-tools-customize/SKILL.md
```

For example:

```markdown
# My Project

@/Users/yourname/tools/dtrace-ai-tools-customize/SKILL.md
```

Claude Code reads this at session start and loads the full skill definition, including the intent routing table and DQL critical rules.

### 4. Optional — customize for your environment

Edit `LOCAL-OVERRIDES.md` to add environment-specific patterns:

```bash
# This file is safe to edit — update.sh never touches it
vim LOCAL-OVERRIDES.md
```

Common additions:

- Service-specific error field mappings (e.g., gRPC status codes instead of `span.is_error`)
- OTel SDK vs OneAgent metric namespace differences for your services
- Known DQL pitfalls specific to your Dynatrace tenant configuration
- Demo session initialization prompts

See the included `LOCAL-OVERRIDES.md` for a worked example with an OTel demo environment.

## Usage

Start a Claude Code session and ask Dynatrace questions naturally. The skill activates on trigger phrases such as: `DQL`, `dtctl`, `show error logs`, `error rate`, `service health`, `pod crashes`, `K8s workload`, `host CPU`, `open problems`, `root cause`, `trace analysis`, `AWS`, `Azure`, `GCP`, `dashboard`, `workflow`, and more.

### Session initialization

At the start of a Dynatrace investigation session, Claude will run:

```bash
dtctl config current-context
dtctl auth status --plain
```

### Example queries

```
Show me error rate by service for the last 2 hours
```
Claude routes to the Services skill, drafts DQL using RED metric patterns, verifies syntax, and executes with JSON output.

```
Why is the product-catalog service throwing gRPC status 5 errors?
```
Claude routes to Tracing + Problems, applies span error field rules from LOCAL-OVERRIDES, and retrieves relevant spans and Davis problem details.

```
List all open workflows and describe the one named 'auto-remediation'
```
Claude uses `dtctl get workflows --agent` and `dtctl describe workflow <id> --agent` for structured output.

### DQL execution loop

Claude follows a three-step loop for every DQL query:

```bash
# 1. Draft — natural language to DQL
dtctl exec copilot nl2dql "error rate by service last 2h" --plain

# 2. Verify — catch syntax errors before execution
dtctl verify query 'fetch spans | filter status == "ERROR" | limit 10' --fail-on-warn

# 3. Execute — always JSON
dtctl query 'fetch spans | filter status == "ERROR" | limit 100' -o json --plain
```

### Output formats

```bash
# Queries — JSON + no decorators
dtctl query "fetch logs | filter loglevel == 'ERROR' | limit 100" -o json --plain

# Resource operations — agent envelope (adds context + next-step suggestions)
dtctl get workflows --agent
dtctl describe workflow <id> --agent

# ID resolution before name-based operations
dtctl get dashboards -o json --plain | jq -r '.[] | "\(.id)  \(.name)"'
```

## Updating

Pull the latest content from both upstream repositories:

```bash
./update.sh
```

This performs a shallow clone of `dynatrace-oss/dtctl` and `Dynatrace/dynatrace-for-ai`, syncs all skill files under `references/`, and updates `.dist-manifest.json` with the new commit SHAs.

```
references/dtctl/        — dtctl CLI skill + DQL/config/troubleshooting references
references/dfa/          — 17 DFA observability domain skills
.dist-manifest.json      — pinned commit SHAs and update timestamp
```

`LOCAL-OVERRIDES.md` and `SKILL.md` are not modified by `update.sh`.

After updating, check `.dist-manifest.json` to confirm the new pins:

```bash
cat .dist-manifest.json
```

## Repository structure

```
dtrace-ai-tools-customize/
├── SKILL.md                    Main skill definition — import this into CLAUDE.md
├── LOCAL-OVERRIDES.md          Environment-specific overrides — safe to edit
├── update.sh                   Pulls latest from both upstream repos
├── .dist-manifest.json         Pinned commit SHAs and update timestamp
└── references/
    ├── dtctl/
    │   ├── SKILL.md            dtctl full command reference
    │   └── references/         DQL syntax, config management, resource schemas
    └── dfa/
        ├── dt-dql-essentials/  Field names, operators, summarization, iterative expressions
        ├── dt-obs-logs/        Log record queries, log patterns
        ├── dt-obs-services/    RED metrics, service error rates, throughput
        ├── dt-obs-tracing/     Distributed traces, span analysis
        ├── dt-obs-kubernetes/  Pods, nodes, workloads, namespaces
        ├── dt-obs-hosts/       CPU, memory, disk, network, processes
        ├── dt-obs-problems/    Davis AI problems, root cause, impact
        ├── dt-alerting/        Anomaly detectors, alert events
        ├── dt-obs-frontends/   RUM, web vitals, user sessions, mobile
        ├── dt-obs-predictive-analytics/  Forecasting, capacity saturation
        ├── dt-obs-aws/         EC2, RDS, Lambda, ECS/EKS, CloudWatch
        ├── dt-obs-azure/       VMs, AKS, SQL Database, App Service
        ├── dt-obs-gcp/         Compute, GKE, Cloud Run, Pub/Sub
        ├── dt-app-dashboards/  Dashboard tiles, DQL tiles, visualization
        ├── dt-app-notebooks/   Analytics notebooks, markdown cells
        ├── dt-js-runtime/      JS functions, DT apps, server-side runtime
        └── dt-migration/       Classic entity migration, dt.entity.* deprecation
```

## Skill contents summary

`SKILL.md` contains five sections that Claude processes on activation:

| Section | What it provides |
|---|---|
| Step 0 — Session Init | Commands to establish context and auth before any query |
| Step 1 — Intent Routing | Table mapping 18 user intent categories to domain SKILL.md files |
| Step 2 — Output Contract | Rules for JSON/agent-envelope output; `jq` extraction patterns |
| Step 3 — DQL Execution Loop | Draft → verify → execute sequence with file-based query support |
| DQL Critical Rules | 15+ wrong/right syntax pitfalls; essential query patterns for logs, metrics, spans |

## Using with Claude Code

```bash
# Start Claude Code in your project — reads CLAUDE.md (and SKILL.md via @-import) automatically
claude
```

Trigger phrases that activate this skill: `query Dynatrace`, `DQL`, `dtctl`, `show error logs`, `error rate`, `latency`, `service health`, `pod crashes`, `K8s workload`, `host CPU`, `memory usage`, `SLO status`, `open problems`, `root cause`, `trace analysis`, `log patterns`, `dashboard`, `notebook`, `workflow`, `alert`, `anomaly detector`, `web vitals`, `RUM`, `AWS`, `Azure`, `GCP`, `CloudWatch`, `Lambda`, `AKS`, `GKE`, `predictive analytics`, `JS function`, `DT app`, `migrate classic entity`, `smartscape`.

## Upstream sources

| Source | Repository | What is included |
|---|---|---|
| dtctl | [dynatrace-oss/dtctl](https://github.com/dynatrace-oss/dtctl) | `skills/dtctl/` — command skill + all references |
| dynatrace-for-ai | [Dynatrace/dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai) | 17 skills from `skills/` |

This distribution does not modify upstream content. `update.sh` copies files verbatim and records the commit SHA of each source. Customizations live exclusively in `SKILL.md` (the distribution wrapper) and `LOCAL-OVERRIDES.md`.

## Contributing

Contributions are welcome. The most useful contributions are:

- Additional DQL pitfall entries in the Critical Rules section of `SKILL.md`
- Additional intent routing rows for edge-case query types
- Improvements to `update.sh` (error handling, partial-update resilience)
- Fixes to `LOCAL-OVERRIDES.md` examples

For domain skill content improvements (the 17 DFA skills or dtctl CLI knowledge), please contribute to the upstream repositories directly:
- [dynatrace-oss/dtctl](https://github.com/dynatrace-oss/dtctl)
- [Dynatrace/dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai)

To submit a change:

1. Fork this repository
2. Create a branch: `git checkout -b fix/dql-pitfall-description`
3. Make your changes
4. Open a pull request with a clear description of the problem and fix

## License

Apache-2.0 — see [LICENSE](LICENSE).

The upstream sources ([dynatrace-oss/dtctl](https://github.com/dynatrace-oss/dtctl) and [Dynatrace/dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai)) are also Apache-2.0 licensed. Files in `references/` are copies of upstream content under their respective original licenses.
