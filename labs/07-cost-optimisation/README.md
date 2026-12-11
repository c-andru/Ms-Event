# Lab 07: Cost optimisation

**Duration:** 20 minutes
**Deck reference:** slide 11

In this lab you compare pricing options for the same workload, review cost recommendations, and put a budget in place.

## Part A: Compare pricing options (10 min)

1. Open the Azure pricing calculator at <https://azure.microsoft.com/pricing/calculator/> and add **Azure SQL Database**.
2. Price the following configurations for your region with the **vCore** model, **General Purpose**, **Gen5**. Record the monthly estimate for each in the table below.

   | # | Configuration | Monthly estimate |
   |---|---------------|------------------|
   | 1 | Provisioned, 2 vCores, pay as you go | |
   | 2 | Provisioned, 2 vCores, **1-year reserved capacity** | |
   | 3 | Provisioned, 2 vCores, **3-year reserved capacity** | |
   | 4 | Provisioned, 2 vCores, pay as you go, **Azure Hybrid Benefit** (existing SQL Server licence with Software Assurance) | |
   | 5 | Serverless, 0.5–2 vCores, active 8 hours a day on weekdays | |
   | 6 | Elastic pool, 4 vCores, shared by 10 databases | |

3. Discuss with your table:
   - Which option suits a production database that is busy around the clock?
   - Which suits a development database used during office hours?
   - When does an elastic pool cost less than separate databases?

> **Rule of thumb:** apply reserved capacity and Azure Hybrid Benefit to steady workloads. Use serverless or elastic pools for variable ones. Right-size before you commit to a reservation.

## Part B: Review actual cost and recommendations (5 min)

1. Check the compute currently billed for your lab database:

   ```bash
   az sql db show -g $RG -s $SERVER -n $DB \
     --query "{sku:currentServiceObjectiveName, minVcores:minCapacity, autoPauseMin:autoPauseDelay, licence:licenseType}" -o table
   ```

2. List Azure Advisor cost recommendations for the subscription:

   ```bash
   az advisor recommendation list --category Cost \
     --query "[].{impact:impact, resource:impactedValue, problem:shortDescription.problem}" -o table
   ```

   A new lab subscription may return no recommendations. In production, Advisor flags idle or oversized databases and reservation opportunities.

3. In the portal, open **Cost Management** → **Cost analysis**. Set the scope to your resource group, group by **Service name**, and view today's cost so far.

## Part C: Set a budget (5 min)

1. In **Cost Management** → **Budgets**, select **+ Add**.
2. Scope the budget to resource group `rg-sqllab-<initials>`, with a **monthly** amount of **USD 20**.
3. Add alert conditions at **80% actual** and **100% forecasted**, with your email address as the recipient.
4. Select **Create**.

> Other quick savings in non-production environments: use dev/test subscription pricing, choose locally redundant backup storage, shorten backup retention, and pause or delete databases that aren't in use.

## Checkpoint

- [ ] You compared at least four pricing options
- [ ] A budget with email alerts exists on your resource group

Next: [Lab 99: Clean up](../99-cleanup/README.md)
