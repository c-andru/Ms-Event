# Lab 00: Environment setup

**Duration:** 20 minutes

In this lab you sign in with your lab account and prepare the tools for the rest of the day.

## About your lab account

At the start of the session you receive a card with:

| Item | Example |
|------|---------|
| Username | `user7@<lab-domain>` |
| Password | provided on your card |
| Resource group | `rg-sqllab-user7` |

Your account has **Contributor** rights on **your own resource group only**. You can create, change and delete resources inside it, but you can't see other participants' resources, create resource groups or change subscription settings. Every lab is designed to work within these rights.

## Steps

### 1. Sign in to the Azure portal

1. Open an **InPrivate** (Edge) or **Incognito** (Chrome) browser window, so that your own work account doesn't interfere.
2. Go to <https://portal.azure.com> and sign in with the lab username and password from your card.
3. If you are asked to set up multi-factor authentication, follow the prompts with the Microsoft Authenticator app on your phone.
4. Search for **Resource groups**. You should see exactly one: `rg-sqllab-<your user>`. Open it and note its **Location**.

### 2. Open Azure Cloud Shell

1. In the portal toolbar, select the **Cloud Shell** icon and choose **Bash**.
2. When asked about storage, choose **No storage account required**, then select your subscription and **Apply**.

   > This is an ephemeral session. Files are lost if Cloud Shell is idle for about 20 minutes or is closed. All lab resource names are derived from your username, so nothing breaks; you just repeat steps 3–5 (see **Resume after a Cloud Shell reset** below).

3. Confirm that you are signed in with your lab account:

   ```bash
   az account show --query "{subscription:name, user:user.name}" -o table
   ```

### 3. Get the lab files

```bash
cd ~
git clone https://github.com/c-andru/Ms-Event.git azure-sql-hands-on-lab
```

### 4. Load your lab variables

```bash
source ~/azure-sql-hands-on-lab/scripts/env.sh
```

The script reads your username, finds your resource group and prints your resource names. For example:

```
Lab user       : user7 (user7@<lab-domain>)
Resource group : rg-sqllab-user7 (centralindia)
SQL server     : sql-vtqsql26-user7.database.windows.net
```

> If you see `ERROR: resource group ... was not found`, you are probably signed in with a different account. Ask a facilitator.

### 5. Set your SQL admin password and laptop IP

1. Choose a password for the SQL admin login you will create in Lab 01. It needs at least 12 characters, with upper case, lower case, a number and a symbol. Don't use the `'` character. **Write it down.**

   ```bash
   export SQL_PASSWORD='Choose-Your-Own-1'   # replace with your password
   ```

2. Find the public IP of your **laptop** (do **not** run `curl` in Cloud Shell, because that returns Cloud Shell's IP). Open <https://api.ipify.org> in your laptop browser, then set it:

   ```bash
   export CLIENT_IP=203.0.113.25   # replace with your laptop IP
   ```

3. Save these settings so that new Cloud Shell windows pick them up during this session:

   ```bash
   cat >> ~/.bashrc <<EOF
   export SQL_PASSWORD='$SQL_PASSWORD'
   export CLIENT_IP=$CLIENT_IP
   source ~/azure-sql-hands-on-lab/scripts/env.sh
   EOF
   ```

### 6. Check SSMS on your laptop (or Portal Query Editor fallback)

1. Open **SQL Server Management Studio**. Version 20 or later is required (**Help** → **About**).
2. If SSMS is not installed, download it from <https://aka.ms/ssms>.
3. Throughout the day, sign in to SSMS with your **lab username**, not your own work account.
4. **If you cannot install SSMS or Microsoft Entra MFA popups fail in SSMS** on your laptop, you can run almost all T-SQL steps in the **Azure Portal** (**`sqldb-adventureworks` → Query editor (preview)**) and watch the presenter screen for Lab 02's live watch script and Lab 06's workload steps.

## Resume after a Cloud Shell reset

If Cloud Shell restarts and your variables are gone, run:

```bash
cd ~ && [ -d azure-sql-hands-on-lab ] || git clone https://github.com/c-andru/Ms-Event.git azure-sql-hands-on-lab
export SQL_PASSWORD='<your SQL password>'
export CLIENT_IP=<your laptop IP>
source ~/azure-sql-hands-on-lab/scripts/env.sh
```

Some labs set extra variables along the way, such as `LAW_ID`, `SERVER_ID`, `KID` or `DB_ID`. If a later command fails because one of them is empty, scroll back in that lab and re-run the line that sets it (it starts with `NAME=$(az ...)`).

## Checkpoint

- [ ] The portal shows only your resource group
- [ ] `source ~/azure-sql-hands-on-lab/scripts/env.sh` prints your resource names with no errors or notes
- [ ] SSMS opens on your laptop

Next: [Lab 01: Deploy and connect](../01-deploy/README.md)
