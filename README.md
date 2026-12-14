# Basket Builder SCO package

This package installs the eight warehouse classes in namespace SC. The full Basket Builder source includes the data loader, gateway and dashboard.

In an SCO terminal with IPM enabled for SC, open the IPM prompt and run `load /path/to/unpacked-project -v`. Return to the SC terminal and run `write ##class(%Dictionary.CompiledClass).%ExistsId("Holiday.Shift")`. A result of 1 confirms the class was compiled. Repeat with `Holiday.WeatherService` to check the observation service.

[Open the Monday dashboard](https://basket-builder-monday-shift.plaincarrot32.chatgpt.site)
