# Integration guide

For the people planning and running the rollout: what to collect, what the
network needs, how to test, and how to go live and roll back safely.

For click-by-click screens, use the [setup guide](setup-guide.md).

## 1. Rollout at a glance

| Phase | Owner | Done when |
|---|---|---|
| 1. Collect details | Project lead + VastPay | Everything in [section 2](#2-collect-these-first) is in hand |
| 2. Prepare Odoo | IT / Odoo admin | Requirements in [section 3](#3-odoo-requirements) are met |
| 3. Install and configure on **staging** | IT / Odoo admin | Test Connection succeeds and Webhook Registered is ticked |
| 4. Test | IT + one store | Every case in [section 6](#6-test-plan) passes |
| 5. Go live | IT + store manager | Live credentials in place and one real payment per till validated |
| 6. Hand over | Project lead | Store staff trained, [operations runbook](operations-runbook.md) shared |

Do phases 3 and 4 on a staging copy of your Odoo, not production.

## 2. Collect these first

| Item | From | Used for |
|---|---|---|
| Client ID and Client Secret (**test**) | VastPay | Staging setup and testing |
| Client ID and Client Secret (**live**) | VastPay | Production, at go-live only |
| Test and live **Stand IDs** (Table IDs), one per till | VastPay | Each Point of Sale is linked to its own physical QR stand |
| Public HTTPS address of each Odoo (staging and production) | Your IT | Webhook registration |
| A till list: branch, POS name, Stand ID | Store ops | Configuration and the go-live check |
| How VastPay refunds are requested and recorded | VastPay + finance | Refunds can't be made from the till ([runbook](operations-runbook.md#refunds)) |

**Security:** treat the Client Secret like a password. Share it through a
password manager, never by email or chat. In Odoo it's only visible to
administrators (`base.group_system`).

## 3. Odoo requirements

| Requirement | Why |
|---|---|
| Odoo **20** (or 18 / 19 with the matching branch), on Odoo.sh or self-hosted | Odoo Online can't install custom modules. How to install: [installation guide](installation.md). |
| Company in **Saudi Arabia**, Points of Sale in **SAR** | VastPay refuses other currencies |
| **Point of Sale** and **Payment** apps (installed automatically) | |
| A **Bank** journal | VastPay payments post to it like card payments |
| Python `qrcode` package | Draws the QR. It ships with the official Odoo images and Odoo.sh. |
| Odoo reachable at a public **HTTPS** address, `web.base.url` set to it and `web.base.url.freeze = True` | VastPay sends the webhook there. Without the freeze, Odoo rewrites `web.base.url` when an admin logs in through another address. |
| **Websocket** (`/websocket`) routed through your reverse proxy | Pushes the webhook result to the till instantly |

On premise behind nginx or similar: set `proxy_mode = True` and route
`/websocket` to Odoo's gevent port (8072 by default). Odoo.sh already does
this. Without it, an open QR still confirms through 60-second polling, but a
closed QR only completes when the cashier presses **Retry**.

**Multi-company:** the install creates the VastPay payment method for the
current company only. Create one per extra company by hand (see
[setup guide, step 7](setup-guide.md#step-7-check-the-payment-method)).

## 4. Network

| Direction | From | To | Purpose |
|---|---|---|---|
| Outbound HTTPS 443 | Odoo server | `api.vast-pay.com` (live), `api-staging.vast-pay.com` (test) | Create, check and cancel invoices. Register the webhook. |
| Inbound HTTPS 443 | VastPay | `https://<your-odoo>/payment/vastpay/webhook` (POST) | Payment confirmations |
| Customer's phone | Customer | `pwa*.vast-pay.com` (live `pwa` / `pwa-v2`, test `pwa-staging` / `pwa-v2-staging`) | The customer pays here. Nothing goes through Odoo. |

The webhook has no signature check. It can't mark anything paid by itself:
Odoo treats each call only as a "something changed" signal and re-reads the
invoice from VastPay's API before changing a payment. Because each call
triggers an outbound API call, rate-limit the route at your proxy. If you
allow-list inbound traffic, ask VastPay for their webhook source addresses.

## 5. Environments

| Live | Use VastPay Staging | VastPay API | Webhook goes to |
|---|---|---|---|
| Off | Off | Test | Local Docker tunnel if present, else `web.base.url` |
| Off | On | Test | `web.base.url`. Use this on a staging Odoo. |
| On | (hidden) | **Production** | `web.base.url` |

Saving a change to Live or Use VastPay Staging (with credentials set)
re-registers the webhook by itself, using the current `web.base.url`. So set
and freeze `web.base.url` **before** entering credentials. Changing
`web.base.url` later doesn't update VastPay: press **Disable Webhook**, then
**Register Webhook**.

**Risk: copying production to staging.** When Odoo neutralizes the copy
(Odoo.sh staging builds, or `odoo neutralize -d <db>` on your own copy), the
module turns Live off and clears the VastPay credentials and webhook flag. A
copy that isn't neutralized keeps the live credentials, the Live switch and
the live Stand IDs. Either way, before anyone opens a till on the copy: check
Live is off, enter the test credentials and test Stand IDs, and register the
webhook with the staging address.

## 6. Test plan

Run each case on staging with test credentials. Expected results assume
**Auto-validate POS order on payment** is off (the default).

| # | Case | Steps | Expected |
|---|---|---|---|
| 1 | Connection | Provider → Test Connection | "Connection Successful" |
| 2 | Webhook | Provider → Register Webhook (or Disable, then Register, if already registered) | Webhook Registered ticked |
| 3 | Happy path | Order → Payment → VastPay → Send → pay on phone | QR closes within seconds, line shows **Payment Successful**, Validate works |
| 4 | Webhook down | Set `web.base.url` to a wrong address, Disable + Register Webhook, repeat case 3. Restore afterwards. | QR still confirms within about 60 s through polling |
| 5 | Close QR, customer pays anyway | Send → Close → customer pays | Line completes when the webhook arrives. With the webhook down, **Retry** completes it without a second charge. |
| 6 | Cancel | Send → delete the payment line (red ×) | Odoo asks VastPay to cancel. Check with VastPay that the invoice is cancelled. |
| 7 | Timeout | Send → leave the QR open 5 minutes → Retry | "VastPay payment timed out", line reads "Transaction cancelled". Retry shows a new QR. |
| 8 | Order changed after Send | Send → Close → Back → change the order → Payment | Notice that the pending VastPay payment was cancelled, line removed. Add VastPay again and Send for the new total. |
| 9 | Wrong currency | A Point of Sale whose currency isn't SAR | Refused: "VastPay only supports SAR" |
| 10 | Record check | Point of Sale → Orders → Payments | VastPay transaction ID present. Card brand and last 4 shown when the gateway provides them. |
| 11 | Each till | Repeat case 3 once per Point of Sale | Every till uses its own Stand ID |
| 12 | Auto-validate (if you'll use it) | Turn it on, repeat case 3 | Order validates by itself. With Auto-invoice on, the till first asks for a customer. |

## 7. Go live

1. On production: set and freeze `web.base.url` to the production HTTPS
   address.
2. Install the module, enter the **live** Client ID and Secret, turn **Live**
   on and save. Then **Test Connection**, and make sure **Webhook Registered**
   is ticked (if not, press **Register Webhook**).
3. Set the live **Stand ID** on every Point of Sale (from the till list).
4. Take one small real payment on each till and validate it.
5. Hand the [operations runbook](operations-runbook.md) to store managers and
   support.

### Rollback (stop VastPay)

1. Ask cashiers to finish or delete every open VastPay payment.
2. **Archive** the provider. This also disables the webhook on VastPay.
   VastPay disappears from each till when it reloads. Other payment methods
   keep working.

Don't just turn Live off: VastPay stays on the tills and starts calling the
test API with live credentials. Don't archive with QRs still open: an archived
provider checks payments against the test API, so a customer who pays an open
QR afterwards won't be confirmed in Odoo (find it later through VastPay
support and reconciliation).

To restore: unarchive, check Live, and press **Register Webhook** if
**Webhook Registered** isn't ticked. Reload the tills.

## 8. Upgrades

| Change | How |
|---|---|
| New module version, same Odoo version | Pull the branch, run `odoo -d <db> -u payment_vastpay --stop-after-init`, restart, reload every till |
| Odoo 19 to 20 | Upgrade the database first, then switch to the `20.0` branch. See [Upgrading from 19.0](../README.md#upgrading-from-190). |

Always upgrade staging first and repeat test cases 3, 5 and 6.

## 9. Security and compliance notes

- **No card entry in Odoo.** Customers pay on VastPay's hosted page. Odoo
  receives VastPay's invoice data and stores only the card brand and last 4
  digits (when provided), the transaction ID and the status.
- Credentials are stored on the provider and readable by administrators only.
- POS users can create and track VastPay payments. Only POS managers can
  delete tracking records.
- The webhook never trusts its own body. Every status is re-read from
  VastPay's API.
- Server logs contain full webhook bodies (VastPay invoice data). Treat log
  exports as internal and share them only with VastPay support.

## 10. Support

Collect these before contacting VastPay support:

- Odoo version and module version (Apps → VastPay POS Payment)
- POS name and Stand ID
- The **Payment Transaction ID** from the payment (or the order reference)
- Time of the attempt, and the server log lines containing `VastPay`
