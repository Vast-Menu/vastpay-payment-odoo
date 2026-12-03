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
2. Open the build, go to **Apps**, click **Update Apps List**, search for
   **VastPay** and click **Activate**.
3. Configure and test it on staging (see the
   [integration guide](integration-guide.md#6-test-plan)). Staging builds use
   a neutralized copy of production, so use **test** credentials there.

### 3. Promote to production

1. Merge the staging branch into your production branch (drag it onto
   Production in the dashboard, or merge on GitHub).
2. After the production build, go to **Apps** on production and click
   **Activate** on VastPay.
3. Enter the **live** credentials and follow
   [Go live](integration-guide.md#7-go-live).

### Updating on Odoo.sh

```bash
git submodule update --remote vastpay-payment-odoo
git commit -am "Update VastPay POS payment module"
git push
```

Push to staging first, test, then merge to production. Odoo.sh upgrades a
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

No git on the server? Download the `20.0` branch as a ZIP from GitHub and
extract it to the same folder.

### 2. Add it to the addons path

In `/etc/odoo/odoo.conf`, add the folder to `addons_path` (comma separated,
keep the existing entries):

```ini
[options]
addons_path = /usr/lib/python3/dist-packages/odoo/addons,/opt/odoo/custom-addons/vastpay-payment-odoo
proxy_mode = True
workers = 2
```

- `proxy_mode = True` when Odoo runs behind nginx or another reverse proxy.
- `workers` above 0 starts the websocket server on port 8072, which lets the
  till update the moment VastPay confirms a payment.

### 3. Restart and install

```bash
sudo systemctl restart odoo
```

Then in Odoo: **Apps → Update Apps List**, search **VastPay**, click
**Activate**. Or from the command line:

```bash
sudo -u odoo odoo -c /etc/odoo/odoo.conf -d <your_database> -i payment_vastpay --stop-after-init
```

### 4. Reverse proxy (nginx)

VastPay must reach `https://<your-odoo>/payment/vastpay/webhook`, and the till
needs `/websocket`. A minimal nginx server block:

```nginx
upstream odoo { server 127.0.0.1:8069; }
upstream odoo_websocket { server 127.0.0.1:8072; }

server {
    listen 443 ssl;
    server_name erp.yourcompany.sa;
    # ssl_certificate / ssl_certificate_key ...

    proxy_set_header X-Forwarded-Host $http_host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header X-Real-IP $remote_addr;

    location /websocket {
        proxy_pass http://odoo_websocket;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }

    location / {
        proxy_pass http://odoo;
    }
}
```

Allow outbound HTTPS from the server to `api.vast-pay.com` and
`api-staging.vast-pay.com` (see [Network](integration-guide.md#4-network)).

### Updating on a self-hosted server

```bash
cd /opt/odoo/custom-addons/vastpay-payment-odoo
sudo -u odoo git pull
sudo -u odoo odoo -c /etc/odoo/odoo.conf -d <your_database> -u payment_vastpay --stop-after-init
sudo systemctl restart odoo
```

Do it on a staging copy first. Reload every till afterwards.

---

## Docker

With the official `odoo` image, mount the module folder into
`/mnt/extra-addons` (the image's addons path):

```yaml
services:
  odoo:
    image: odoo:20.0
    volumes:
      - ./vastpay-payment-odoo/payment_vastpay:/mnt/extra-addons/payment_vastpay
```

Restart the container, then install from **Apps** as above. To update, pull
the repository, run `odoo -u payment_vastpay --stop-after-init` in the
container (or Apps → Upgrade), and restart it.

---

## Check the install

- **Apps** shows **VastPay POS Payment** as installed, with the version from
  `payment_vastpay/__manifest__.py`.
- **Point of Sale → Configuration → Payment Methods** lists **VastPay**.

Next: [setup guide, step 2](setup-guide.md#step-2-open-the-vastpay-provider).

## Upgrading from Odoo 19

Upgrade the database to Odoo 20 first, then switch to the `20.0` branch and
update the module. See [Upgrading from 19.0](../README.md#upgrading-from-190).
