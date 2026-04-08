# Evidence Dashboard

An interactive dashboard for exploring Aampe data share tables, built with [Evidence](https://evidence.dev). Runs locally against the sample parquet data — no warehouse credentials needed.

## Pages

| Page | What it shows |
|---|---|
| **Message Overview** (`/`) | Volume over time, channel mix, automated vs controlled split, delivery rates, top formulas |
| **Reward Performance** (`/rewards`) | Reward delta trends, by channel, by formula, agent vs controlled comparison, distribution |
| **Label Insights** (`/labels`) | Most-assigned labels, posterior mean distributions, label trends over time, reward by label |
| **Contact Engagement** (`/contacts`) | Messaging cadence, event activity, propensity distributions by offering and channel |

## Quick start

```bash
cd evidence
npm install
npm run sources
npm run dev
```

Open [http://localhost:3000](http://localhost:3000).

## Connecting to your own data

The dashboard reads from the sample parquet files by default. To point it at your warehouse:

1. Edit `sources/aampe/connection.yaml` with your database connection
2. Update the `.sql` files in `sources/aampe/` to query your actual tables instead of `read_parquet(...)`
3. Run `npm run sources` to refresh the data
