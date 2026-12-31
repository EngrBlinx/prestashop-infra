# Two-Tier PrestaShop Deployment on Azure (Terraform & Ansible)

An Infrastructure-as-Code (IaC) and configuration-management deployment of **PrestaShop 8.2** with the application server and database separated across two tiers. The practical assignment specifies AWS Free Tier and default AWS URLs[cite: 2], while this implementation targets **Microsoft Azure** in `newzealandnorth` using Terraform and Ansible.

---

## Architecture Overview

* **Application Tier:** Ubuntu/Apache/PHP VM (`Standard_B2ats_v2`, 64 GB `Premium_LRS` OS disk) serving PrestaShop 8.2 from `/var/www/html` (`www-data:www-data`, `755`).
* **Database Tier:** Azure Database for MySQL Flexible Server (`prestashop-mysql-0397f6.mysql.database.azure.com`, `B_Standard_B1ms`) hosting the `prestashop` database with admin user `nnadozie`.
* **Networking & Security:** Resource group `prestashop-rg`, Virtual Network with separate app and db subnets, Private DNS zone for MySQL, NSG with SSH restricted to the operator's CIDR, and a Standard Public IP with DNS label `prestashop-nnadozie-2026.newzealandnorth.cloudapp.azure.com`.
* **Access & Automation:** Ed25519 SSH key authentication, Terraform in `~/prestashop-infra`, and Ansible with `ansible/inventory.ini`.

---

## Repository & Workspace Layout

~/prestashop-infra/
├── ansible/
│   ├── inventory.ini          # Target host: prestashop-nnadozie-2026.newzealandnorth.cloudapp.azure.com
│   └── playbook.yml           # Ansible playbook for host/PrestaShop provisioning (replace if named differently)
└── ...                        # Terraform configuration files (RG, VNet, NSG, VM, MySQL Flexible Server)

---

## Prerequisites

* Terraform and Ansible installed locally (e.g., Ubuntu Linux with VS Code).
* An Azure subscription with access to `newzealandnorth` (used to work around `standardBasv2Family` / `Standard_B2ats_v2` regional quota limits).
* Ed25519 SSH key pair at `~/.ssh/id_ed25519` configured for the VM.

---

## Implementation Steps

### 1. Provision Infrastructure (Terraform)

From `~/prestashop-infra`, initialize and apply the Terraform configuration to create `prestashop-rg`, networking resources, the VM, and MySQL Flexible Server:

cd ~/prestashop-infra
terraform init
terraform plan
terraform apply

### 2. Configure Host & Unpack PrestaShop (Ansible)

Use `ansible/inventory.ini` to install Apache/PHP prerequisites, unpack PrestaShop 8.2 into `/var/www/html`, and verify ownership (`www-data:www-data`, `755`). Replace `ansible/playbook.yml` with your actual playbook filename if it differs:

cd ~/prestashop-infra
ansible -i ansible/inventory.ini prestashop -m ping
ansible-playbook -i ansible/inventory.ini ansible/playbook.yml
ansible -i ansible/inventory.ini prestashop -b -m file -a "path=/var/www/html owner=www-data group=www-data mode=0755 recurse=no"

### 3. Verify MySQL & TLS Connectivity

Confirm database authentication (`AUTH_OK`) and test TLS connectivity from the VM using PHP PDO over `stdin` (avoiding credentials on the CLI):

set +H
read -rs -p "DB password: " DB_PASS; echo
printf '%s' "$DB_PASS" | ssh -o ConnectTimeout=10 -i ~/.ssh/id_ed25519 nnadozie@prestashop-nnadozie-2026.newzealandnorth.cloudapp.azure.com \
  "timeout 15 php -r '\$pass = stream_get_contents(STDIN); \$opts = [PDO::ATTR_TIMEOUT => 8, PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT => false]; if (file_exists(\"/etc/ssl/certs/ca-certificates.crt\")) { \$opts[PDO::MYSQL_ATTR_SSL_CA] = \"/etc/ssl/certs/ca-certificates.crt\"; } try { \$pdo = new PDO(\"mysql:host=prestashop-mysql-0397f6.mysql.database.azure.com;port=3306;dbname=prestashop;charset=utf8mb4\", \"nnadozie\", \$pass, \$opts); echo \"PDO_TLS_OK\n\"; } catch (Throwable \$e) { echo \"PDO_ERR: \" . \$e->getMessage() . \"\n\"; exit(1); }'"
unset DB_PASS

### 4. Complete Web Installer & Remove `/install`

Because PrestaShop's `DbPDO` path did not wire SSL/CA options the same way Azure's `require_secure_transport` expected during setup:

1. Temporarily set `require_secure_transport` to `OFF` on `prestashop-mysql-0397f6` in Azure Portal (**Server parameters**).
2. Complete the web installer at `http://prestashop-nnadozie-2026.newzealandnorth.cloudapp.azure.com/` and confirm `/var/www/html/app/config/parameters.php` and `/var/www/html/.htaccess` exist.
3. Immediately switch `require_secure_transport` back to `ON`.
4. Delete `/var/www/html/install`:

cd ~/prestashop-infra
ansible -i ansible/inventory.ini prestashop -b -m file -a "path=/var/www/html/install state=absent"

### 5. Post-Install Redirect Check & HTTP Verification

If `/` or `/admin/` returns `302` redirects to `https://` without a port 443 listener:

1. Inspect headers and Apache listeners:

ansible -i ansible/inventory.ini prestashop -m shell -a "curl -sS -I http://127.0.0.1/ | grep -iE 'HTTP/|location:'; ss -tlnp | grep -E ':80|:443'"

2. If keeping the deployment HTTP-only for testing, disable `PS_SSL_ENABLED` and `PS_SSL_ENABLED_EVERYWHERE` in `ps_configuration` (respecting MySQL TLS settings), clear `/var/www/html/var/cache/*`, and re-test in an incognito browser.

---

* **Teardown:** Destroy billable resources after capturing evidence:

cd ~/prestashop-infra
terraform destroy