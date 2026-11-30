# VastPay for Odoo 20: setup guide

This guide takes you from a fresh install to the first VastPay payment at the
till. It takes about 15 minutes.

Planning a rollout? Start with the [integration guide](integration-guide.md).
For the technical reference (API, models), see the
[module README](../payment_vastpay/README.md).

## Before you start

You need:

| What | Where it comes from |
|---|---|
| Odoo 20, on Odoo.sh or on premise | Odoo Online (SaaS) can't install custom modules |
| A company in **Saudi Arabia** using **SAR** | VastPay only accepts SAR |
| VastPay **Client ID** and **Client Secret** | Your VastPay account (ask your VastPay account manager) |
| A VastPay **Stand ID** (Table ID) for each till | The ID of the VastPay QR stand placed at that till |
| A public **HTTPS** address for your Odoo | VastPay sends payment confirmations here (webhook) |

## How a payment works

1. The cashier picks **VastPay** on the payment screen and presses **Send**.
2. Odoo creates a VastPay invoice and shows a QR code.
3. The customer scans the QR and pays on their phone.
4. VastPay notifies Odoo. Odoo marks the payment line as paid.
5. The cashier presses **Validate**.

Odoo always records the amount it asked for. Card data never touches Odoo.

---

## Step 1: Install the module

1. Copy the `payment_vastpay` folder from the `20.0` branch into your Odoo
   addons path (or add this repository to your Odoo.sh project), then restart
   Odoo.
2. Turn on **Developer mode** (Settings, bottom of the page).
3. Go to **Apps**, click **Update Apps List**, search for **VastPay** and
   click **Activate**. Once installed, the card shows **Learn More** as below.

![VastPay POS Payment app, installed](images/01-install-app.png)

Installing it also installs **Point of Sale** and **Payment**, and creates a
**VastPay** payment method on the existing Points of Sale of the current
company. With several companies, create a VastPay payment method for each
other company by hand (see step 7).

## Step 2: Open the VastPay provider

Go to **Invoicing → Configuration → Online Payments** (**Accounting** if you
have it) and open **VastPay**. It starts in **Test** mode and stays hidden from
the POS until you enter credentials. The **Published / Unpublished** badge is
for website checkout and doesn't matter for the POS.

![VastPay in the payment providers list](images/02-payment-providers.png)

## Step 3: Set Odoo's public address, then enter your credentials

Do this first: saving a change to **Live** or **Use VastPay Staging**
registers the webhook straight away, using whatever address Odoo has at that
moment. In **Settings → Technical →
System Parameters** (developer mode), set `web.base.url` to your public HTTPS
address, for example `https://erp.yourcompany.sa`, and add
`web.base.url.freeze` = `True` so Odoo doesn't overwrite it when someone logs
in through another address.

Then open the provider's **Configuration** tab and fill in:

| Field | What to enter |
|---|---|
| **Client ID** | From VastPay |
| **Client Secret** | From VastPay |
| **Live** (top of the form) | Off while testing (VastPay's test system). On for real payments. |
| **Use VastPay Staging** | Tick it while testing on a staging Odoo. Live off uses VastPay's test system either way; this only makes the webhook use your Odoo's public address. Hidden once Live is on. |
| **PWA Version** | Leave on **Default (pwa)** unless VastPay tells you otherwise |
| **Auto-validate POS order on payment** | Optional, off by default. Validates the POS order by itself once VastPay confirms. |
| **Auto-invoice paid POS order** | Appears when auto-validate is on. Also creates the customer invoice. The till then asks for a customer before it lets you send a VastPay payment. |

Click **Save**.

![Credentials on the Configuration tab](images/03-provider-credentials.png)

## Step 4: Test the connection

Click **Test Connection**. You should see **Connection Successful**.

![Connection successful](images/04-test-connection.png)

If it fails, check the Client ID and Secret, and that **Live** matches the
credentials you were given (test credentials only work with Live off).

## Step 5: Register the webhook

Click **Register Webhook**. If the button already reads **Disable Webhook**
(a Live or Staging change registered it), press **Disable Webhook** and then
**Register Webhook**, so it uses the address you set in step 3. VastPay will now send payment confirmations to
`https://<your-odoo>/payment/vastpay/webhook`. **Webhook Registered** gets
ticked and the button becomes **Disable Webhook**.

![Webhook registered](images/05-register-webhook.png)

To point the webhook at a new address later, change `web.base.url`, then
press **Disable Webhook** and **Register Webhook** again.

If the webhook can't be reached, an open QR still confirms the payment by
checking with VastPay every 60 seconds, just more slowly.

## Step 6: Set the Stand ID on each Point of Sale

Go to **Point of Sale → Dashboard**, open the **⋮** menu on your till, click
**Configure** and enter its **VastPay Stand (Table ID)**. Save.

![VastPay Stand ID on the Point of Sale](images/06-pos-stand-id.png)

Enter the Stand ID exactly as VastPay gave it. Each till needs its own stand:
never put the same Stand ID on two tills.

## Step 7: Check the payment method

Go to **Point of Sale → Configuration → Payment Methods** and open **VastPay**.
Check that:

- **Integration** is **Quick Pay (QR Code)** and **Integrate with** is
  **VastPay**
- **Journal** is set to a **Bank** journal (pick one if it's empty)
- your till is listed under **Point of Sale**

For another company, create a method like this one: **Type** Bank, a Bank
journal, **Integration** Quick Pay (QR Code), **Integrate with** VastPay.

![VastPay payment method](images/07-pos-payment-method.png)

Setup is done.

---

## Taking a payment

**1. Ring up the order** as usual and press **Payment**.

![POS order](images/08-pos-order.png)

**2. Pick VastPay** and press **Send**.

![VastPay payment line ready to send](images/09-select-vastpay.png)

**3. Show the QR to the customer.** They scan it and pay on their phone.

![VastPay QR code](images/10-vastpay-qr.png)

- **Check payment** asks VastPay right away instead of waiting.
- **Close** hides the QR but does **not** cancel the payment. If the customer
  pays later, the line completes when the webhook arrives. If nothing happens,
  press **Retry** on the line: it re-checks the same invoice first, completes
  it if paid, or reopens the same QR if not.
- The QR expires after **5 minutes** if left open: the invoice is cancelled
  and you see "VastPay payment timed out". The line then still reads "QR still
  active". Press **Retry**: it sees the cancelled invoice and shows a new QR.
- To cancel, delete the payment line (the red **×**). Odoo asks VastPay to
  cancel the invoice.
- Keep one open VastPay payment per till at a time.

**4. Once VastPay confirms**, the QR closes and the line shows
**Payment Successful**. Press **Validate**.

![Payment successful](images/11-payment-successful.png)

![Order paid](images/12-order-paid.png)

### Finding a payment later

Each VastPay payment is saved with its VastPay transaction ID, plus the card
brand and last 4 digits when VastPay's gateway provides them
(**Point of Sale → Orders → Payments**).

![VastPay payment record](images/13-payment-record.png)

---

## Going live checklist

- [ ] Live credentials entered, **Live** turned on, **Use VastPay Staging** off
- [ ] **Test Connection** succeeds
- [ ] `web.base.url` is your public HTTPS address and frozen **before** entering credentials
- [ ] **Webhook Registered** ticked (Disable, then Register Webhook if it was registered earlier)
- [ ] Every till has its own **VastPay Stand (Table ID)**
- [ ] One small real payment taken and validated on each till

## Something not working?

See the [operations runbook](operations-runbook.md#troubleshooting). For
network, environments, testing and go-live, see the
[integration guide](integration-guide.md).
