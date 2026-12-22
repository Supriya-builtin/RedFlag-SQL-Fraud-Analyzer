# RedFlag-SQL-Fraud-Analyzer
MySQL 8.0 fraud and anomaly analysis across 12 patterns (P1–P12) on 200,594 transactions — Unlox Academy Minor Project 3.
## Author & Environment
- **Author:** Supriya S (`EC26B1048`)
- **Database / Table:** `redflag.transactions` (200,594 rows)
- **Engine:** MySQL 8.0 (MySQL Workbench)
- **Submission File:** `RedFlag_Supriya_EC26B1048.sql`

## Fraud Patterns Covered

| Tier | Pattern | Signal / Rule | Verified Output |
| :--- | :--- | :--- | :--- |
| Tier 1 | **P1: Velocity Fraud** | 30+ transactions on a single calendar date | Pending final grid capture |
| Tier 1 | **P2: Round-Amount Clustering** | 15+ txns in exact round amounts (`100`–`10000`) | 25 users (top: `14533`, `14534`) |
| Tier 1 | **P3: Card Testing** | 30+ txns under `10` in one day | 20 user-days (top: `14564`, `14566`) |
| Tier 1 | **P4: Failed-Then-Succeeded** | 20+ `FAILED` transactions | 25 users (top: `14595`, `14593`) |
| Tier 1 | **P5: Odd-Hour Concentration** | 30+ txns with 80%+ in hours `2`–`4` | 20 users (top: `14606`, `14609`) |
| Tier 2 | **P6: Mule Accounts** | 8+ `CREDIT` transactions | 30 users (top: `14630`, `14637`) |
| Tier 2 | **P7: Refund Abuse** | 20+ txns with >40% `REFUND` share | 24 users (top: `14662`, `14670`) |
| Tier 2 | **P8: Merchant Collusion** | Top 5 users >60% of merchant volume | 15 merchants (top: `12`, `8`) |
| Tier 2 | **P9: Structuring** | 10+ txns at exact `9999.00` | 20 users (top: `14680`, `14690`) |
| Tier 2 | **P10: Dormant-Then-Active** | 90+ day gap followed by 15+ post-gap txns | 26 users (top: `14526`, `14708`) |
| Tier 3 | **P11: Velocity Spike** | Peak monthly txns >= 5x average (peak >= 20) | 3 users (below 35–45 spec; see note) |
| Tier 3 | **P12: Geographic Impossibility** | Consecutive city changes within 60 minutes | 15 users (top: `14755`, `14743`) |

## Key Notes
- **P11 anomaly:** Both the main query and a diagnostic without the `peak_monthly_txns >= 20` filter returned **3** qualifying users (`14517` at `5.13x`, `14504` at `5.09x`, `14528` at `5.09x`), indicating the seeded spike volume in this dataset sits below the expected `35–45` range.
- **Repository hygiene:** Only `RedFlag_Supriya_EC26B1048.sql`, `README.md`, and optional result screenshots belong in GitHub—omit raw dataset dumps (`redflag_transactions.sql`).

## How to Run
1. Load the `redflag` schema and `transactions` table in MySQL 8.0.
2. Open `RedFlag_Supriya_EC26B1048.sql` in MySQL Workbench.
3. Run each pattern block individually (rather than batch-executing comment banners) and inspect the Result Grid.
```[cite: 3, 4, 5, 6, 7, 8]
