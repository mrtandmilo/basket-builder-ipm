Class Holiday.Humidity Extends %Persistent
{
Property ObservedUTC As %String [ Required ];
Index ByTime On ObservedUTC [ Unique ];
Property RH As %Numeric(SCALE = 2);
Property Station As %String;
Property Episode As %String;
Property EventName As %String;
Property Streak As %Integer;
Property IsLatest As %Integer;
}
