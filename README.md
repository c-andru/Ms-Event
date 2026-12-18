# Azure SQL Database Hands-on Lab

**Vortiqo Technologies, in collaboration with SoftwareOne and Microsoft**

This repository contains the step-by-step exercises for the one-day Azure SQL Database hands-on lab. Over six hours you will deploy, scale, protect, secure, monitor and cost-optimise an Azure SQL Database. Each exercise builds on the one before it.

---

## Agenda (6 hours of lab time)

| # | Time | Duration | Lab | What you will do |
|---|------|----------|-----|------------------|
| 00 | 09:30 | 20 min | [Environment setup](labs/00-setup/README.md) | Sign in with your lab account, open Cloud Shell, load lab variables, check SSMS |
| 01 | 09:50 | 40 min | [Deploy and connect](labs/01-deploy/README.md) | Create a logical server and database, configure the firewall, run your first query |
| 02 | 10:30 | 45 min | [Scale and administer](labs/02-scale/README.md) | Scale compute, switch to serverless, create an elastic pool |
| — | 11:15 | 10 min | *Break* | |
| 03 | 11:25 | 50 min | [Business continuity](labs/03-business-continuity/README.md) | Configure backup retention, run a point-in-time restore, set up a failover group |
| 04 | 12:15 | 25 min | [Secure access](labs/04-secure-access/README.md) | Auditing to Log Analytics, private endpoint |
| — | 12:40 | 45 min | *Lunch (not counted in the six hours)* | |
| 05 | 13:25 | 40 min | [Data protection](labs/05-data-protection/README.md) | TDE with a customer-managed key, row-level security, dynamic data masking |
| — | 14:05 | 10 min | *Break* | |
| 06 | 14:15 | 30 min | [Monitor and tune](labs/06-monitor-tune/README.md) | Metric alerts, workload generation, Query Performance Insight, Query Store |
| 07 | 14:45 | 15 min | [Cost optimisation](labs/07-cost-optimisation/README.md) | Compare pricing options, review Advisor recommendations and cost analysis |
| 99 | 16:10 | 5 min | [Clean up](labs/99-cleanup/README.md) | Delete lab resources |
| — | 16:15 | 30 min | Wrap-up and Q&A | |

Each lab lists the expected duration and ends with a **checkpoint** so you can confirm you are ready to move on. Steps marked **(Optional)** can be skipped if you are short on time.

> **Time savers built into the labs**
> - Long-running operations (restores, geo-replication, elastic pool moves) are started with `--no-wait`. You carry on with the next steps and check back later.
> - Every lab can be completed from **Azure Cloud Shell** and **SQL Server Management Studio (SSMS)**. Where noted, **Azure Portal → Query editor (preview)** is a zero-install fallback for Microsoft Entra queries if SSMS MFA popups are blocked.

---

## Prerequisites

| Requirement | Details |
|-------------|---------|
| Lab account | Provided on the day: a username (`user1` to `user25`), a password and a pre-created resource group (`rg-sqllab-userN`). The account has **Contributor** rights on that resource group only. |
| Phone | Microsoft Authenticator app, in case you are asked to set up multi-factor authentication when you first sign in |
| Client machine | Windows laptop or lab VM with **SSMS 20 or later** (or **Azure Portal → Query editor (preview)** on Windows/Mac) |
| Browser | Microsoft Edge or Google Chrome for the Azure portal and Cloud Shell |
| Network | Outbound TCP **1433** allowed from your laptop to Azure (check with your network team if you are on a corporate network) |

## Repository layout

```
.
├── README.md                     This page: agenda and prerequisites
├── labs/                         One folder per lab, each with a README of steps
├── scripts/env.sh                Shared lab variables (source this in Cloud Shell)
├── scripts/cleanup.sh            Deletes the resources in your resource group (Lab 99)
├── sql/                          T-SQL scripts used in the labs
├── admin/                        Trainer scripts: create and remove lab accounts and resource groups
└── docs/trainer-guide.md         Pre-event checklist and facilitation notes
```

## Conventions

- `$VARIABLE` values come from [`scripts/env.sh`](scripts/env.sh). Run `source ~/azure-sql-hands-on-lab/scripts/env.sh` at the start of each Cloud Shell session.
- Code blocks marked `bash` run in **Azure Cloud Shell (Bash)**. Code blocks marked `sql` run in **SSMS** (or the portal query editor) against the database named in the step.
- Every resource name is built from the event code and your lab username, for example `sql-vtqsql26-user7`. Names are unique across the class and stay the same if Cloud Shell restarts.
- You work only inside your own resource group. You can't create resource groups or change subscription settings, and the labs never ask you to.

## Estimated Azure cost

If you finish all labs and run the clean-up script on the same day, expect a cost of roughly **USD 4–8 per participant**. The main drivers are the elastic pool and the geo-secondary database. Always run [Lab 99](labs/99-cleanup/README.md) at the end of the day. The trainer removes the lab accounts and resource groups after the event.

---

© Vortiqo Technologies Pvt Ltd. Lab content is provided for training purposes.
