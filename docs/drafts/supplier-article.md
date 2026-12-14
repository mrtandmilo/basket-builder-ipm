# Which supplier should Sam call before packing?

On Friday 11 December, Sam opens **Supplier delivery performance → Due this shift**. Thirteen shipments appear. Filtering to Prairie Crunch Snacks leaves two. One of them carries candy canes for three retailer orders due today. That gives Sam a reason to check this delivery even though the supplier’s original promise is still two days away.

| Retailer order due 11 December | Candy Canes (12 ct) needed from this shipment |
| --- | ---: |
| Main Street Market | 2 packs |
| Lakeview Supermarket | 4 packs |
| Riverbend Pharmacy | 2 packs |

The retailers ordered finished baskets. Basket Builder used the basket recipes to calculate the ingredient quantities. Across 916 outstanding baskets, the recipes call for 6,176 units. Eligible lots cover 3,643. Incoming shipments are expected to cover 2,525 before the relevant packing day. The remaining eight packs are on the Prairie Crunch shipment expected at 09:00 on 11 December, against an original promise of 09:00 on 13 December. The shipment contains 117 open candy-cane packs. Eight are allocated to the three orders due today. The other 109 are allocated to orders due from 12 to 19 December.

Sam needs to check when those eight packs will actually be available to pick. The source gives an ETA and leaves the packing cut-off unspecified. Once the goods arrive, Sam can record the receipt and lot. If they will arrive too late, he can assess whether to ask the supplier to release stock earlier. A purchase request needs a residual requirement after eligible stock, incoming shipments, open purchase orders and competing orders are accounted for. The opening allocation found zero residual units.

![Native Power BI Desktop supplier page after filtering to Prairie Crunch Snacks](../../evidence/powerbi-prairie-crunch.png)

*The Power BI Desktop report uses the opening SCO snapshot. The supplier filter shows both Prairie Crunch receipts due this shift.*

## One delivery, one vote

A shipment can contain several purchase-order lines. Joining the shipment header directly to its lines and taking the percentage over that result would give large shipments more votes. In CrunchCo's data the join produces 2,602 delivered lines, of which 1,564 belong to on-time shipments. That gives 60.1%. Counting each receipt once gives 994 of 1,667, or 59.6%.

The home tile looks at deliveries completed this week through Friday 11 December. Of those, 28 of 138 arrived by the original promise (20.3%). The 59.6% above covers the full receipt history.

We group the lines by shipment and keep a link to each purchase order, so Sam can look up a late delivery. A warehouse receipt counts as on time when its actual arrival is at or before the supplier's committed arrival. The snapshot ends on 11 December. The 110 shipments still in transit do not yet have an actual arrival and stay outside the rate.

![On-time receipts for six suppliers, from North Pole Confections at 169 of 304 to Cocoa Ridge Chocolatiers at 185 of 276. Golden Oven Bakery delivered 165 of 292 on time.](../../evidence/supplier-receipts.png)

Golden Oven delivered 165 of 292 shipments on time (56.5%). Its rate is close to North Pole’s. To find out which supplier to call this morning, Sam follows the stock allocated to each order due to ship.

## Trace one late delivery

Run `python fetch_data.py` and then `python supplier.py --supplier SUP-0001`. Look for North Pole’s delivery promised for 28 November at 09:00. It arrived on 3 December at 09:00, five days late. The output includes the purchase order if you want to follow up with the supplier.

## The result in SCO

The HolidaySupplier cube has one row per delivered shipment. North Pole made the promised arrival time on 169 of 304 deliveries, or 55.6%.

Each receipt carries a score of 100 for an on-time delivery and 0 for a late delivery. Averaging those scores gives a percentage. To inspect the rows behind the KPI, run this query in namespace `SC` after installing Basket Builder.

```sql
SELECT Supplier, COUNT(*) AS Delivered, AVG(Score) AS OnTimePct
FROM Holiday.Receipt
GROUP BY Supplier
ORDER BY OnTimePct
```

## What happens when a supplier revises the ETA?

In the 11 December example, Sam chases a shipment originally promised for 8 December at 09:00. The supplier now expects delivery on 11 December at 14:00. Sam records the new ETA and a noon follow-up. After he reloads the dashboard, the shipment appears under **Due this shift** with both dates visible.

At 13:00 Sam records the first 100 units. The shipment still has 400 units open. The weekly figure stays at **28 on time out of 138 completed deliveries**. When Sam records the remaining 400, the shipment leaves the open queue and the figure changes to **28 out of 139**. The supplier beat the revised ETA by an hour and missed the original promise by three days and four hours. Two receipts completed one late delivery.

Sam can now use the updated quantities to plan packing. When he next reviews supplier performance, the December 8 promise is still the date used to score this shipment. [Reproduce the warehouse check](../../check_basket_orders.py) · [CrunchCo source data](https://github.com/isc-chlangle/sc-developer-contest-setup)
