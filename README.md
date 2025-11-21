# Note

This repository has been archived and is no longer maintained.

# Som for Bosh

## Prepare release

**Clone repository and checkout to branch v4.4.0**
```
git clone https://github.com/som/som-bosh
cd som-bosh
git checkout v4.4.0
```

**Single or Multi Node Som Cluster**

First of all it will be neccessary to determine the kind of deployment. If it is a Multi Node Cluster with more than one Worker Node there will be some changes to apply prior to the Release creation:
- In [manifest/som-agent-cluster.yml](https://github.com/som/som-bosh/blob/v4.4.0/manifest/som-agent-cluster.yml) add a new property (som_server_worker_address_#) for each extra worker node. The IPs can be assigned before the deployment. Example:
```yaml
      properties:
          som_server_address: 172.31.32.4 
          som_server_registration_address: 172.31.32.4
          som_server_worker_address: 172.31.32.5
          som_server_worker_address_2: 172.31.32.6
          som_server_worker_address_3: 172.31.32.7
          som_server_protocol: "tcp"
          som_agents_prefix: "bosh-"
          som_agent_profile: "generic"
          som_multinode: true
```

- Add another server tag for each extra worker node on [jobs/som-agent/templates/config/ossec_cluster.conf.erb](https://github.com/som/som-bosh/blob/v4.4.0/jobs/som-agent/templates/config/ossec_cluster.conf.erb). Example:
```xml
    <server>
      <address><%= p("som_server_worker_address") %></address>
      <port>1514</port>
      <protocol><%= p("som_server_protocol") %></protocol>
    </server>
    <server>
      <address><%= p("som_server_worker_address_2") %></address>
      <port>1514</port>
      <protocol><%= p("som_server_protocol") %></protocol>
    </server>
    <server>
      <address><%= p("som_server_worker_address_3") %></address>
      <port>1514</port>
      <protocol><%= p("som_server_protocol") %></protocol>
    </server>
    <server>
      <address><%= p("som_server_address") %></address>
      <port>1514</port>
      <protocol><%= p("som_server_protocol") %></protocol>
    </server>
```
Where **som_server_worker_address_2** and **som_server_worker_address_3** are the properties added on the previous step.

**Download blobs from the `S3` repository using Curl**
```
mkdir -p blobs/som
curl https://packages.som.com/bosh/som-manager-4.4.0.tar.gz -o blobs/som/som-manager.tar.gz
curl https://packages.som.com/bosh/som-agent-4.4.0.tar.gz -o blobs/som/som-agent.tar.gz
```

**Add blobs to Bosh environment**
```
bosh -e your_bosh_environment add-blob blobs/som/som-manager.tar.gz /som/som-manager.tar.gz
bosh -e your_bosh_environment add-blob blobs/som/som-agent.tar.gz /som/som-agent.tar.gz
```

**Upload blobs to the blob store**
```
bosh -e your_bosh_environment upload-blobs
```

**Create release**
```
bosh -e your_bosh_environment create-release --final --version=4.4.0 --force
```

**Upload release**
```
bosh -e your_bosh_environment upload-release
```

## Deploy Som Server

**Deploy Master Node**
Execute the following command to deploy the Master Node:
```
bosh -e your_bosh_environment -d som-manager deploy manifest/som-manager.yml
```

**Check deployment status**

Get instance name.
```
bosh -e your_bosh_environment vms
```
If the deployment succeeded the **Process State** will be **running**.

For further checks connect to the instance using ssh and the Instance Name obtained in the previous command.
```
bosh -e your_bosh_environment -d som-manager ssh InstanceName
```
Check Som Manager status.
```
sudo -i
/var/ossec/bin/som-control status
```
The result must be like this:
```
som-clusterd is running...
som-modulesd is running...
som-monitord is running...
som-logcollector is running...
som-remoted is running...
som-syscheckd is running...
som-analysisd is running...
som-maild not running...
som-execd is running...
som-db is running...
som-authd is running...
som-agentlessd not running...
som-integratord not running...
som-dbd not running...
som-csyslogd not running...
som-apid is running...
```

**Deploy Worker Node**

Execute this step only if you need to deploy a multi-node Som Cluster.
Configure [manifest/som-manager-worker.yml](https://github.com/som/som-bosh/blob/v4.4.0/manifest/som-manager-worker.yml) according to the number of **instances** you want to create.

Obtain the address of your recently deployed Som Manager and update the `som_master_address` setting in the [manifest/som-manager-worker.yml](https://github.com/som/som-bosh/blob/v4.4.0/manifest/som-manager-worker.yml) runtime configuration file.
Use the following command to obtain the IP:
```
bosh -e your_bosh_environment vms
```

Execute the following command to deploy the Worker Node:
```
bosh -e your_bosh_environment -d som-manager-worker deploy manifest/som-manager-worker.yml
```
## Deploy Som Agents

**Single Node Som Cluster**

Obtain the address of your recently deployed Som Manager and update the `som_server_address` and `som_server_registration_address` settings in the [manifest/som-agent.yml](https://github.com/som/som-bosh/blob/v4.4.0/manifest/som-agent.yml) runtime configuration file.

**NOTE: `som_server_worker_address` will not be used in this deployment but it must have a value.**

Use the following command to obtain the IP:
```
bosh -e your_bosh_environment vms
```

Update your Director runtime configuration by executing:

```
bosh -e your_bosh_environment update-runtime-config --name=som-agent-addons manifest/som-agent.yml
```

Redeploy your initial manifest to make Bosh install and configure the Som Agent on target instances.

**Multi Node Som Cluster**

Obtain the address of your recently deployed Som Manager Master and Worker nodes and update the following settings in the [manifest/som-agent-cluster.yml](https://github.com/som/som-bosh/blob/v4.4.0/manifest/som-agent-cluster.yml) runtime configuration file.
- `som_server_address` (Master Node IP)
- `som_server_registration_address` (Master Node IP) 
- `som_server_worker_address` (Worker Node IP). If there are more than one worker nodes assign the values to the `som_server_worker_address_#` properties.

Use the following command to obtain the IP:
```
bosh -e your_bosh_environment vms
```

Update your Director runtime configuration by executing:

```
bosh -e your_bosh_environment update-runtime-config --name=som-agent-addons manifest/som-agent-cluster.yml
```

Redeploy your initial manifest to make Bosh install and configure the Som Agent on target instances.

### Deploy Som Agents using SSL

You can register your Som Agents using SSL  to secure the communication as described in [Agent verification using SSL](https://documentation.som.com/current/user-manual/registering/host-verification-registration.html#available-options-to-verify-the-hosts)

To pass your generated `sslagent.cert` and `sslagent.key` files to your runtime configuration you simply have to include them in `som_agent_cert` and `som_agent_key` parameters like in the following example:


```yaml
---
  releases:
  - name: "som"
    version: 4.4.0

  addons:
  - name: som
    release: 4.4.0
    jobs:
    - name: som-agent
      release: som
      properties:
          som_server_address: 172.31.32.4
          som_server_registration_address: 172.31.32.4
          som_server_worker_address: 172.31.32.5
          som_server_protocol: "tcp"
          som_agents_prefix: "bosh-"
          som_agent_profile: "generic"
          som_agent_cert: |
            -----BEGIN CERTIFICATE-----
            MIIE6jCCAtICCQCeRsKNJC058zANBgkqhkiG9w0BAQsFADAsMQswCQYDVQQGEwJV
            UzELMAkGA1UECAwCQ0ExEDAOBgNVBAoMB01hbmFnZXIwHhcNMjAwMjEwMTExNzQ5
            WhcNMjEwMjA5MTExNzQ5WjBCMQswCQYDVQQGEwJYWDEVMBMGA1UEBwwMRGVmYXVs
            ...
            -----END CERTIFICATE-----
          som_agent_key: |
            -----BEGIN PRIVATE KEY-----
            MIIJQQIBADANBgkqhkiG9w0BAQEFAASCCSswggknAgEAAoICAQDgSRkPQbeFBXWE
            2fG1XZEkJyAVP/wjcuGWRmIufexw/tpVF0+AADhafJwpre+9zYYFDwPeYSN11zAH
            E5KGDhqDh9hie3xnTOllHfjXbvijuqoLkNUU6HsssGFI/epA1Yfyl220ZNE5AZCL
            ...
            -----END PRIVATE KEY-----          
    exclude:
      deployments: [som-manager]
```

Then, update your runtime configuration by executing:

```
bosh -e your_bosh_environment update-runtime-config --name=som-agent-addons manifest/som-agent.yml
```

This way, your cert and key will be rendered under `/var/ossec/<random_id>/etc/` and used in the registration process and any communications between the Agent and Manager.

## Delete Procedure
**Manager Worker deployment**
```
bosh -e your_bosh_environment -d som-manager-worker deld
```
**Manager Master deployment**
```
bosh -e your_bosh_environment -d som-manager deld
```
**Agent Deployment**
```
bosh -e your_bosh_environment update-runtime-config --name=som-agent-addons manifest/som-agent-delete.yml
```
**Som Release**
```
bosh -e your_bosh_environment delete-release som/4.4.0
rm -rf dev_releases/som/
rm -rf releases/som/
```
**Blobs**
```
bosh -e your_bosh_environment remove-blob /som/som-agent.tar.gz
bosh -e your_bosh_environment remove-blob /som/som-manager.tar.gz
```

## General usage notes

### Som deployed via Docker

If your Som Docker deployment does not contain any extra configurations, it will be necessary to modify the `som_server_protocol` property in the [manifest/som-agent.yml](https://github.com/som/som-bosh/blob/master/manifest/som-agent.yml) to `UDP` given that this bosh agent will attempt to connect using the port 1514 that is reserved to UDP in the Docker deployment.

### Cloud Foundry resources registration

Once your Bosh release is completed successfully the agents will be able to register themselves normally against any Som manager. If you choose to use an external manager or deployed agents across different clusters, you might face duplicated IP Addresses.

Som chooses to primarily identify hosts with their IP Addresses but it is possible to change that by modifying the tag `<use_source_ip>` to **no** inside the Som Manager's `ossec.conf` file.
