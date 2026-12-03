# Installing the module

How to get `payment_vastpay` onto your Odoo, on **Odoo.sh** or on your own
server, and how to update it later. Once it's installed, continue with the
[setup guide](setup-guide.md#step-2-open-the-vastpay-provider).

| Hosting | Supported |
|---|---|
| Odoo.sh | Yes |
| Self-hosted (on premise or your own cloud server) | Yes |
| Odoo Online (SaaS) | No. It can't install custom modules. |

Use the branch that matches your Odoo version: `20.0`, `19.0` or `18.0`. The
repository is public:
`https://github.com/Vast-Menu/vastpay-payment-odoo`

**Finding it in Apps:** turn on **Developer mode** (Settings, bottom of the
page), click **Update Apps List**, then remove the default **Apps** filter in
the search bar before searching **VastPay**. It's a module, not an app, so
that filter hides it.

### Staging safety

When Odoo neutralizes a copy of production (Odoo.sh staging builds, or
`odoo neutralize -d <db>` on your own copy), the module turns Live off and
clears the VastPay credentials and webhook flag. A copy restored by hand
without neutralizing keeps the live credentials. Before anyone opens a till
on any copy, check the provider: turn **Live** off, enter **test** credentials
and **test** Stand IDs, and re-register the webhook with the copy's address.
See [Environments](integration-guide.md#5-environments).

The module needs the Python packages `requests` and `qrcode`. Both ship with
Odoo.sh and the official Odoo packages and Docker images.

---

## Odoo.sh

Odoo.sh builds from your project's GitHub repository. You add this module to
that repository as a **git submodule**.

### 1. Add the submodule

In a clone of your Odoo.sh project repository, on a **development** or
**staging** branch (never straight on production):

```bash
git submodule add -b 20.0 https://github.com/Vast-Menu/vastpay-payment-odoo.git vastpay-payment-odoo
git commit -m "Add VastPay POS payment module"
git push
```

Odoo.sh adds the submodule folder to the addons path by itself. The repository
is public, so no deploy key is needed.

### 2. Install on staging

1. Wait for the branch build to finish in the Odoo.sh dashboard.
2. Open the build, turn on **Developer mode** (Settings, bottom of the
   page), go to **Apps**, click **Update Apps List**, search for **VastPay**
   and click **Activate**.
3. Configure and test it on staging with **test** credentials (see
   [Staging safety](#staging-safety) above and the
   [test plan](integration-guide.md#6-test-plan)).

### 3. Promote to production

1. Merge the staging branch into your production branch (drag it onto
   Production in the dashboard, or merge on GitHub).
2. After the production build, go to **Apps** on production (Developer mode,
   then **Update Apps List** if VastPay isn't listed) and click **Activate**.
3. Enter the **live** credentials and follow
   [Go live](integration-guide.md#7-go-live).

### Updating on Odoo.sh

```bash
git submodule update --remote vastpay-payment-odoo
git commit -am "Update VastPay POS payment module"
git push
```

To move from Odoo 19 to 20 on Odoo.sh, use Odoo.sh's **Upgrade** tab for the
database, and point the submodule at the new branch in the same upgrade
branch:

```bash
git submodule set-branch -b 20.0 vastpay-payment-odoo
git submodule update --remote vastpay-payment-odoo
git commit -am "Switch VastPay module to 20.0"
git push
```

Push to staging first, test, then merge to production. Check the
**Backups** tab has a recent production backup before you merge. Odoo.sh upgrades a
module by itself when its version number changes. If it doesn't, open
**Apps → VastPay POS Payment → Upgrade**. Reload every till afterwards.

---

## Self-hosted server

These steps assume Odoo installed from the official packages on Ubuntu or
Debian, running as the `odoo` user with its config in `/etc/odoo/odoo.conf`.
Adjust the paths for a source install.

### 1. Get the code

```bash
sudo mkdir -p /opt/odoo/custom-addons
sudo git clone -b 20.0 https://github.com/Vast-Menu/vastpay-payment-odoo.git /opt/odoo/custom-addons/vastpay-payment-odoo
sudo chown -R odoo:odoo /opt/odoo/custom-addons
```

No git on the server? Download the `20.0` branch as a ZIP from GitHub,
extract it, and rename the extracted folder (`vastpay-payment-odoo-20.0`) to
`vastpay-payment-odoo` so it matches the path below.

### 2. Add it to the addons path

In `/etc/odoo/odoo.conf`, add the folder to `addons_path` (comma separated,
keep the existing entries):

```ini
[options]
addons_path = /usr/lib/python3/dist-packages/odoo/addons,/opt/odoo/custom-addons/vastpay-payment-odoo
proxy_mode = True
workers = 2
dbfilter = ^your_database$
```

- `proxy_mode = True` when Odoo runs behind nginx or another reverse proxy.
- With `workers` above 0, Odoo serves the websocket (which lets the till
  update the moment VastPay confirms a payment) on port 8072, so the proxy
  must route `/websocket` there. With `workers = 0` it's served on 8069.
- **`dbfilter` is required if the server has more than one database.**
  VastPay's webhook arrives without a login, so Odoo must be able to pick the
  database on its own. Use `^your_database$` for a single database, or
  `^%d$` to match the database to the first part of the hostname
  (`erp.yourcompany.sa` → `erp`). With only one database it's optional.

### 3. Restart and install

```bash
sudo systemctl restart odoo
```

Then in Odoo: turn on **Developer mode** (Settings, bottom of the page), go
to **Apps → Update Apps List**, search **VastPay**, click **Activate**. Or
from the command line, once per database that needs it:

```bash
sudo -u odoo odoo -c /etc/odoo/odoo.conf -d <your_database> -i payment_vastpay --stop-after-init
```

### 4. Reverse proxy (nginx)

VastPay must reach `https://<your-odoo>/payment/vastpay/webhook`, and the till
needs `/websocket`. A minimal nginx config, based on Odoo's reference one. The
`/websocket` block assumes `workers` above 0; with `workers = 0`, drop it and
let `/` handle everything.

```nginx
limit_req_zone $binary_remote_addr zone=vastpay_webhook:1m rate=10r/s;
upstream odoo { server 127.0.0.1:8069; }
upstream odoo_websocket { server 127.0.0.1:8072; }

server {
    listen 80;
    server_name erp.yourcompany.sa;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name erp.yourcompany.sa;
    # ssl_certificate / ssl_certificate_key ...

    proxy_read_timeout 720s;
    proxy_connect_timeout 720s;
    proxy_send_timeout 720s;
    client_max_body_size 64m;

    proxy_set_header X-Forwarded-Host $http_host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header X-Real-IP $remote_addr;

    location /websocket {
        proxy_pass http://odoo_websocket;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        # nginx drops server-level proxy_set_header when a location sets its
        # own, so repeat them here.
        proxy_set_header X-Forwarded-Host $http_host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Real-IP $remote_addr;
    }

    # Each webhook call makes Odoo call VastPay's API: rate-limit it.
    location = /payment/vastpay/webhook {
        limit_req zone=vastpay_webhook burst=20 nodelay;
        proxy_pass http://odoo;
    }

    location / {
        proxy_pass http://odoo;
    }
}
```

Allow outbound HTTPS from the server to `api.vast-pay.com` and
`api-staging.vast-pay.com` (see [Network](integration-guide.md#4-network)).

### Updating on a self-hosted server

Back up the database first (**Settings → Database Manager → Backup**, or
`pg_dump`), then:

```bash
cd /opt/odoo/custom-addons/vastpay-payment-odoo
sudo -u odoo git pull
sudo systemctl stop odoo
sudo -u odoo odoo -c /etc/odoo/odoo.conf -d <your_database> -u payment_vastpay --stop-after-init
sudo systemctl start odoo
```

Run the `-u` line once per database that has the module. Do it on a staging
copy first (neutralize the copy with `odoo neutralize -d <copy>` before
opening it), outside opening hours, and reload every till afterwards.

---

## Docker

Get the code next to your `docker-compose.yml`:

```bash
git clone -b 20.0 https://github.com/Vast-Menu/vastpay-payment-odoo.git
```

With the official `odoo` image, mount the module folder into
`/mnt/extra-addons` (the image's addons path):

```yaml
services:
  odoo:
    image: odoo:20.0
    volumes:
      - ./vastpay-payment-odoo/payment_vastpay:/mnt/extra-addons/payment_vastpay
```

Restart the container, then install from **Apps** (Developer mode, Update
Apps List, Activate), or from the command line:

```bash
docker compose run --rm odoo odoo -d <your_database> -i payment_vastpay --stop-after-init
docker compose restart odoo
```

`docker compose run` goes through the image's entrypoint, which passes the
database host, user and password. A plain `docker exec ... odoo` doesn't, and
fails. The same `dbfilter`, `workers` and nginx rules as a self-hosted server
apply: put them in the container's `odoo.conf` (mount your config folder,
for example `./config:/etc/odoo`) and publish port 8072 to your proxy.

To update, back up the database, pull the repository, then:

```bash
docker compose stop odoo
docker compose run --rm odoo odoo -d <your_database> -u payment_vastpay --stop-after-init
docker compose start odoo
```

---

## Check the install

- **Apps** shows **VastPay POS Payment** as installed, with the version from
  `payment_vastpay/__manifest__.py`.
- **Point of Sale → Configuration → Payment Methods** lists **VastPay**.

Next: [setup guide, step 2](setup-guide.md#step-2-open-the-vastpay-provider).

## Upgrading from Odoo 19

Upgrade the database to Odoo 20 first, then switch to the `20.0` branch and
update the module. See [Upgrading from 19.0](../README.md#upgrading-from-190).
