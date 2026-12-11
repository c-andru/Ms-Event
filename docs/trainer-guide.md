# Trainer guide

Notes for Vortiqo, SoftwareOne and Microsoft facilitators running the Azure SQL Database hands-on lab.

## Lab account model

Each participant receives a pre-created account and resource group:

| Participant | Account | Resource group | Access |
|-------------|---------|----------------|--------|
| 1 | `user1@<lab-domain>` | `rg-sqllab-user1` | Contributor on `rg-sqllab-user1` only |
| 2 | `user2@<lab-domain>` | `rg-sqllab-user2` | Contributor on `rg-sqllab-user2` only |
| … | … | … | … |
| 25 | `user25@<lab-domain>` | `rg-sqllab-user25` | Contributor on `rg-sqllab-user25` only |

Participants have no rights at subscription level. The labs are written for this:

| Needs subscription or directory rights | How the lab handles it |
|---|---|
| Creating the resource group | Pre-created by `admin/setup-lab.sh` |
| Registering resource providers | Done once by `admin/setup-lab.sh` |
| Azure role assignments (Key Vault RBAC) | Lab 05 uses Key Vault **access policies**, which a Contributor can manage on their own vault |
| Looking up an identity in the directory | Lab 04 creates the database user `WITH OBJECT_ID`, so no directory search is needed |
| Defender for Cloud sample alerts | Trainer demo in Lab 04 |
| Deleting the resource group | Participants empty their group with `scripts/cleanup.sh`; the trainer deletes groups with `admin/teardown-lab.sh` |

### Accounts with passwords versus true guest accounts

The accounts are created **in the lab tenant**, with a username and password that you hand out. Microsoft Entra B2B guest accounts work differently: a guest signs in with their own home organisation's account and password, so you can't issue them a password.

- **Recommended:** use a dedicated lab tenant (for example `vortiqolab.onmicrosoft.com`) linked to the lab subscription, and create member accounts in it. They see nothing outside their resource group in Azure.
- **To limit directory visibility further,** run the setup script with `USER_TYPE=Guest`. The accounts still sign in with the password you issue, but they get the restricted guest directory permissions. Run the full dry run with one of these accounts, because some portal views show less to guests.

## Pre-event checklist (complete one week before)

| # | Item | Owner | Done |
|---|------|-------|------|
| 1 | Lab tenant and subscription ready; you hold **User Administrator** in Entra and **Owner** on the subscription | | |
| 2 | Set the event code in `scripts/env.sh` (`EVENT=`, 3–10 lowercase letters or digits, unique to this event) and push the change | | |
| 3 | Run `admin/setup-lab.sh` (see below) and check it finished with 0 errors | | |
| 4 | Regional vCore quota for SQL Database covers about **10 vCores per participant** at peak (about 250 for 25 people) in the primary region, plus about 2 per participant in the DR region. The setup script prints current usage; request an increase if needed. | | |
| 5 | SQL Database creation is allowed in both the primary and DR regions (default `southindia`, set in `env.sh`). Azure Policy "allowed locations" must include both. | | |
| 6 | Azure Policy doesn't block public network access, SQL authentication, Key Vault access policies or Defender for SQL on the lab subscription | | |
| 7 | **MFA decision:** with security defaults on, every account must register Microsoft Authenticator at first sign-in (about 5 minutes). Either tell participants to bring their phones, or use a Conditional Access policy that suits your security requirements for the lab accounts. | | |
| 8 | Lab laptops or VMs have SSMS 20+ installed and can reach `*.database.windows.net` on TCP 1433 and 11000–11999 | | |
| 9 | Repository `azurelabsql-star/mumbai-sql` is public, or every participant can clone it | | |
| 10 | Full dry run of all labs with **one lab account** (for example `user25`), timings recorded | | |
| 11 | Credential cards printed from `admin/out/credentials.csv`; deck and feedback form ready | | |

### Running the setup script

From Azure Cloud Shell (Bash) or any machine with the Azure CLI, signed in as the lab admin:

```bash
git clone https://github.com/azurelabsql-star/mumbai-sql.git && cd mumbai-sql
export LAB_DOMAIN=vortiqolab.onmicrosoft.com    # your lab tenant's domain
export LOCATION=centralindia                    # region for the resource groups
bash admin/setup-lab.sh                         # add USER_TYPE=Guest to restrict directory access
```

The script is safe to re-run: existing accounts get a new password and existing groups are kept. It writes `admin/out/credentials.csv`, which is excluded from git. Keep it secure and delete it after the event.

## Room set-up

- One lead presenter, plus one floor facilitator for every 8–10 participants
- Projector showing the deck, with a second screen for live demos
- A shared chat channel for posting commands and fixes during the session
- A few spare accounts (for example `user24` and `user25`) held back for anyone whose account has problems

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
- Lab 04 Part D: generate the Defender sample alerts yourself (Defender for Cloud → Security alerts → Sample alerts) a few minutes before the step, so they are ready to show.

## Common issues and fixes

| Symptom | Cause | Fix |
|---------|-------|-----|
| `env.sh` reports the resource group was not found | Signed in with a personal or work account, not the lab account | Use an InPrivate window and sign in with the lab username; in Cloud Shell run `az logout`, then reopen Cloud Shell |
| `AuthorizationFailed` on a command | Command targets something outside the participant's resource group | Check that `$RG` is set (`source env.sh`). Participants can't create groups or assign roles by design. |
| SSMS cannot connect, error 40615 | Laptop IP not in the firewall | Check `$CLIENT_IP` matches <https://api.ipify.org>; on corporate networks the outbound IP may change, so add a rule from the portal with **Add your client IPv4 address** |
| SSMS connects, then times out | Ports 11000–11999 blocked with Redirect policy | `az sql server conn-policy update -g $RG -s $SERVER --connection-type Proxy` |
| SSMS signs in with the wrong account | Cached work account in SSMS | In the connect dialog, enter the lab username in **User name** with **Microsoft Entra MFA** |
| `az sql server create` fails in the DR region | Region blocked for the subscription or by policy | `export LOCATION_DR=westindia` (or another allowed region) and re-source `env.sh` |
| `CREATE USER ... FROM EXTERNAL PROVIDER` fails | Connected with SQL authentication, or the object ID placeholder wasn't replaced | Reconnect with Microsoft Entra MFA; use the `principalId` from `az identity show` |
| Key Vault name already in use | Soft-deleted vault with the same event code from a dry run | Change `EVENT` in `env.sh` for the real event, or use a different code for dry runs |
| Always Encrypted wizard is greyed out | SSMS older than version 20, or not running on Windows | Use a Windows lab VM with current SSMS |
| First query after lunch is slow | Serverless database auto-paused | Expected; it resumes in about a minute |
| Cloud Shell variables are empty | Ephemeral session reset | Follow **Resume after a Cloud Shell reset** in Lab 00 |

## After the event

1. Ask participants to run Lab 99 before they leave.
2. Remove the resource groups, and the accounts if you no longer need them:

   ```bash
   export LAB_DOMAIN=vortiqolab.onmicrosoft.com
   DELETE_USERS=yes bash admin/teardown-lab.sh
   ```

3. Delete `admin/out/credentials.csv`.
4. Share the deck and the repository link with participants. Their lab accounts will no longer work, so they need their own subscription to repeat the labs.
5. Collect feedback and log follow-up requests (assessments, proofs of concept) for the account team.
