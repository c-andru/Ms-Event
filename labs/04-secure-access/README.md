# Lab 04: Secure access

**Duration:** 25 minutes
**Deck reference:** slide 8

In this lab you apply security in layers: auditing to Log Analytics and network isolation with a private endpoint.

## Part A: Turn on auditing to Log Analytics (10 min)

1. Create a Log Analytics workspace:

   ```bash
   az monitor log-analytics workspace create -g $RG -n $LAW -l $LOCATION -o table
   LAW_ID=$(az monitor log-analytics workspace show -g $RG -n $LAW --query id -o tsv)
   ```

2. Enable server-level auditing and send it to the workspace:

   ```bash
   az sql server audit-policy update -g $RG -n $SERVER --state Enabled \
     --log-analytics-target-state Enabled \
     --log-analytics-workspace-resource-id $LAW_ID -o table
   ```

   > Server-level auditing applies to every database on the server, including databases created later.

3. Confirm auditing is enabled and linked to your workspace:

   ```bash
   az sql server audit-policy show -g $RG -n $SERVER \
     --query "{state:state, monitorTarget:isAzureMonitorTargetEnabled}" -o table
   ```

## Part B: Add a private endpoint (15 min)

A private endpoint gives the server a private IP address inside your virtual network. Traffic from the VNet then stays on the Microsoft network.

1. Create a virtual network and subnet:

   ```bash
   az network vnet create -g $RG -n $VNET -l $LOCATION \
     --address-prefixes 10.20.0.0/16 \
     --subnet-name $SUBNET_PE --subnet-prefixes 10.20.1.0/24 -o table
   ```

2. Create the private endpoint for the SQL server:

   ```bash
   SERVER_ID=$(az sql server show -g $RG -n $SERVER --query id -o tsv)
   az network private-endpoint create -g $RG -n pe-$SERVER \
     --vnet-name $VNET --subnet $SUBNET_PE \
     --private-connection-resource-id $SERVER_ID \
     --group-id sqlServer --connection-name pec-$SERVER -o table
   ```

3. Create the private DNS zone, link it to the VNet and register the endpoint:

   ```bash
   az network private-dns zone create -g $RG -n privatelink.database.windows.net -o table
   az network private-dns link vnet create -g $RG -n link-sqllab \
     --zone-name privatelink.database.windows.net --virtual-network $VNET \
     --registration-enabled false -o table
   az network private-endpoint dns-zone-group create -g $RG \
     --endpoint-name pe-$SERVER --name sqlzonegroup \
     --private-dns-zone privatelink.database.windows.net --zone-name sql -o table
   ```

4. Check the private IP address and DNS record:

   ```bash
   az network private-dns record-set a list -g $RG -z privatelink.database.windows.net \
     --query "[].{name:name, ip:aRecords[0].ipv4Address}" -o table
   nslookup $SERVER.database.windows.net
   ```

   From Cloud Shell, which is outside your VNet, the name still resolves through `privatelink.database.windows.net` to a public address. Resources inside the VNet resolve the same name to `10.20.1.x`.

5. In the portal, open the server → **Security** → **Networking**. Review the **Private access** tab and the **Public network access** options.

   > In production you would then set **Public network access** to **Disable**. **Do not do this now**, because the remaining labs connect from your laptop over the public endpoint.

## Checkpoint

- [ ] Server-level auditing is `Enabled` and routed to Log Analytics
- [ ] A private endpoint and private DNS zone exist for the server

Next: [Lab 05: Data protection](../05-data-protection/README.md)
