# Console tour: the commercial layer

A short tour of the pages that cover pricing, billing, capacity and tenancy. Each one is a **preview**. The notes under each name say what the page does today and what it does not do, so you can judge it before you rely on it.

Screenshots are on the [project site](https://zyvorai.github.io/zynera-public/#console). They come from a development install with no data yet, so counts show `0` or a dash. A dash means "not measured". A `0` means "measured, and the answer was none".

| Page | What it does | What it does not do |
|---|---|---|
| **Rate card** | Holds sell prices per 1M tokens and per GPU-hour or GPU-minute, by region and tier. Flags a model that is used with no rate. | It does not guess a price. A model with no rate shows a dash, never `$0`. |
| **Charged at request time** (on the Rate card page) | Shows what each request was charged when it was served, kept apart from usage re-priced at today's rates. | A request served with no rate has an unknown charge, so it is not counted as free. |
| **Invoices** | Builds draft invoices from rate-card usage and snapshots the rates on each one. Exports CSV. | It is a draft and export ledger. It collects no payment and pushes nothing to Stripe or WHMCS. GPU minutes on an invoice are entered by the caller, not recorded automatically. |
| **GPU pools** | A catalogue of shared, dedicated and secure GPU tiers, each linked to a rate. An admin can apply a shared tier as a time-slicing policy. | The overcommit ratio is declared intent. No scheduler or admission control enforces it. |
| **Branding and resellers** | White-label name, logo and accent per tenant, with a reseller hierarchy up to three levels deep. | Advisory only. It gates no quota, billing or access, and a custom domain provisions no DNS or TLS. |
| **Regions and residency** | Declared regions and the data-residency tags each one claims. | Advisory metadata. Nothing enforces workload placement from it yet. |
| **Notifications and webhooks** | Sends signed POST requests to a URL you own when platform events happen, with a delivery log and a Test button. | Delivery is best-effort: 5 second timeout, no redirects, up to 3 retries. It is not exactly-once. |
| **Capacity marketplace** | A catalogue of GPU capacity that tenants offer, with an enquiry inbox for sellers. | Listings are enquiries only. Payment and provisioning happen outside Zynera. |

## Webhook events

`rate_card.changed`, `invoice.finalized`, `region.changed`, `capacity.inquiry` and `test.ping` are sent today. `quota.exceeded` and `alert.fired` can be selected but are not sent yet.

Back to [the README](../README.md).
