# Lab 00: Environment setup

**Duration:** 20 minutes

In this lab you prepare the tools used for the rest of the day.

## Steps

### 1. Sign in to the Azure portal

1. Open <https://portal.azure.com> and sign in with your lab account.
2. Confirm that the correct subscription is selected: **Subscriptions** → your lab subscription. Note the subscription name.

### 2. Open Azure Cloud Shell

1. In the portal toolbar, select the **Cloud Shell** icon and choose **Bash**.
2. If prompted, choose **No storage account required** (ephemeral session) or create the default storage account.
3. Confirm the active subscription:

   ```bash
   az account show --query "{name:name, id:id, user:user.name}" -o table
   ```

   If it is not your lab subscription:

   ```bash
   az account set --subscription "<subscription name or id>"
   ```

### 3. Get the lab files

```bash
cd ~
git clone https://github.com/azurelabsql-star/mumbai-sql.git azure-sql-hands-on-lab
```

> The repository is cloned into `~/azure-sql-hands-on-lab` so that the paths in every lab work as written.

### 4. Set your lab variables

1. Set your initials (2–4 lowercase letters) and load the shared variables:

   ```bash
   export INITIALS=ab        # replace with your initials
   source ~/azure-sql-hands-on-lab/scripts/env.sh
   ```

2. Find the public IP of your **laptop** (not Cloud Shell). Open <https://api.ipify.org> in your laptop browser, then set it:

   ```bash
   export CLIENT_IP=203.0.113.25   # replace with your laptop IP
   ```

3. Persist your initials and IP so that later Cloud Shell sessions pick them up:

   ```bash
   echo "export INITIALS=$INITIALS"  >> ~/.bashrc
   echo "export CLIENT_IP=$CLIENT_IP" >> ~/.bashrc
   ```

> If Cloud Shell times out during the day, reopen it and run `source ~/azure-sql-hands-on-lab/scripts/env.sh` again.

### 5. Register resource providers

Registration usually takes a minute or two. Start it now:

```bash
for p in Microsoft.Sql Microsoft.KeyVault Microsoft.Network Microsoft.OperationalInsights Microsoft.Insights; do
  az provider register --namespace $p --wait false
done
```

### 6. Create the resource group

```bash
az group create --name $RG --location $LOCATION -o table
```

### 7. Check SSMS on your laptop

1. Open **SQL Server Management Studio**. Version 20 or later is required (**Help** → **About**).
2. If SSMS is not installed, download it from <https://aka.ms/ssms>.

## Checkpoint

- [ ] `az group show -n $RG -o table` returns your resource group
- [ ] `echo $SERVER $CLIENT_IP` prints your server name and laptop IP
- [ ] SSMS opens on your laptop

Next: [Lab 01: Deploy and connect](../01-deploy/README.md)
