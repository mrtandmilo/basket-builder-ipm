Include %occStatus

Class Holiday.Shift Extends %CSP.REST
{

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/openapi.json" Method="GET" Call="OpenAPI"/>
  <Route Url="/logger/edn" Method="POST" Call="LoggerEDN"/>
  <Route Url="/reports/deliveries" Method="GET" Call="DeliveryReport"/>
  <Route Url="/state" Method="GET" Call="GetState"/>
  <Route Url="/state" Method="POST" Call="PutState"/>
  <Route Url="/decisions" Method="GET" Call="Decisions"/>
  <Route Url="/items/:item/next-lot" Method="GET" Call="NextLot"/>
</Routes>
}

/// Describe this installed warehouse service from its compiled IRIS route map.
ClassMethod OpenAPI() As %Status
{
    Set %response.ContentType = "application/json"
    Try {
        Set sc=##class(%REST.API).GetWebRESTApplication($Namespace,"/csp/holiday-shift",.spec)
        $$$ThrowOnError(sc)
        Set spec.info.title="Basket Builder warehouse API"
        Set spec.basePath="/csp/holiday-shift"
        Set spec.securityDefinitions={"warehouseLogin":{"type":"basic"}}
        Set spec.security=[{"warehouseLogin":[]}]
        Set route=spec.paths.%Get("/items/{item}/next-lot")
        Set op=route.%Get("get")
        Set op.summary="Find the next eligible lot for a catalogue item"
        Set op.description="11 December 2026 snapshot at LOC-WARE-001. Requires positive stock and expiry on or after 2 January 2027. This lookup does not reserve inventory."
        Set op.produces=["application/json"]
        Set op.responses={
            "200":{"description":"Eligible lot with earliest expiry","schema":{"type":"object","required":["productId","snapshotDate","lotId","locationId","quantity","unit","expiresAt"],"properties":{"productId":{"type":"string"},"snapshotDate":{"type":"string","format":"date"},"lotId":{"type":"string"},"locationId":{"type":"string"},"quantity":{"type":"number"},"unit":{"type":"string"},"expiresAt":{"type":"string","description":"Warehouse-local expiry timestamp"}}}},
            "404":{"description":"No eligible lot for this item","schema":{"type":"object","required":["productId","snapshotDate","error"],"properties":{"productId":{"type":"string"},"snapshotDate":{"type":"string","format":"date"},"error":{"type":"string","enum":["no_eligible_lot"]}}}},
            "500":{"description":"Inventory query failed"}
        }
        Set route=spec.paths.%Get("/decisions"),op=route.%Get("get")
        Set op.summary="Open the warehouse decision panel",op.produces=["text/html"]
        Set route=spec.paths.%Get("/openapi.json"),op=route.%Get("get")
        Set op.summary="Download the installed service description",op.produces=["application/json"]
        Write spec.%ToJSON()
    } Catch ex {
        Set %response.Status="500 Internal Server Error"
        Write "{""error"":""service_description_unavailable""}"
    }
    Quit $$$OK
}

/// Optimistic concurrency for the shared Harrisburg shift. The receipt and the state commit together.
ClassMethod PutState() As %Status
{
    Set %response.ContentType="application/json"
    Do %response.SetHeader("Cache-Control","no-store")
    If $Piece(%request.ContentType,";",1)'="application/json" {
        Set %response.Status="415 Unsupported Media Type" Write "{}" Quit $$$OK
    }
    Set valid=1,phase="json"
    Try {
        Set input={}.%FromJSON(%request.Content)
        Set phase="revision"
        Set token=input.operation,base=input.base,doc=input.state
        If (token'?32.32AN)||(base'?1.N)||(input.%GetTypeOf("base")'="number") { Throw ##class(%Exception.General).%New("Invalid revision or operation") }
        For field="weather","profiles","risks" {
            Set phase=field
            If doc.%GetTypeOf(field)'="object" { Throw ##class(%Exception.General).%New(field) }
        }
        For field="samples","checks","outcomes" {
            Set phase=field
            If doc.%GetTypeOf(field)'="array" { Throw ##class(%Exception.General).%New(field) }
        }
        Set phase="state_stream",stream=##class(%Stream.TmpCharacter).%New()
        Do doc.%ToJSON(stream)
        Do stream.Rewind()
        Set phase="report",projection=input.report
        If (projection.%GetTypeOf("suppliers")'="object")||(projection.%GetTypeOf("shipments")'="array") { Throw ##class(%Exception.General).%New("Invalid reporting projection") }
        Set report=##class(%Stream.TmpCharacter).%New()
        Do projection.%ToJSON(report)
        Do report.Rewind()
    } Catch ex {
        Set valid=0
    }
    If 'valid { Set %response.Status="400 Bad Request" Write "{""error"":""invalid_state_"_phase_"""}" Quit $$$OK }
    Lock +^HolidayShiftState("lock"):5
    If '$Test { Set %response.Status="503 Service Unavailable" Write "{}" Quit $$$OK }
    Try {
        Set rev=+$Get(^HolidayShiftState("revision"))
        If $Data(^HolidayShiftState("operation",token)) {
            Set rev=^HolidayShiftState("operation",token)
        } ElseIf rev'=base {
            Set %response.Status="409 Conflict"
        } Else {
            TSTART
            Kill ^HolidayShiftState("body")
            Set n=0
            While 'stream.AtEnd {
                Set n=n+1,^HolidayShiftState("body",n)=stream.Read(16000)
            }
            Kill ^HolidayShiftState("report")
            Set n=0 While 'report.AtEnd { Set n=n+1,^HolidayShiftState("report",n)=report.Read(16000) }
            Set rev=rev+1,^HolidayShiftState("revision")=rev,^HolidayShiftState("operation",token)=rev
            TCOMMIT
        }
        Write "{""revision"":"_rev_"}"
    } Catch ex {
        If $TLevel { TROLLBACK }
        Set %response.Status="500 Internal Server Error" Write "{}"
    }
    Lock -^HolidayShiftState("lock")
    Quit $$$OK
}

ClassMethod GetState() As %Status
{
    Set %response.ContentType="application/json",%response.CharSet="utf-8"
    Do %response.SetHeader("Cache-Control","no-store")
    Lock +^HolidayShiftState("lock"):5
    If '$Test { Set %response.Status="503 Service Unavailable" Write "{}" Quit $$$OK }
    Try {
        Set rev=+$Get(^HolidayShiftState("revision"))
        If $Get(%request.Data("since",1))=rev {
            Set %response.Status="204 No Content"
        } Else {
            Write "{""revision"":"_rev_",""state"":"
            If rev=0 { Write "null" } Else {
                Set n=0 For { Set n=$Order(^HolidayShiftState("body",n)) Quit:n=""  Write ^HolidayShiftState("body",n) }
            }
            Write "}"
        }
    } Catch ex {
        Set %response.Status="500 Internal Server Error"
    }
    Lock -^HolidayShiftState("lock")
    Quit $$$OK
}

/// Serve SCO receipt facts and the shipment forecast committed with Sam's latest shift.
ClassMethod DeliveryReport() As %Status
{
    Set %response.ContentType="application/json",%response.CharSet="utf-8"
    Do %response.SetHeader("Cache-Control","no-store")
    Try {
        Set st=##class(%SQL.Statement).%New(),st.%SelectMode=1
        Set sc=st.%Prepare("SELECT Shipment,Supplier,Promised,Received,Score FROM Holiday.Receipt ORDER BY Shipment")
        $$$ThrowOnError(sc)
        Set rs=st.%Execute(),history=[]
        If rs.%SQLCODE<0 { Throw ##class(%Exception.General).%New(rs.%Message) }
        While rs.%Next(.sc) {
            Set r={},r.shipment=rs.%GetData(1),r.supplier=rs.%GetData(2),r.promised=rs.%GetData(3),r.received=rs.%GetData(4)
            Set r.status=$Select(rs.%GetData(5)=100:"On time",1:"Late")
            Do history.%Push(r)
        }
        $$$ThrowOnError(sc)
        Lock +^HolidayShiftState("lock"):5
        If '$Test { Set %response.Status="503 Service Unavailable" } Else {
            Set rev=+$Get(^HolidayShiftState("revision"))
            If $Data(^HolidayShiftState("report",1)) {
                Set stream=##class(%Stream.TmpCharacter).%New(),n=0
                For { Set n=$Order(^HolidayShiftState("report",n)) Quit:n=""  Do stream.Write(^HolidayShiftState("report",n)) }
                Do stream.Rewind()
            } Else {
                Set stream=##class(%Stream.FileCharacter).%New(),stream.TranslateTable="UTF8"
                Set sc=stream.LinkToFile("/dashboard/delivery-baseline.json")
                $$$ThrowOnError(sc)
            }
            Lock -^HolidayShiftState("lock")
            Write "{""revision"":"_rev_",""history"":"
            Write history.%ToJSON()
            Write ",""operations"":"
            While 'stream.AtEnd { Write stream.Read(16000) }
            Write "}"
        }
    } Catch ex {
        Lock -^HolidayShiftState("lock")
        Set %response.Status="500 Internal Server Error" Write "{""error"":""report_unavailable""}"
    }
    Quit $$$OK
}

/// Read an EDN vector of packing-room observations using Embedded Python.
ClassMethod ParseLoggerEDN(text As %String) As %String [ Language = python ]
{
    import sys, json, math
    from collections.abc import Mapping, Sequence
    from datetime import datetime
    from decimal import Decimal
    if "/warehouse-python" not in sys.path:
        sys.path.insert(0,"/warehouse-python")
    from edn_format import Keyword, loads_all
    try:
        values=loads_all(text)
        if len(values)!=1 or not isinstance(values[0],Sequence) or isinstance(values[0],(str,bytes)) or not 1<=len(values[0])<=1500:
            raise ValueError()
        rows=[]
        for row in values[0]:
            if not isinstance(row,Mapping):
                raise ValueError()
            stamp,device,temp,rh=(row[Keyword(k)] for k in ("observed-utc","device-id","temperature-c","humidity-pct"))
            if not isinstance(stamp,str) or not stamp.endswith("Z") or not isinstance(device,str) or not 1<=len(device.strip())<=45:
                raise ValueError()
            dt=datetime.strptime(stamp,"%Y-%m-%dT%H:%M:%SZ")
            if any(isinstance(v,bool) or not isinstance(v,(int,float,Decimal)) or not math.isfinite(v) for v in (temp,rh)) or not 0<=rh<=100:
                raise ValueError()
            rows.append([dt.strftime("%Y-%m-%dT%H:%M:%SZ"),device.strip(),float(temp),float(rh)])
        return json.dumps(rows,allow_nan=False)
    except Exception:
        return ""
}

ClassMethod LoggerEDN() As %Status
{
    Set %response.ContentType="application/json",%response.CharSet="utf-8"
    If $Piece(%request.ContentType,";",1)'="application/edn" {
        Set %response.Status="415 Unsupported Media Type" Write "{}" Quit $$$OK
    }
    If %request.Content.Size>250000 { Set %response.Status="413 Payload Too Large" Write "{}" Quit $$$OK }
    Set result=..ParseLoggerEDN($ZConvert(%request.Content.Read(250001),"I","UTF8"))
    If result="" { Set %response.Status="422 Unprocessable Entity" Write "{""error"":""invalid_logger_readings""}" } Else { Write result }
    Quit $$$OK
}

ClassMethod Decisions() As %Status
{
    Set %response.ContentType = "text/html",%response.CharSet="utf-8"
    Set stream=##class(%Stream.FileCharacter).%New()
    Set stream.TranslateTable="UTF8"
    Set sc=stream.LinkToFile("/dashboard/decisions.html")
    Quit:$$$ISERR(sc) sc
    While 'stream.AtEnd { Write stream.Read(8192) }
    Quit $$$OK
}

ClassMethod NextLot(item As %String) As %Status
{
    Set %response.ContentType = "application/json"
    Set body = {}
    Set body.productId = item
    Set body.snapshotDate = "2026-12-11"
    Try {
        Set stmt = ##class(%SQL.Statement).%New()
        Set stmt.%SelectMode = 1
        Set sql = "SELECT TOP 1 uid, siteLocationId, quantity, quantityUom, expirationDate FROM SC_Data.ProductInventory "
        Set sql = sql_"WHERE productId = ? AND siteLocationId = ? AND quantity > 0 "
        Set sql = sql_"AND expirationDate >= {ts '2027-01-02 00:00:00'} ORDER BY expirationDate, uid"
        Set sc = stmt.%Prepare(sql)
        $$$ThrowOnError(sc)
        Set rs = stmt.%Execute(item,"LOC-WARE-001")
        If rs.%SQLCODE < 0 { Throw ##class(%Exception.General).%New(rs.%Message) }
        If rs.%Next(.sc) {
            Set body.lotId = rs.%GetData(1)
            Set body.locationId = rs.%GetData(2)
            Do body.%Set("quantity",rs.%GetData(3),"number")
            Set body.unit = rs.%GetData(4)
            Set body.expiresAt = rs.%GetData(5)
        } Else {
            $$$ThrowOnError(sc)
            Set %response.Status = "404 Not Found"
            Set body.error = "no_eligible_lot"
        }
    } Catch ex {
        Set %response.Status = "500 Internal Server Error"
        Set body = {"error":"inventory_query_failed"}
    }
    Write body.%ToJSON()
    Quit $$$OK
}
}
