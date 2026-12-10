# Plant power cost optimization — KTU project 7
Gerson David Pinto Chica

Run in MATLAB R2022b or later:
```matlab
simulate_power_cost
```
No extra toolbox required. Results CSV and PNG plots are written to results/.

Input: 2025 seasonal mean hourly day-ahead prices from https://kwhprice.eu/en/lithuania/hourly-analysis/2025 (local time, wholesale only). This is a seasonal representative-day simulation, not a daily historical backtest. 300 operating days weighted by calendar season. A 200 kW process running four consecutive hours is moved from 17:00–21:00; 800 kWh/day preserved. Full daytime relocation may raise assumed load to 900 kW; requires verified headroom or other load reductions. Night-only avoids exceeding baseline 700 kW. Shared supervision assumes one equivalent EUR 10 premium hour/day, not new staff. EUR 8,000 CAPEX and EUR 500/year maintenance are estimates.

The reference flat tariff of EUR 0.14/kWh gives EUR 537,600/year; no price savings from a flat tariff alone. Market-indexed contract required. Actual storage, staffing, deadlines and production constraints must be verified.

GitHub Actions runs MATLAB and exports the simulation results as an artifact. 
