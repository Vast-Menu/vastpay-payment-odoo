# VastPay for Odoo: documentation

Everything a merchant's tech and operations teams need to take VastPay QR
payments in Odoo Point of Sale.

| You are | Read | Time |
|---|---|---|
| **Project lead**, planning the rollout | [Integration guide](integration-guide.md): checklist, phases, sign-off | 10 min |
| **IT / Odoo admin**, installing and configuring | [Integration guide](integration-guide.md), [Installation](installation.md) (Odoo.sh, self-hosted, Docker), then [Setup guide](setup-guide.md) | 30 min |
| **Store manager / ops**, running it day to day | [Setup guide: taking a payment](setup-guide.md#taking-a-payment), then [Operations runbook](operations-runbook.md) | 10 min |
| **Support**, handling an issue | [Operations runbook](operations-runbook.md) | as needed |

## The integration at a glance

```
 Cashier (Odoo POS)            Odoo server                    VastPay
 ──────────────────            ───────────                    ───────
 Pick VastPay, Send  ───────►  create invoice  ─────────────►  POST /invoices
 QR shown on screen  ◄───────  QR for the PWA link  ◄─────────  invoice id
                                                               Customer scans QR,
                                                               pays on their phone
 Line turns "paid"   ◄───────  re-fetch invoice  ◄── webhook ── payment confirmed
 Cashier: Validate             (60 s polling while the QR is open)
```

- Odoo records the amount it requested. VastPay handles the card side.
- No card is entered in Odoo. Odoo stores only the transaction ID, status and,
  when VastPay provides them, the card brand and last 4 digits.
- SAR only, Saudi Arabia only.

## Versions

| Odoo | Branch |
|---|---|
| 20 | `20.0` |
| 19 | `19.0` |
| 18 | `18.0` |

Screenshots in these guides are from Odoo 20. Menus on 18 and 19 are close
but not identical.
