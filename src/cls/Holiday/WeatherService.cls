Include %occStatus
Class Holiday.WeatherService Extends Ens.BusinessService
{
Parameter ADAPTER = "";

/// Configure this service in the fresh review instance's SC production.
ClassMethod Configure() As %Status
{
    Set name=##class(Ens.Director).GetActiveProductionName()
    If name="" { Quit $$$ERROR($$$GeneralError,"No configured SC production") }
    Set prod=##class(Ens.Config.Production).%OpenId(name)
    If '$IsObject(prod) { Quit $$$ERROR($$$GeneralError,"Cannot open "_name) }
    Set item=prod.FindItemByConfigName("Holiday Weather")
    Set sc=$$$OK
    If '$IsObject(item) {
        Set item=##class(Ens.Config.Item).%New()
        Set item.Name="Holiday Weather",item.ClassName="Holiday.WeatherService",item.Enabled=1,item.PoolSize=0
        Do prod.Items.Insert(item)
        Set sc=prod.%Save()
    }
    Quit:$$$ISERR(sc) sc
    Quit ##class(Ens.Director).UpdateProduction()
}

/// Read a fresh export from the registered service. Four fields only; replay labels stay outside IRIS.
ClassMethod Replay() As %Status
{
    Set sc=##class(Ens.Director).CreateBusinessService("Holiday Weather",.service)
    Quit:$$$ISERR(sc) sc
    Set stream=##class(%Stream.FileCharacter).%New()
    Set sc=stream.LinkToFile("/weather/observations.csv")
    Quit:$$$ISERR(sc) sc
    Quit service.ProcessInput(stream)
}

Method OnProcessInput(pInput As %Stream.Object, Output pOutput As %RegisteredObject) As %Status
{
    Set sc=$$$OK
    Try {
        Set header=pInput.ReadLine()
        If header'="warehouse,station,observed_utc,relative_humidity_pct" { Throw ##class(%Exception.General).%New("Unexpected weather header") }
        While 'pInput.AtEnd {
            Set line=pInput.ReadLine()
            Continue:line=""
            Set sc=..Ingest(line)
            $$$ThrowOnError(sc)
        }
    } Catch ex { Set sc=ex.AsStatus() }
    Quit sc
}

/// ISO-8601 UTC validation and elapsed minutes run in IRIS Embedded Python.
ClassMethod Gap(now As %String, prior As %String) As %Integer [ Language = python ]
{
    from datetime import datetime, timedelta
    from math import ceil
    stamp = datetime.fromisoformat(now)
    if stamp.utcoffset() != timedelta(0):
        raise ValueError("UTC observation required")
    if not prior:
        return 91
    elapsed = (stamp - datetime.fromisoformat(prior)).total_seconds()
    if elapsed <= 0:
        return -1
    return ceil(elapsed / 60)
}

ClassMethod Ingest(line As %String) As %Status
{
    Set sc=$$$OK
    Lock +^HolidayWeatherLock("MDT"):5
    If '$Test { Quit $$$ERROR($$$GeneralError,"Weather import busy") }
    TSTART
    Try {
        Set warehouse=$Piece(line,",",1),station=$Piece(line,",",2),stamp=$Piece(line,",",3),rh=$Piece(line,",",4)
        If (warehouse'="LOC-WARE-001")!(station'="MDT")!($Length(line,",")'=4) { Throw ##class(%Exception.General).%New("Invalid weather row") }
        If rh'="",(rh'?1.3N1"."1.2N)&&(rh'?1.3N) { Throw ##class(%Exception.General).%New("Invalid humidity") }
        If rh'="",((rh<0)!(rh>100)) { Throw ##class(%Exception.General).%New("Humidity outside 0-100") }
        Set found=##class(Holiday.Humidity).ByTimeOpen(stamp)
        If $IsObject(found) {
            If ((rh="")'=(found.RH=""))!((+rh)'=(+found.RH)) { Throw ##class(%Exception.General).%New("Conflicting weather row") }
        } Else {
            Set prior="",streak=0,episode="",event="observe"
            &sql(SELECT TOP 1 %ID INTO :prior FROM Holiday.Humidity WHERE IsLatest=1)
            If SQLCODE<0 { Throw ##class(%Exception.General).%New("Previous weather read failed") }
            Set priorTime=""
            If prior'="" {
                Set prev=##class(Holiday.Humidity).%OpenId(prior)
                Set priorTime=prev.ObservedUTC,streak=prev.Streak
                If prev.EventName'="close" { Set episode=prev.Episode }
                Set prev.IsLatest=0,sc=prev.%Save()
                $$$ThrowOnError(sc)
            }
            Set gap=..Gap(stamp,priorTime)
            If gap<0 { Throw ##class(%Exception.General).%New("Out-of-order observation "_stamp) }
            If gap>90 { Set streak=0 }
            Set streak=$Select((rh'="")&&(rh>=85):streak+1,1:0)
            If rh="" { Set event="missing" }
            If (episode="")&&(streak=2) {
                Set episode=station_"-"_$Translate($Extract(stamp,1,16),"-:","")_"Z",event="open"
                Set issue=##class(SC.Data.Issue).%New()
                Set issue.uid=episode,issue.status="open",issue.severity=2
                Set issue.triggerType="KPI",issue.triggerObjectId="HolidayWarehouseHumidity"
                Set issue.impactedObjectType="Location",issue.impactedObjectId=warehouse
                Set issue.description="Check indoor humidity at "_warehouse_". Outdoor RH "_rh_"% at "_stamp
                Set sc=issue.%Save()
                $$$ThrowOnError(sc)
            } ElseIf (episode'="")&&(rh'="")&&(rh<80) {
                Set event="close"
                &sql(SELECT %ID INTO :issueId FROM SC_Data.Issue WHERE uid=:episode)
                If SQLCODE'=0 { Throw ##class(%Exception.General).%New("Missing humidity issue "_episode) }
                Set issue=##class(SC.Data.Issue).%OpenId(issueId)
                Set issue.status="closed",issue.resolutionNote="Outdoor RH recovered to "_rh_"% at "_stamp
                Set sc=issue.%Save()
                $$$ThrowOnError(sc)
            }
            Set obs=##class(Holiday.Humidity).%New()
            Set obs.ObservedUTC=stamp,obs.RH=rh,obs.Station=station,obs.EventName=event,obs.Episode=episode,obs.Streak=streak,obs.IsLatest=1
            Set sc=obs.%Save()
            $$$ThrowOnError(sc)
        }
        TCOMMIT
    } Catch ex { TROLLBACK 1 Set sc=ex.AsStatus() }
    Lock -^HolidayWeatherLock("MDT")
    Quit sc
}
}
