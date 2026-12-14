Class Holiday.Receipt Extends %Persistent
{
Property Shipment As %String(MAXLEN = 64) [ Required ];
Index ShipmentKey On Shipment [ Unique ];
Property Supplier As %String [ Required ];
Property Warehouse As %String [ Required ];
Property PurchaseOrders As %String(MAXLEN = 4000) [ Required ];
Property Promised As %TimeStamp [ Required ];
Property Received As %TimeStamp [ Required ];
Property Score As %Integer(MINVAL = 0, MAXVAL = 100) [ Required ];
}
