# Basket Builder

## TL;DR

Sam manages the packing shift at CrunchCo Distribution. Basket Builder matches retailer orders to basket recipes, usable inventory, expected deliveries and the time available. **Today’s Tasks** puts the work in order for him. Sam confirms receipts, follows up with suppliers and inspects stock that needs a decision.

## Follow Sam’s Monday shift

1. [Open the Monday dashboard](https://mrtandmilo.github.io/basket-builder-ipm/) on a desktop, tablet or phone. Open **Today’s Tasks** to see how the work fits into Sam’s eight-hour shift. The Monday replay uses Friday’s inventory and assumes no intervening receipts. Changes in the standalone demo stay in that browser.
2. [Watch the narrated Monday walkthrough](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/Basket-Builder-Monday-Walkthrough.mp4) or [download the English captions](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/Basket-Builder-Monday-Walkthrough.srt). If the video downloads, open it in your usual video player. Keep the captions beside the video to use them locally.
3. Open **Supplier delivery performance** to follow an incoming shipment back to the orders that need it. The original promise measures supplier performance. A revised arrival estimate helps Sam plan when the stock will be available.
4. Open **Weather** to trace an outdoor humidity warning. Sam checks the packing room and inspects the affected lots before recording any stock recovered. Open **Waste saved this week** under Inventory to see the estimated value of confirmed recoveries and follow each reference back to its lot.

## Recover six units and see $15.00 in stock value

Open the [Monday dashboard](https://mrtandmilo.github.io/basket-builder-ipm/) in a fresh private window so the example stays separate from your saved shift. Sam flags eight packs for inspection and confirms that six were used in packing.

1. On the dashboard, open **Inventory** and select **LOT-0015** under **Candy Canes (12 ct)**. The lot starts with 10 packs worth an estimated $25.00.
2. Expand **Record disposal risk**. Enter **8** for total units at risk and **Damaged outer carton** for the reason. Select **Record disposal risk** to save.
3. Expand **Confirm recovery**. Enter **6** for **Units recovered**, select **Used in packing**, and enter **PACK-006** as the packing reference. Select **Confirm recovery** to save.
4. Close the lot details. Under **Inventory**, open **Waste saved this week**. Look for **6 units** and **$15.00**. Find **PACK-006** and select **LOT-0015** to check **Recovery history**.

Six packs at the weighted average purchase cost of $2.50 each give **$15.00 in estimated stock value recovered**. The other two flagged packs remain at risk.

## Install and verify the shared warehouse

[Download the complete warehouse source and setup guides](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/Basket-Builder-Warehouse.zip) and extract the ZIP into its own folder. Open `START-HERE.md` there. The full installation uses Git, Python 3.11, Node.js 20 or later and Docker Compose v2 with Linux containers. Allow ports 11972 and 52774 on the host. A first installation needs internet access for the software and the warehouse snapshot.

From the extracted folder, follow **Install the warehouse on Windows or Linux** in `README.md`. The installation runner is `review_live.py`. It loads the data and checks the result. Expect 120 new inventory rows, 16 successful product picks and eight products with no eligible lot. The guide gives the dashboard address, the location of the generated password and the commands to stop and resume the warehouse.

To share one shift across devices, follow `docs/shared-warehouse.md`. Open the same installed warehouse on each device. To check the underlying business rules, see `docs/supplier-performance.md` for delivery scoring, `weather/README.md` for alerts, and `evidence/data-setup-recovery.md` for the snapshot.

### Install just the native classes

This repository also contains the eight-class IPM module. From an SCO terminal with IPM enabled in namespace `SC`, open the IPM prompt and run `install holiday-shift`. For an offline source installation, use `load /path/to/unpacked-project -v` with the path to the unpacked module. Return to the SC terminal and run `write ##class(%Dictionary.CompiledClass).%ExistsId("Holiday.Shift")`. A result of 1 confirms compilation. Repeat with `Holiday.WeatherService`.

## Review the Power BI report

[View the supplier report screenshot](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/powerbi-prairie-crunch.png) or [download the native Power BI project](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/Basket-Builder-Power-BI.zip). Extract the ZIP, keep its folders together and open `powerbi/Basket Builder.pbip` in Power BI Desktop on Windows. For data refresh, install the shared warehouse first and follow `powerbi/README.md` inside the download. The dashboard is where Sam records shift actions. Power BI provides a reporting view of those actions and the underlying warehouse data.

## Technology Bonus Table

A plus marks a claim with supporting evidence. File paths below refer to the [warehouse source download](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/Basket-Builder-Warehouse.zip).

| Bonus Title | Proof | Added |
|---|---|---|
| Build Your Own Dataset | `weather/harrisburg.csv` and `weather/README.md` show how 288 outdoor observations relate to seven warehouse humidity alerts. | + |
| Business Intelligence Visualization | [Power BI project](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/Basket-Builder-Power-BI.zip) and [supplier report screenshot](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/powerbi-prairie-crunch.png). Filter to Prairie Crunch Snacks to inspect receipts due this shift. | + |
| Embedded Python | [Weather service](https://github.com/mrtandmilo/basket-builder-ipm/blob/main/src/cls/Holiday/WeatherService.cls) and `weather/logger-example.edn` show the warehouse observation and logger workflows. | + |
| Docker Container Usage | `compose.yaml`, `START-HERE.md` and `review_live.py` provide the SCO installation and warehouse checks. [Verified installation and dashboard test on Ubuntu](https://github.com/mrtandmilo/basket-builder-ipm/actions/runs/49316296459). | + |
| IPM Package Deployment | [Module manifest](https://github.com/mrtandmilo/basket-builder-ipm/blob/main/module.xml). [Published registry package 0.2.0](https://pm.community.intersystems.com/download/holiday-shift/-/holiday-shift-0.2.0.tgz). The archive contains the manifest and all eight classes. Run `install holiday-shift` at the IPM prompt in `SC`, then use the class checks above. | + |
| Online Demo | [Monday shift dashboard](https://mrtandmilo.github.io/basket-builder-ipm/). Begin with Today’s Tasks. | + |
| Implement an InterSystems Community Idea | [EDN support in IRIS](https://ideas.intersystems.com/ideas/DP-I-144). See `weather/logger-example.edn` and the logger import check in `check_shared_shift.py`. | + |
| Find a Bug in Supply Chain Orchestrator | Two reproducible SCO Workbench dashboard bugs reported: [#105 — column chart omits the top-N disclosure](https://github.com/intersystems-community/sco-bug-reports/issues/105) and [#106 — Diverging Bar drops the second series](https://github.com/intersystems-community/sco-bug-reports/issues/106). [Tested revision, reproduction steps and results](materials/sco-workbench-chart-checks.md). | + |
| Complete the Survey | Microsoft Forms confirmed receipt on 14 December 2026 for the submission identifying the Basket Builder repository. | + |
| First Article on Developer Community | [Which supplier should Sam call?](https://community.intersystems.com/post/planning-packing-shift-basket-builder-which-supplier-should-sam-call). Published on Developer Community. | + |
| Second Article on Developer Community | [Using Basket Builder to turn a humidity alert into a warehouse stock check](https://community.intersystems.com/post/using-basket-builder-turn-humidity-alert-warehouse-stock-check). Published on Developer Community. | + |
| Video | [Sam’s Monday walkthrough](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/Basket-Builder-Monday-Walkthrough.mp4) and [English captions](https://raw.githubusercontent.com/mrtandmilo/basket-builder-ipm/main/materials/Basket-Builder-Monday-Walkthrough.srt). | + |
