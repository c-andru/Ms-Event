# Trainer guide

Notes for Vortiqo, SoftwareOne and Microsoft facilitators running the Azure SQL Database hands-on lab.

## Pre-event checklist (complete one week before)

| # | Item | Owner | Done |
|---|------|-------|------|
| 1 | One Azure subscription per participant (or one resource group each with Owner rights) | | |
| 2 | SQL Database creation is allowed in **both** the primary and DR regions for each subscription. Some subscription types block certain regions. Run a test deployment in each. | | |
| 3 | Regional vCore quota for SQL Database covers about 10 vCores per participant at peak (database, pool and DR secondary) | | |
| 4 | Azure Policy doesn't block public network access, SQL authentication or Key Vault creation in the lab subscriptions | | |
| 5 | Participants can sign in to the portal with MFA and use Cloud Shell | | |
| 6 | Lab laptops or VMs have SSMS 20+ installed and can reach `*.database.windows.net` on TCP 1433 and 11000–11999 | | |
| 7 | Repository URL is published and accessible to participants | | |
| 8 | Full dry run of all labs completed in a lab subscription, with timings recorded | | |
| 9 | Deck, lab handout and feedback form are ready | | |

## Room set-up

- One lead presenter, plus one floor facilitator for every 8–10 participants
- Projector showing the deck, with a second screen for live demos
- A shared chat channel for posting commands and fixes during the session

## Delivery pattern for each module

1. **Concept (5–8 min):** present the matching deck slides
2. **Demo (2–3 min):** show the key step live
3. **Lab (remaining time):** participants work through the lab; facilitators circulate
4. **Checkpoint (1 min):** ask participants to confirm the checkpoint items before moving on

The times in the main README are lab time. Keep concept segments short, or take the time from the optional steps.

## Keeping to six hours

- Start long operations early: the PITR restore (Lab 03 Part B) and failover group seeding (Lab 03 Part C) run in the background.
- If the group is behind schedule, skip: the Bicep what-if (Lab 01), Part D maintenance (Lab 02), ledger tables (Lab 04), Database watcher (Lab 06).
- Lab 04 is the longest. Start it before lunch so that audit records have arrived by the time participants review them.

## Common issues and fixes

| Symptom | Cause | Fix |
|---------|-------|-----|
| SSMS cannot connect, error 40615 | Laptop IP not in the firewall | Check `$CLIENT_IP` matches the IP on <https://api.ipify.org>; on corporate networks the outbound IP may change, so add a rule from the portal with **Add your client IPv4 address** |
| SSMS connects, then times out | Ports 11000–11999 blocked with Redirect policy | `az sql server conn-policy update -g $RG -s $SERVER --connection-type Proxy` |
| `az sql server create` fails with a region error | Region not available for the subscription | Set another region, for example `export LOCATION_DR=westindia`, and re-source `env.sh` |
| `CREATE USER ... FROM EXTERNAL PROVIDER` fails | Connected with SQL authentication | Reconnect with Microsoft Entra MFA |
| `az keyvault key create` returns Forbidden | RBAC role assignment still propagating | Wait 30–60 seconds and retry |
| Key Vault name already exists | Soft-deleted vault from an earlier run | Remove `~/.sqllab` to get a new suffix (also changes server names), or choose another vault name |
| Always Encrypted wizard is greyed out | SSMS older than version 20, or not running on Windows | Use a Windows lab VM with current SSMS |
| First query after lunch is slow | Serverless database auto-paused | Expected; it resumes in about a minute |
| Cloud Shell variables are empty | Session timed out | `source ~/azure-sql-hands-on-lab/scripts/env.sh` |

## After the event

- Confirm that every participant resource group has been deleted: `az group list --query "[?starts_with(name,'rg-sqllab-')].name" -o tsv`
- Share the deck and this repository with participants
- Collect feedback and log follow-up requests (assessments, proofs of concept) for the account team
