//353 UI ONLY: compact setup description. Never creates signals, positions or exits.
#ifndef TSMC_PANEL_TEXT353_MQH
#define TSMC_PANEL_TEXT353_MQH
string PzLine353(const bool automatic,const bool closed,const bool stale,const bool hasSetup,
                 const int stage,const int side,const string entryTf)
  {
   string mode=automatic?"AUTO":"MANUAL";
   string text;
   if(closed)text=mode+" | MARKET CLOSED";
   else if(!hasSetup || stage<=0 || stage>3)text=mode+" | WAIT SETUP";
   else if(stale)text=mode+" | OLD SETUP";
   else
     {
      string direction=side>0?"BUY":(side<0?"SELL":"--");
      string phase=stage==1?"WAIT "+entryTf+" CH":(stage==2?"ENTRY CHECK":"ENTRY/PENDING");
      text=mode+" | "+direction+" | "+phase;
     }
   StringReplace(text,"\r"," ");StringReplace(text,"\n"," ");StringReplace(text,"\t"," ");
   if(StringLen(text)>36)text=StringSubstr(text,0,33)+"...";
   return text;
  }
#endif
