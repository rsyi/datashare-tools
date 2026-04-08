# SQL Cookbook

Copy-pasteable SQL recipes for analyzing Aampe data share tables. BigQuery is the primary dialect; Snowflake and Databricks variants are shown where syntax differs.

## Setup

Queries use bare table names (e.g., `AAMPE_MESSAGE_EVENTS`). Before running, point your session at the database and schema where the shared tables live:

**BigQuery**

Select the project and dataset in the Cloud Console query editor, or qualify table names:

```sql
SELECT * FROM `your-project.your_dataset.AAMPE_MESSAGE_EVENTS` LIMIT 10;
```

**Snowflake**

```sql
USE DATABASE your_database;
USE SCHEMA your_schema;
```

Or qualify table names: `your_database.your_schema.AAMPE_MESSAGE_EVENTS`.

**Databricks**

```sql
USE CATALOG your_catalog;
USE SCHEMA your_schema;
```

Or qualify table names: `your_catalog.your_schema.AAMPE_MESSAGE_EVENTS`.

## Recipes

| # | Recipe | Question |
|---|---|---|
| 01 | [Top Users by Propensity](01_top_users_by_propensity.md) | Who are the top contacts for a given offering or value proposition? |
| 02 | [Weekly Reward Lift](02_weekly_reward_lift.md) | What's the average reward lift per week? |
| 03 | [Channel Performance Comparison](03_channel_performance_comparison.md) | Which channels deliver the best reward lift? |
| 04 | [Agent vs Controlled Messages](04_agent_vs_controlled_messages.md) | How do agent-optimized messages compare to scheduled blasts? |
| 05 | [Message Diversity Analysis](05_message_diversity_analysis.md) | How diverse is the message content being sent? |
| 06 | [Timing Label Distribution](06_timing_label_distribution.md) | When is the agent choosing to send messages? |
| 07 | [Propensity Convergence](07_propensity_convergence.md) | Has the agent converged on favorite labels for each contact? |
| 08 | [Label Usage Over Time](08_label_usage_over_time.md) | How are label assignments trending day by day? |
| 09 | [Label Co-occurrence](09_label_co_occurrence.md) | Which label combinations does the agent pair together? |
| 10 | [Contact Messaging Cadence](10_contact_messaging_cadence.md) | How frequently is each contact being messaged? |
| 11 | [Label Learning Velocity](11_label_learning_velocity.md) | How fast is the agent learning which labels work? |
| 12 | [Message Event Attribution](12_message_event_attribution.md) | Which events happened within 24h of each message? |
