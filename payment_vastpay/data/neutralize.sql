-- Run by Odoo when a database copy is neutralized (Odoo.sh staging, `odoo neutralize`):
-- a copy must never use the live VastPay merchant credentials or webhook.
UPDATE payment_provider
   SET vastpay_client_id = NULL,
       vastpay_client_secret = NULL,
       vastpay_access_token = NULL,
       vastpay_webhook_registered = FALSE
 WHERE code = 'vastpay';
