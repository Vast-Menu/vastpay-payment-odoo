# Operations runbook

For store managers, cashier supervisors and support. How VastPay behaves at
the till, what to do when something looks wrong, and how to find and
reconcile payments.

## At the till

| What the cashier sees | Meaning | Do |
|---|---|---|
| **Payment request pending** + **Send** | VastPay line added, nothing sent yet | Press **Send** |
| QR dialog | Invoice is live, waiting for the customer | Customer scans and pays. **Check payment** asks VastPay right away. |
| **Waiting for card** | Invoice is live at VastPay | Wait. The QR expires after 5 minutes. |
| **QR still active, waiting for customer** + **Retry** | The QR was closed, the invoice may still be paid | Press **Retry**. It re-checks the same invoice first: completes it if paid, reopens the QR if still open (5 more minutes), or shows a new QR if it expired. |
| "VastPay payment timed out", then **Transaction cancelled** + **Retry** | The QR was open 5 minutes and the invoice was cancelled | Press **Retry** for a new QR if the customer still wants to pay |
| **Payment Successful** | VastPay confirmed the payment | Press **Validate** |
| "Customer required" | Auto-invoice is on | Pick a customer, then press **Send** |

Rules:

- **Close** hides the QR. It does **not** cancel the payment.
- **Deleting the payment line** (red ×) asks VastPay to cancel the invoice.
  Before deleting, press **Retry** once to make sure the customer hasn't
  already paid.
- If the order changes after **Send**, the unpaid invoice is cancelled and
  the VastPay line is removed with a notice. Pick **VastPay** again and press
  **Send** for the new total.
- Reopening an order's payment screen also re-checks its VastPay lines, so a
  payment made while the QR was closed shows up there too.
- Keep one open VastPay payment per till at a time. All payments at a till
  share its stand.
- Never press **Force done** on a VastPay line. It marks the line paid without
  any VastPay confirmation.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| VastPay button missing on the till | Credentials not set, provider archived, or the method isn't on this till | Check the provider (Client ID and Secret, not archived) and that the till is listed on the VastPay payment method. Reload the till. |
| "VastPay only supports SAR" | That Point of Sale's currency isn't SAR | Set the Point of Sale to SAR |
| "No VastPay Stand (Table ID) configured" | The till has no Stand ID | Set **VastPay Stand (Table ID)** on that Point of Sale |
| "Could not connect to VastPay" or "VastPay error" | Wrong credentials, Live doesn't match the credentials, or the server can't reach VastPay | Run **Test Connection** on the provider. Ask IT to check outbound HTTPS to `api.vast-pay.com`. |
| Customer says they paid, till still waiting | Webhook not reaching Odoo | Press **Check payment** (QR open) or **Retry** (QR closed). Ask IT to check `web.base.url`, then **Disable Webhook** and **Register Webhook**. |
| A new invoice was created on Retry although the customer had paid | The status check failed (network) when Retry was pressed | Delete the new line, then check the old payment with VastPay support before charging again. |
| Customer paid, but the line was deleted or another method was used | Payment arrived after the cashier gave up | Don't charge again. Note the time and till, and ask VastPay support to find and refund the payment. |
| Customer was charged twice | Rare | Validate the order once. Give VastPay support the till, time and amount so they can find and refund the duplicate. |

## Refunds

The till can't refund through VastPay (VastPay only takes payments from
Odoo). For a refund:

1. Find the original payment and its **Payment Transaction ID** (below).
2. Ask VastPay to refund it, quoting the transaction ID.
3. Record the refund in Odoo the way your finance team decided at rollout
   (for example a POS refund paid with a dedicated "VastPay refund" bank
   method).

## Finding a payment

**Point of Sale → Orders → Payments**, then search by order or amount. Each
VastPay payment shows:

- **Payment Transaction ID**: the VastPay invoice ID. Quote it to VastPay support.
- **Card's Brand** and **Card Number (Last 4 Digit)**: when VastPay's gateway
  provides them
- **VastPay Payment Method**: the gateway VastPay used

## Daily reconciliation

1. Close the POS sessions as usual.
2. In **Point of Sale → Orders → Payments**, filter by Payment Method
   **VastPay** and the day. Export the list.
3. Match it with VastPay's report by **Payment Transaction ID**. Odoo shows
   the amount the till requested. VastPay's settlement can differ (fees,
   cashback), so compare against the invoice total, not the net settled amount.
4. Raise anything that's in one list but not the other with VastPay support.

## Emergency: stop VastPay now

Follow [Rollback in the integration guide](integration-guide.md#rollback-stop-vastpay):
finish open VastPay payments, then archive the provider (this also disables
the webhook) (Invoicing → Configuration → Online Payments → VastPay → ⚙ Actions →
Archive). Tills drop VastPay when they reload. Cash and other methods keep
working.

## For IT: logs

Every VastPay event is logged by the `odoo.addons.payment_vastpay` logger,
and each line contains `VastPay`. Logs include webhook bodies, so share them
only with VastPay support.

| Log line | Meaning |
|---|---|
| `VastPay webhook received` | VastPay called the webhook |
| `VastPay: webhook processed for invoice <id> -> paid` | Webhook handled. Status re-read from VastPay. |
| `VastPay: no tracking record for webhook` | Webhook for an invoice this Odoo didn't create (wrong environment or old invoice) |
| `paid; auto-validate disabled, leaving POS order ...` | Payment recorded. The cashier validates. |
| `VastPay: cancel failed` | Odoo couldn't cancel an invoice at VastPay. Check it with VastPay support. |
| `VastPay: error processing webhook` | Followed by a traceback. Send it to support. |
