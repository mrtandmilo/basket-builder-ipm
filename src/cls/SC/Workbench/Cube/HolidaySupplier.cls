Class SC.Workbench.Cube.HolidaySupplier Extends %DeepSee.CubeDefinition [ DependsOn = Holiday.Receipt, ProcedureBlock ]
{
XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="HolidaySupplier" displayName="Holiday supplier receipts" sourceClass="Holiday.Receipt" namedFactNums="false">
  <dimension name="SupplierD" type="data" hasAll="true">
    <hierarchy name="H1"><level name="Supplier" sourceProperty="Supplier" factNumber="2"/></hierarchy>
  </dimension>
  <dimension name="WarehouseD" type="data" hasAll="true">
    <hierarchy name="H1"><level name="Warehouse" sourceProperty="Warehouse" factNumber="3"/></hierarchy>
  </dimension>
  <measure name="OnTimePercent" displayName="On-time deliveries (%)" sourceProperty="Score" aggregate="AVG" type="number"/>
</cube>
}
}
