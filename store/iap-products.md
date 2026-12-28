# In-app products (coins)

Create these as **consumable** products with the same IDs in App Store Connect
(Monetization > In-App Purchases) and Play Console (Monetize > Products > In-app products).
The app (lib/billing/coin_store.dart) reads the price from the store, so set prices there.

| Product ID | Coins credited | Suggested India price | Reference name |
|---|---|---|---|
| umigo.coins.100 | 100 | ₹10 tier | 100 coins |
| umigo.coins.600 | 630 | ₹59 tier | 600 coins + 30 bonus |
| umigo.coins.1200 | 1,280 | ₹119 tier | 1,200 coins + 80 bonus |
| umigo.coins.3000 | 3,300 | ₹299 tier | 3,000 coins + 300 bonus |
| umigo.coins.6000 | 6,750 | ₹589 tier | 6,000 coins + 750 bonus |
| umigo.coins.12000 | 13,800 | ₹1,149 tier | 12,000 coins + 1,800 bonus |

## Umigo Premium (auto-renewing subscriptions)

Create one subscription group "Umigo Premium" with these IDs. The app shows the plans on
phones only when the store returns all three.

| Product ID | Period | Bonus coins | Suggested India price |
|---|---|---|---|
| umigo.premium.weekly | 1 week | 100 | ₹99 |
| umigo.premium.monthly | 1 month | 500 | ₹299 |
| umigo.premium.yearly | 1 year | 7,000 | ₹2,499 |

Before release, the backend must handle renewals, expiry and Restore purchases for these.

Apple needs a review screenshot of the Buy coins screen for each product, and the
Paid Apps agreement + tax + bank must be active. Add licence testers in Play Console
(Settings > License testing) and Sandbox testers in App Store Connect to test without paying.

Coins are consumables, so there is nothing to "restore" (R11 applies to subscriptions
and permanent unlocks only). Every purchase is completed/acknowledged right away, so Play
does not auto-refund after 3 days. Server-side receipt checks come with the NestJS backend.

Creator payouts (diamonds -> money) are not in-app purchases and stay outside the stores.
