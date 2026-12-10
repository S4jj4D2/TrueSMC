//47 Causal native confirmation hooks: source consumption is independent of order success.
#ifndef TSMC_SCENARIO_EVENTS47_MQH
#define TSMC_SCENARIO_EVENTS47_MQH
void TsScNativeScob47(CTsmcScob *sc,const int i)
  {
   if(sc==NULL || sc.E==NULL || i<0 || i>=ArraySize(sc.E.T)) return;
   for(int side=0;side<2;side++)
     {
      if(!sc.evOn[side] || !sc.evProof9[side]) continue;
      int dir=side==1?1:-1;datetime at=sc.E.T[i]+PeriodSeconds(sc.E.tf);
      int c=TsScOwnerIndex47(sc.E);string event=StringFormat("SC:%d:%d:%I64d",c,dir,(long)at);
      sc.evEvent47[side]=event;
      sc.evSource47[side]=TsScNativeConfirm47(sc.E,sc.evKind9[side],dir,sc.evZt[side],sc.evZb[side],sc.evLv[side],at,event,sc.evTouch9[side]>=0 && sc.evTouch9[side]<ArraySize(sc.E.T)?sc.E.T[sc.evTouch9[side]]+PeriodSeconds(sc.E.tf):0);
     }
  }
// A runs its full warmup before B. Never use A's FINAL active/failed state
// as an earlier B-bar permission. Historical CH is consumption-only, with its
// native causal touch receipt and the already-closed lower-TF high/low prefix.
// It can NEVER send an order or change the current scenario's expected direction.
int TsScHistoricalChConsumption47(CTsmcEngine *lower,CTsmcEngine *owner,const string kind,
                                 const int dir,const double level,const datetime confirmed,
                                 const datetime touch,const string event)
  {
   int c=TsScOwnerIndex47(owner),slot=TsScFamily47(owner,kind,dir);
   if(c<0 || slot<0 || touch<=0 || touch>confirmed) return -1;
   int best=-1;datetime observed=0;
   for(int k=0;k<ArraySize(g_scSources47);k++)
     {
      TsScSource47 src=g_scSources47[k];
      if(src.context!=c || src.slot!=slot || src.dir!=dir || !src.poi || src.obsolete
         || src.observed>=confirmed || src.observed<observed || (src.dead && src.failedAt<=confirmed)) continue;
      if(level!=src.top && level!=src.bot) continue;
      bool failed=false;
      for(int j=lower.cur;j>=0;j--)
        {
         datetime closed=lower.T[j]+PeriodSeconds(lower.tf);if(closed<touch) break;
         if(closed>confirmed) continue;
         if(dir>0?lower.L[j]<src.bot:lower.H[j]>src.top) {failed=true;break;}
        }
      if(!failed) {best=k;observed=src.observed;}
     }
   if(best<0) return -1;
   if(g_scSources47[best].firstConfirmation=="")
     {g_scSources47[best].firstConfirmation=event;g_scSources47[best].firstConfirmedAt=confirmed;g_scSources47[best].confirmations++;g_scPoiConsumed47++;}
   else if(g_scSources47[best].firstConfirmedAt>confirmed)
     {g_scSources47[best].firstConfirmation=event;g_scSources47[best].firstConfirmedAt=confirmed;}
   return g_scSources47[best].firstConfirmation==event?best:-1;
  }
void TsScNativeCh47(CTsmcEngine *e,const int i)
  {
   int c=TsScOwnerIndex47(e);if(c<0 || i<0 || i>=ArraySize(e.T)) return;
   g_scOwners47[c].chSource=-1;g_scOwners47[c].chEvent="";g_scOwners47[c].chTime=0;
   if(!e.trgAny || !e.trgProof9 || e.evBullCH==e.evBearCH || e.trgOwner6==NULL) return;
   int dir=e.evBullCH?1:-1;datetime at=e.T[i]+PeriodSeconds(e.tf);
   if(e.trgOwnerClose6!=at) return;
   string event=StringFormat("CH:%d:%d:%I64d",c,dir,(long)at);
   int id=-1;
   if(at<TimeCurrent()-2*PeriodSeconds(e.tf))
      id=TsScHistoricalChConsumption47(e,e.trgOwner6,e.trgKind9,dir,e.trgLevel9,at,e.trgTouch9,event);
   else id=TsScNativeConfirm47(e.trgOwner6,e.trgKind9,dir,0,0,e.trgLevel9,at,event,e.trgTouch9);
   g_scOwners47[c].chSource=id;g_scOwners47[c].chEvent=event;g_scOwners47[c].chTime=at;
  }
#endif
