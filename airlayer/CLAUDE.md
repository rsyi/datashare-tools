# airlayer project

This project uses [airlayer](https://github.com/oxy-hq/airlayer) as its semantic layer.

## Structure

```
config.yml          Database connection configuration
views/              .view.yml semantic layer definitions
motifs/             .motif.yml custom analytical patterns (optional)
queries/            .query.yml saved queries (optional)
```

## Sub-agents

This project has two Claude Code sub-agents (in `.claude/agents/`):

- **`analyst`** — Answers data questions by querying through the semantic layer. Has read-only tools (Read, Glob, Grep, Bash). Uses motifs for contribution analysis, rankings, anomaly detection, period-over-period comparisons, and more. Never modifies files.
- **`builder`** — Creates and modifies `.view.yml` files. Has full tools (Read, Edit, Write, Glob, Grep, Bash). Bootstraps from database schema, adds dimensions/measures, sets up joins, validates, and profiles. Never answers data questions directly.

Claude will automatically delegate to the right sub-agent based on the user's request. Users can also invoke them explicitly with `@analyst` or `@builder`.

### Skills (preloaded into sub-agents, also usable directly)

- `/bootstrap` — Discover database schema and generate .view.yml files
- `/profile` — Profile dimensions to validate data values and ranges
- `/query` — Run semantic queries against the database
- `/migrate-from-cube` — Convert Cube.js schema files to .view.yml

**Do NOT run `airlayer init` or `airlayer update`** — those are user-facing CLI commands. By the time you are reading this, init has already been run. To update agents and skills, the user runs `airlayer update`.

## Workflow

1. Edit `config.yml` with database connection details
2. `/builder` to bootstrap views from your schema, then profile and validate
3. `/analyst` to answer questions using the semantic layer
4. Back to `/builder` if the analyst needs a missing dimension or measure

## Important: no raw SQL

airlayer does NOT support raw SQL queries. There is no `--raw-sql` flag. All queries go through the semantic layer using `--dimension`, `--measure`, and `--filter` flags (or `-q` with JSON). If you need data that isn't covered by existing views, use `/builder` to create or edit a `.view.yml` file first.

## Key concepts

- **Project root auto-detection**: All commands walk up from cwd looking for `config.yml`. No need to pass `--config` from inside a project.
- **Views** define dimensions (group-by columns) and measures (aggregations)
- **Entities** declare join keys — airlayer auto-generates JOINs when queries span views
- **Datasource** in each view maps to a database `name` in config.yml
- **Motifs** are reusable post-aggregation analytical patterns (yoy, anomaly, contribution, etc.)
- **Saved queries** (`.query.yml` files in `queries/`) define reusable single or multi-step queries — run by filepath: `airlayer query queries/revenue.query.yml`
- All views in a single query must use the same SQL dialect

## Motifs

Motifs are reusable post-aggregation analytical patterns. They wrap a base query as a CTE and add window-function columns. Use `--motif <name>` on the CLI or `"motif": "<name>"` in JSON queries.

**Builtin motifs (12):**

| Motif | Output columns | Description |
|-------|---------------|-------------|
| `contribution` | `total`, `share` | Each row's share of the total (e.g., "what % does each region contribute?") |
| `rank` | `rank` | Rank rows by measure descending (e.g., "top 10 products by revenue") |
| `percent_of_total` | `percent_of_total` | 100 * measure / total (similar to contribution but as a percentage) |
| `anomaly` | `mean_value`, `stddev_value`, `z_score`, `is_anomaly` | Z-score anomaly detection (flag outliers). Default threshold: 2 |
| `yoy` | `previous_value`, `growth_rate` | Year-over-year — use with `granularity: year` |
| `qoq` | `previous_value`, `growth_rate` | Quarter-over-quarter — use with `granularity: quarter` |
| `mom` | `previous_value`, `growth_rate` | Month-over-month — use with `granularity: month` |
| `wow` | `previous_value`, `growth_rate` | Week-over-week — use with `granularity: week` |
| `dod` | `previous_value`, `growth_rate` | Day-over-day — use with `granularity: day` |
| `trend` | `row_n`, `slope`, `intercept`, `trend_value` | Linear regression trend line (requires time dimension) |
| `moving_average` | `moving_avg` | Rolling average over a sliding window (requires time dimension). Default: 7-period |
| `cumulative` | `cumulative_value` | Running sum over time (requires time dimension) |

**Important:** Period-over-period motifs (yoy/qoq/mom/wow/dod) use `LAG(1)` — the granularity MUST match the period. For example, `yoy` requires `granularity: year`, `mom` requires `granularity: month`. Using the wrong granularity gives incorrect comparisons.

**Motif params:** Motif params control which measure/dimension a motif operates on. With a single measure, `{{ measure }}` auto-binds. With multiple measures, you MUST specify which one explicitly.

Pass params via `--motif-param key=value` on the CLI or `"motif_params"` in JSON queries. **Values for measure/dimension params are semantic member names** (e.g., `orders.total_revenue`), not SQL aliases.

- `anomaly`: `threshold` — z-score threshold (default: 2)
- `moving_average`: `window` — periods preceding (default: 6 meaning 7-period window)

**Custom motifs** can be defined as `.motif.yml` files in a `motifs/` directory. Custom motifs can declare multiple `type: measure` params for different roles (e.g., numerator and denominator). Important: motif expressions run in an outer SELECT over already-aggregated data (wrapped as a CTE), so cross-row computations MUST use `OVER()` window functions — plain `MIN(x)` would collapse all rows, but `MIN(x) OVER ()` computes the global min while keeping every row. Row-level math like `{{ measure }} * 2` doesn't need OVER.

**Examples:**
```bash
# Single measure — auto-binds, no motif-param needed
airlayer query -x \
  --dimension orders.category \
  --measure orders.total_revenue \
  --motif contribution

# Multiple measures — must specify which one the motif operates on
airlayer query -x \
  --dimension orders.category \
  --measure orders.total_revenue --measure orders.order_count \
  --motif rank --motif-param measure=orders.total_revenue

# Period-over-period (granularity must match motif)
airlayer query -x -q '{
  "measures": ["orders.total_revenue"],
  "time_dimensions": [{"dimension": "orders.created_at", "granularity": "month"}],
  "motif": "mom"
}'

# Anomaly detection with custom threshold
airlayer query -x -q '{
  "measures": ["orders.total_revenue"],
  "time_dimensions": [{"dimension": "orders.created_at", "granularity": "month"}],
  "motif": "anomaly",
  "motif_params": {"threshold": 3}
}'

# Custom motif with two measure params
airlayer query -x -q '{
  "measures": ["orders.total_revenue", "orders.order_count"],
  "motif": "ratio",
  "motif_params": {"numerator": "orders.total_revenue", "denominator": "orders.order_count"}
}'
```

## Saved queries

Saved queries are reusable query definitions stored as `.query.yml` files in a `queries/` directory. They can be single-step (inline query fields) or multi-step (a `steps` array grouping related queries for a specific analytical task).

**Single-step** (inline fields):
```yaml
name: revenue_by_region
description: "Revenue contribution by region"
measures: ["orders.total_revenue"]
dimensions: ["orders.region"]
motif: contribution
```

**Multi-step** (`steps` array):
```yaml
name: revenue_investigation
description: "Investigate revenue trends and anomalies"
steps:
  - name: overall_trend
    description: "Identify the overall revenue trend"
    query:
      measures: ["orders.total_revenue"]
      time_dimensions:
        - dimension: orders.created_at
          granularity: month
      motif: trend
  - name: anomaly_check
    description: "Flag anomalous months"
    query:
      measures: ["orders.total_revenue"]
      time_dimensions:
        - dimension: orders.created_at
          granularity: month
      motif: anomaly
```

**Running saved queries (by filepath):**
```bash
# Compile to SQL (dry run)
airlayer query queries/revenue_investigation.query.yml

# Execute against the database
airlayer query queries/revenue_investigation.query.yml -x
```

## Discovery

Use `inspect` to discover available views, motifs, and saved queries. All commands auto-detect the project root (walks up from cwd looking for `config.yml`), so `--config` is usually not needed.

```bash
# List all views, dimensions, measures
airlayer inspect

# List all motifs (builtins + custom) with params and outputs
airlayer inspect --motifs

# List saved queries with steps
airlayer inspect --queries

# Machine-readable JSON (works with --motifs and --queries too)
airlayer inspect --json
airlayer inspect --motifs --json
airlayer inspect --queries --json
```
