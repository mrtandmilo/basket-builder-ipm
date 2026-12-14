Class Holiday.ShiftPortlet Extends %DeepSee.Component.Portlet.abstractPortlet
{
Method %DrawHTML()
{
    &html<<iframe title="Basket Builder" src="/csp/holiday-shift/decisions" style="width:100%;height:100%;min-height:540px;border:0;"></iframe>>
}
ClassMethod %OnGetPortletName() As %String
{
    Quit "Basket Builder"
}
}
