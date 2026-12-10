//55 Native entry-TF confirmation receipt + immutable per-EVENT target expiry.
// No orders, risk changes or post-fill position management in this ledger.
#ifndef TSMC_CONFIRMED55_MQH
#define TSMC_CONFIRMED55_MQH
struct TsEntryReceipt55
  {
   int source,typ,dir;
   bool bound61,activeAtBind61;
   CTsmcScob *scob61;CTsmcEngine *trigger61;
   int side61,k61,c61,epoch61,origin61;
   datetime cut61;
   double top61,bot61;
   string invalid61;
   string event;
   double stop,target;
   datetime confirmed,scanBar,hit;
   bool canceled,filled,historyReady;
  };
TsEntryReceipt55 g_entry55[];
int g_entryScope55=-1;
bool TsEntryIndex55(const int id) {return id>=0 && id<ArraySize(g_entry55);}
void TsEntryInit55() {ArrayResize(g_entry55,0);g_entryScope55=-1;}
void TsEntryCancel55(const int id) {if(TsEntryIndex55(id)) g_entry55[id].canceled=true;}
void TsEntryFill55(const int id) {if(TsEntryIndex55(id)) g_entry55[id].filled=true;}
//61 The native confirmation owns expiry. A visible/hidden drawing is NOT an order.
bool TsEntryConfirmationLive61(const int id)
  {
   if(!TsEntryIndex55(id) || !g_entry55[id].bound61) return false;
   int d=g_entry55[id].side61;
   if(g_entry55[id].typ==6)
     {
      CTsmcScob *sc=g_entry55[id].scob61;
      if(CheckPointer(sc)==POINTER_INVALID || CheckPointer(sc.E)==POINTER_INVALID || sc.E!=g_entry55[id].trigger61 || sc.E.tf!=InpEntryTF || sc.E.tradeCut9!=g_entry55[id].cut61)
        {g_entry55[id].invalid61="SCOB_OWNER_RESET";return false;}
      if(g_entry55[id].c61<0 || g_entry55[id].c61>=ArraySize(sc.E.T) || sc.E.CloseTime(g_entry55[id].c61)!=g_entry55[id].confirmed)
        {g_entry55[id].invalid61="SCOB_IDENTITY_CHANGED";return false;}
      if(!g_entry55[id].activeAtBind61)
        {
         //3.20 source-shared/same-bar retired confirmation may still execute immediately,
         // but MUST NOT become an indefinite delayed order with no active native SCOB.
         bool immediate=TimeCurrent()==g_entry55[id].confirmed && sc.evOn[d]
            && sc.evC[d]==g_entry55[id].c61 && sc.evK[d]==g_entry55[id].k61;
         if(!immediate) g_entry55[id].invalid61="NO_ACTIVE_SCOB_FOR_DELAY";
         return immediate;
        }
      bool active=sc.sSt[d]!=0 && sc.sK[d]==g_entry55[id].k61 && sc.sC[d]==g_entry55[id].c61;
      if(!active) g_entry55[id].invalid61="SCOB_ENDED_REACTED_REPLACED_OR_CONVERTED";
      return active; // sHid is presentation ONLY; first touch alone does not expire an active SCOB.
     }
   if(g_entry55[id].typ==7)
     {
      CTsmcEngine *trigger=g_entry55[id].trigger61;
      if(CheckPointer(trigger)==POINTER_INVALID || trigger.tf!=InpEntryTF || trigger.tradeCut9!=g_entry55[id].cut61
         || trigger.mTrend!=g_entry55[id].dir || trigger.scobBreak11>g_entry55[id].confirmed
         || trigger.idmBorn17!=g_entry55[id].epoch61
         || (g_entry55[id].dir>0?trigger.mLBar:trigger.mHBar)!=g_entry55[id].origin61)
        {g_entry55[id].invalid61="OWN_TRIGGERED_CH_LEG_ENDED_OR_REPLACED";return false;}
      return true; // own native CH leg, never a sibling/unrelated SCOB or nine-vote filter.
     }
   return false;
  }
bool TsEntryAttachScob61(const int id,CTsmcScob *sc)
  {
   if(!TsEntryIndex55(id) || g_entry55[id].typ!=6 || CheckPointer(sc)==POINTER_INVALID || CheckPointer(sc.E)==POINTER_INVALID || sc.E.tf!=InpEntryTF) return false;
   if(g_entry55[id].bound61) return g_entry55[id].scob61==sc && TsEntryConfirmationLive61(id);
   int d=g_entry55[id].dir>0?1:0,c=sc.evC[d],k=sc.evK[d];
   if(!sc.evOn[d] || !sc.evProof9[d] || sc.evSource47[d]!=g_entry55[id].source || sc.evEvent47[d]!=g_entry55[id].event || c<0 || c>=ArraySize(sc.E.T) || k<0 || k>=ArraySize(sc.E.T)
      || sc.E.CloseTime(c)!=g_entry55[id].confirmed || !TsScPrice47(sc.evScTop10[d]) || !TsScPrice47(sc.evScBot10[d]) || sc.evScTop10[d]<=sc.evScBot10[d]) return false;
   g_entry55[id].bound61=true;g_entry55[id].scob61=sc;g_entry55[id].trigger61=sc.E;g_entry55[id].side61=d;g_entry55[id].c61=c;g_entry55[id].k61=k;
   g_entry55[id].cut61=sc.E.tradeCut9;g_entry55[id].top61=sc.evScTop10[d];g_entry55[id].bot61=sc.evScBot10[d];
   g_entry55[id].activeAtBind61=sc.sSt[d]!=0 && sc.sK[d]==k && sc.sC[d]==c;
   return TsEntryConfirmationLive61(id);
  }
bool TsEntryAttachCh61(const int id,CTsmcEngine *trigger)
  {
   if(!TsEntryIndex55(id) || g_entry55[id].typ!=7 || CheckPointer(trigger)==POINTER_INVALID || trigger.tf!=InpEntryTF
      || trigger.evBullCH==trigger.evBearCH || (g_entry55[id].dir>0?!trigger.evBullCH:!trigger.evBearCH)) return false;
   if(trigger.cur<0 || trigger.cur>=ArraySize(trigger.T) || trigger.CloseTime(trigger.cur)!=g_entry55[id].confirmed) return false;
   if(trigger.idmBorn17<0 || (g_entry55[id].dir>0?trigger.mLBar:trigger.mHBar)<0) return false;
   if(g_entry55[id].bound61) return g_entry55[id].trigger61==trigger && TsEntryConfirmationLive61(id);
   g_entry55[id].bound61=true;g_entry55[id].trigger61=trigger;g_entry55[id].cut61=trigger.tradeCut9;
   g_entry55[id].epoch61=trigger.idmBorn17;g_entry55[id].origin61=g_entry55[id].dir>0?trigger.mLBar:trigger.mHBar;
   return TsEntryConfirmationLive61(id);
  }
void TsEntryExpire61(const int id)
  {
   if(!TsEntryIndex55(id) || g_entry55[id].filled || g_entry55[id].canceled) return;
   g_entry55[id].canceled=true;
   PrintFormat("TrueSMC CONFIRM61_CANCEL | event=%s typ=%d dir=%d confirmed=%I64d reason=%s pendingEntry=REMOVED openPositions=UNCHANGED",g_entry55[id].event,g_entry55[id].typ,g_entry55[id].dir,(long)g_entry55[id].confirmed,g_entry55[id].invalid61);
  }
void TsEntryRefresh55(const int id)
  {
   if(!TsEntryIndex55(id) || g_entry55[id].canceled || g_entry55[id].filled) return;
   if(g_entry55[id].bound61 && !TsEntryConfirmationLive61(id)) {TsEntryExpire61(id);return;}
   if(!TsScLive47(g_entry55[id].source)) {g_entry55[id].canceled=true;return;}
   if(!Ts71Live((int)InpEntryTF)) {g_entry55[id].historyReady=false;return;} //71 no internal target/stop/consumption
   datetime now=TimeCurrent();if(now<g_entry55[id].confirmed) {g_entry55[id].historyReady=false;return;}
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(TsScPrice47(bid) && (g_entry55[id].dir>0?bid>=g_entry55[id].target:bid<=g_entry55[id].target)) g_entry55[id].hit=now;
   int source=g_entry55[id].source;
   if(TsScFlip54(source) && g_scSources47[source].flipHit54>0) g_entry55[id].hit=g_scSources47[source].flipHit54;
   if(g_entry55[id].hit>0) {g_entry55[id].canceled=true;return;}
   if(g_entry55[id].typ==6 && g_entry55[id].bound61 && TimeCurrent()>g_entry55[id].confirmed
      && (g_entry55[id].dir>0?bid<g_entry55[id].bot61:bid>g_entry55[id].top61))
     {g_entry55[id].invalid61="SCOB_DISTAL_WICK_FAILED";TsEntryExpire61(id);return;}
   if(g_entry55[id].typ==6 && g_entry55[id].bound61)
     {
      CTsmcScob *sc=g_entry55[id].scob61;int d=g_entry55[id].side61;
      if(sc.sSt[d]==2 && TsScPrice47(sc.sExL[d]) && (d==0?bid<sc.sExL[d]:bid>sc.sExL[d]))
        {g_entry55[id].invalid61="SCOB_REACTION_COMPLETED";TsEntryExpire61(id);return;}
     }
   // Include the observed current-bar prefix on EVERY quote, plus any closed bars
   // since the previous scan. Never use pre-confirmation OHLC or future candles.
   MqlRates r[];datetime from=g_entry55[id].scanBar>g_entry55[id].confirmed?g_entry55[id].scanBar:g_entry55[id].confirmed;
   int count=CopyRates(_Symbol,InpEntryTF,from,now,r);
   g_entry55[id].historyReady=false;bool badHistory55=false;
   datetime latest=from;
   for(int j=0;j<count;j++)
     {
      if(r[j].time<g_entry55[id].confirmed || r[j].time>now) continue;
      if(!TsScPrice47(r[j].high) || !TsScPrice47(r[j].low) || r[j].high<r[j].low) {badHistory55=true;continue;}
      if(r[j].time>latest) latest=r[j].time;
      if(r[j].time+PeriodSeconds(InpEntryTF)>now) {g_entry55[id].historyReady=true;continue;}
      //71 The open prefix's pre-escape OHLC is NEVER retro-replayed. Current bid
      // above is the only live price observation. Closed inside bars are also excluded.
      if(!Ts71Contains((int)InpEntryTF,r[j].time)) continue;
      if(g_entry55[id].dir>0?r[j].high>=g_entry55[id].target:r[j].low<=g_entry55[id].target) g_entry55[id].hit=now;
      if(g_entry55[id].typ==6 && g_entry55[id].bound61
         && (g_entry55[id].dir>0?r[j].low<g_entry55[id].bot61:r[j].high>g_entry55[id].top61))
        {g_entry55[id].invalid61="SCOB_DISTAL_WICK_FAILED_IN_RAW_HISTORY";TsEntryExpire61(id);}
      if(g_entry55[id].typ==6 && g_entry55[id].bound61)
        {
         CTsmcScob *sc=g_entry55[id].scob61;int d=g_entry55[id].side61;
         if(sc.sSt[d]==2 && TsScPrice47(sc.sExL[d]) && (d==0?r[j].low<sc.sExL[d]:r[j].high>sc.sExL[d]))
           {g_entry55[id].invalid61="SCOB_REACTION_COMPLETED_IN_RAW_HISTORY";TsEntryExpire61(id);}
        }
     }
   if(badHistory55) g_entry55[id].historyReady=false;
   g_entry55[id].scanBar=latest;
   if(g_entry55[id].hit>0) g_entry55[id].canceled=true;
  }
int TsEntryBind55(const int source,const string event,const int typ,const int dir,
                  const double stop,const double target,const datetime confirmed,const int triggerTF,const bool nativeProof)
  {
   if(!nativeProof || triggerTF!=InpEntryTF || (typ!=6 && typ!=7) || (dir!=1 && dir!=-1)
      || !TsScLive47(source) || g_scSources47[source].dir!=dir || event=="" || confirmed<=0 || confirmed>TimeCurrent()
      || !TsScPrice47(stop) || !TsScPrice47(target) || (dir>0?target<=stop:target>=stop)) return -1;
   string prefix=typ==6?"SC:":"CH:";
   if(StringFind(event,prefix)!=0 || (g_scSources47[source].poi && g_scSources47[source].firstConfirmation!=event)) return -1;
   for(int k=0;k<ArraySize(g_entry55);k++)
      if(g_entry55[k].event==event && g_entry55[k].source==source)
        {return g_entry55[k].typ==typ && g_entry55[k].dir==dir && g_entry55[k].confirmed==confirmed && g_entry55[k].stop==stop && g_entry55[k].target==target?k:-1;}
   int id=ArraySize(g_entry55);if(ArrayResize(g_entry55,id+1)!=id+1) return -1;
   g_entry55[id].bound61=false;g_entry55[id].activeAtBind61=false;g_entry55[id].scob61=NULL;g_entry55[id].trigger61=NULL;
   g_entry55[id].side61=-1;g_entry55[id].k61=-1;g_entry55[id].c61=-1;g_entry55[id].epoch61=-1;g_entry55[id].origin61=-1;g_entry55[id].cut61=0;g_entry55[id].top61=0;g_entry55[id].bot61=0;g_entry55[id].invalid61="";
   g_entry55[id].source=source;g_entry55[id].event=event;g_entry55[id].typ=typ;g_entry55[id].dir=dir;
   g_entry55[id].stop=stop;g_entry55[id].target=target;g_entry55[id].confirmed=confirmed;
   g_entry55[id].scanBar=confirmed;g_entry55[id].hit=0;g_entry55[id].canceled=false;g_entry55[id].filled=false;g_entry55[id].historyReady=false;
   TsEntryRefresh55(id);return id;
  }
bool TsEntryLive55(const int id)
  {
   TsEntryRefresh55(id);
   return TsEntryIndex55(id) && g_entry55[id].bound61 && !g_entry55[id].canceled && !g_entry55[id].filled && g_entry55[id].historyReady;
  }
void TsEntryScope55(const int id) {g_entryScope55=id;}
void TsEntryClear55() {g_entryScope55=-1;}
bool TsEntryPermit55(const int dir,const int typ=0)
  {
   int id=g_entryScope55;if(!TsEntryLive55(id)) return false;
   return (typ==0 || g_entry55[id].typ==typ) && g_entry55[id].dir==dir && g_entry55[id].source==g_scScopeSource47 && g_entry55[id].event==g_scScopeEvent47
          && g_exactReady377 && TsExactSame377(g_entry55[id].stop,g_exactBoundary377) && TsExactSame377(g_entry55[id].target,g_exactTarget377);
  }
#endif
