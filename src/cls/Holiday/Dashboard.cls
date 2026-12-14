Class Holiday.Dashboard Extends %DeepSee.UserLibrary.Container
{
XData Contents [ XMLNamespace = "http://www.intersystems.com/deepsee/library" ]
{
<items>
  <pivot xmlns="http://www.intersystems.com/deepsee/library" name="Supplier performance" folderName="Holiday Shift" shared="true" cubeName="HolidaySupplier" autoExecute="true">
    <rowLevel spec="[SupplierD].[H1].[Supplier].Members" text="Supplier"/>
    <columnLevel spec="[Measures].[OnTimePercent]" text="On-time receipts (%)"/>
  </pivot>
  <dashboard xmlns="http://www.intersystems.com/deepsee/library" name="Warehouse shift" folderName="Holiday Shift" shared="true" public="false" gridRows="10" gridCols="12" showTitleBar="true" snapTo="true" snapGrid="true" canResize="true" canModify="true">
    <widget name="ShiftDecisions" type="portlet" subtype="Holiday.ShiftPortlet" title="Basket Builder" top="12" left="12" width="920" height="840" homeRowL="0" homeColL="0" colSpanL="9" rowSpanL="10"/>
    <widget name="SupplierPerformance" type="pivot" subtype="pivot" title="On-time receipts by supplier (%)" top="12" left="948" width="360" height="840" dataSource="Holiday Shift/Supplier performance.pivot" homeRowL="0" homeColL="9" colSpanL="3" rowSpanL="10"/>
  </dashboard>
</items>
}
}
