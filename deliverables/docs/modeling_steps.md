# Excel Modeling Steps

## Tabs to build
1. Assumptions
2. Revenue_Model
3. Cost_Model
4. PnL
5. Budget_vs_Actual
6. Scenario

## Assumptions
- Start MRR, new customer adds, churn %, expansion %, pricing
- Sales headcount, ramp months, fully loaded cost
- Cloud cost per active user

## Revenue model (monthly)
- Beginning MRR
- + New MRR (new customers × ACV/12)
- + Expansion MRR (Beginning MRR × expansion %)
- - Churn MRR (Beginning MRR × churn %)
- Ending MRR
- ARR = Ending MRR × 12

## Cost model
- COGS = active_users × cost_per_user
- Sales & Marketing = headcount × fully_loaded_cost + marketing spend
- R&D and G&A = headcount × fully_loaded_cost

## P&L
- Revenue, COGS, Gross Margin
- Opex, Operating Income

## Budget vs Actual
- Variance = Actual - Budget
- Variance % = (Actual - Budget) / Budget
- Decompose variance by volume and rate where possible

## Scenario
- Best: lower churn, higher conversion, faster ramp
- Base: current trend
- Worst: higher churn, lower conversion, delayed hiring
