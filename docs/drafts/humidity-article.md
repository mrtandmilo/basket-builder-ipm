# When should a warehouse manager act on an outdoor humidity reading?

At 04:56 UTC on 20 November, Harrisburg airport reported 88.77% relative humidity. It was the second consecutive high reading near CrunchCo's warehouse. Sam can check the indoor sensor and inspect exposed cookies and candy. An airport observation gives him a reason to check. The warehouse measurement determines what he does with stock.

## When to open and close an alert

In this example two readings at or above 85%, no more than 90 minutes apart, open a weather issue. The first recovery reading below 80% closes it. The thresholds are demo settings. At 85% or 86% the warehouse team should see the same outstanding action each hour. Missing readings interrupt the opening sequence. Only an actual recovery reading can close an existing weather issue.

On 20 November that recovery arrived at 13:56 UTC, when outdoor humidity fell to 73.05%. The warehouse had one alert to follow for those nine hours. The ID includes the reporting station and opening time, so Sam can trace the action to its weather reports.

![Hourly outdoor humidity on 20 November. The issue opened at 04:56 UTC at 88.77% and closed at 13:56 UTC at 73.05%.](../../evidence/humidity-excursion.png)

The 12:56 reading is the interesting one. At 81.99%, it falls below the opening threshold but remains above the recovery threshold. The warehouse still has an open issue. An hour later, 73.05% satisfies the recovery rule. Separate thresholds keep a small fluctuation around 85% from closing and reopening the same issue.

## What happens when yesterday’s readings arrive again?

The Harrisburg file contains 288 hourly observations. SCO receives the warehouse, station, time and humidity for each one and works out when to open or close an issue. Seven wet spells met the rule.

Weather feeds can repeat a report. The service recognises a reading it has already seen and keeps the original issue. After a second pass through all 288 readings, the dashboard still showed seven closed issues. The last reading was 69.72% at 23:56 UTC on 1 December. Showing the date matters on a dashboard that also displays stock for 11 December.

To try the replay yourself, run these commands from the project folder.

```sh
python weather/build_replay.py
python -m unittest test_weather -v
```

The first command rebuilds the file from the Harrisburg airport observations. The second checks how the rules handle high readings, missing observations and recovery.

In the native SCO warehouse dashboard, choose the 20 November 04:56 UTC opening time and select **View warehouse issue**. The result shows the warehouse ID, outdoor readings, issue status and resolution time. The separate 11 December inventory date stays visible so a historical weather alert cannot be confused with today’s picking decision.

![The native warehouse dashboard with the supplier pivot and linked humidity issue](../../evidence/native-warehouse-dashboard.png)

## What does Sam do on the Day shift?

In Basket Builder’s 11 December opening snapshot, **Today’s tasks → Check packing-room conditions** asks Sam to inspect any affected stock. The Weather tile labels the latest airport observation as outdoors and shows its timestamp, 1 December at 23:56 UTC. The 20 November chart explains the historical warning. To decide what to do with goods in the warehouse on 11 December, Sam needs a packing-room reading and an assessment of the actual lots.

Sam records the outcome against the open action. Waste saved counts the units recorded as recovered. In the separate live acceptance test, six of eight at-risk units were recovered. The total rose by six and held after a duplicate retry, reload and container replacement. That test demonstrates how an actual recovery is counted. No recovered quantity can be inferred from the airport data alone.

[Reproduce the warehouse check](../../check_shared_shift.py) · [Harrisburg weather source](https://mesonet.agron.iastate.edu/request/download.phtml?network=PA_ASOS).
