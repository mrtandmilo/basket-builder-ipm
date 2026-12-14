Class SC.Workbench.Cube.HolidayWeather Extends %DeepSee.CubeDefinition [ DependsOn = Holiday.Humidity, ProcedureBlock ]
{
XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="HolidayWeather" displayName="Warehouse outdoor humidity" sourceClass="Holiday.Humidity">
  <dimension name="LatestD" type="data" hasAll="true">
    <hierarchy name="H1"><level name="Latest" sourceProperty="IsLatest" factNumber="2"/></hierarchy>
  </dimension>
  <measure name="Humidity" displayName="Outdoor relative humidity (%)" sourceProperty="RH" aggregate="MAX" type="number"/>
</cube>
}
}
