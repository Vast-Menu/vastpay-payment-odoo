# VastPay for Odoo 20: setup guide

This guide takes you from a fresh install to the first VastPay payment at the
till. It takes about 15 minutes.

For the technical reference (API, models, environments), see the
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
   click **Activate**.

![Install the VastPay POS Payment app](images/01-install-app.png)

Installing it also installs **Point of Sale** and **Payment**, and creates a
**VastPay** payment method on your existing Points of Sale.

## Step 2: Open the VastPay provider

Go to **Invoicing → Configuration → Online Payments** (**Accounting** if you
have it) and open **VastPay**. It starts in **Test** mode and stays hidden from the POS until you
enter credentials.

![VastPay in the payment providers list](images/02-payment-providers.png)

## Step 3: Enter your credentials

Open the **Configuration** tab and fill in:

| Field | What to enter |
|---|---|
| **Client ID** | From VastPay |
| **Client Secret** | From VastPay |
| **Live** (top of the form) | Off while testing. Turn it on for real payments. |
| **Use VastPay Staging** | Only when VastPay asks you to test on their staging system |
| **PWA Version** | Leave on **Default (pwa)** unless VastPay tells you otherwise |
| **Auto-validate POS order on payment** | Optional. Closes the order on its own once VastPay confirms payment. |

Click **Save**.

![Credentials on the Configuration tab](images/03-provider-credentials.png)

## Step 4: Test the connection

Click **Test Connection**. You should see **Connection Successful**.

![Connection successful](images/04-test-connection.png)

If it fails, check the Client ID and Secret, and that **Live** matches the
credentials you were given (test credentials only work with Live off).

## Step 5: Register the webhook

Click **Register Webhook**. VastPay will now send payment confirmations to
`https://<your-odoo>/payment/vastpay/webhook`, and **Webhook Registered** gets
ticked.

![Webhook registered](images/05-register-webhook.png)

The address comes from Odoo's `web.base.url` system parameter. It must be your
public HTTPS address, not `localhost`. If the webhook can't be reached, the POS
still confirms payments by checking with VastPay every 60 seconds, just more
slowly.

## Step 6: Set the Stand ID on each Point of Sale

Go to **Point of Sale → Dashboard**, open the **⋮** menu on your till, click
**Configure** and enter its **VastPay Stand (Table ID)**. Save.

![VastPay Stand ID on the Point of Sale](images/06-pos-stand-id.png)

Each branch or till has its own stand. Use the ID of the stand placed at that
till.

## Step 7: Check the payment method

Go to **Point of Sale → Configuration → Payment Methods** and open **VastPay**.
Check that:

- **Integration** is **Quick Pay (QR Code)** and **Integrate with** is
  **VastPay**
- **Journal** is set to a **Bank** journal (pick one if it's empty)
- your till is listed under **Point of Sale**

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
- **Close** hides the QR but does **not** cancel the payment. The customer can
  still pay, and the line completes when VastPay confirms.
- To cancel, delete the payment line (the red **×**). That also cancels the
  invoice at VastPay.

**4. Once VastPay confirms**, the QR closes and the line shows
**Payment Successful**. Press **Validate**.

![Payment successful](images/11-payment-successful.png)

![Order paid](images/12-order-paid.png)

### Finding a payment later

Each VastPay payment is saved with its VastPay transaction ID, the card brand
and the card's last 4 digits (**Point of Sale → Orders → Payments**).

![VastPay payment record](images/13-payment-record.png)

---

## Going live checklist

- [ ] Live credentials entered, **Live** turned on, **Use VastPay Staging** off
- [ ] **Test Connection** succeeds
- [ ] `web.base.url` is your public HTTPS address, then **Register Webhook**
- [ ] Every till has its own **VastPay Stand (Table ID)**
- [ ] One small real payment taken and validated on each till

## Troubleshooting

| Problem | Fix |
|---|---|
| VastPay isn't shown in the POS | Enter both Client ID and Secret, make sure the provider isn't archived, then reload the POS. |
| "currency" or "SAR" error at payment | The POS must use SAR. VastPay doesn't accept other currencies. |
| Test Connection fails | Wrong credentials, or Live doesn't match the credentials (test vs live). |
| QR shows, but the payment takes about a minute to confirm | The webhook isn't reaching Odoo. Check `web.base.url` is public HTTPS, then press **Register Webhook** again. |
| Customer paid but the QR was closed | Leave the line in place. It completes when VastPay confirms. |
| Upgrading from Odoo 19 | See [Upgrading from 19.0](../README.md#upgrading-from-190). |
