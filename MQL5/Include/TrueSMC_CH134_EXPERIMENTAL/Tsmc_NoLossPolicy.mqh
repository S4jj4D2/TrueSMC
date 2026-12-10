//322 mandatory survival policy; legacy behavior retained ONLY for receipt compatibility.
// 14.294: final execution-boundary policy for automatic Mentor positions.
// Not a promise about broker fills, stop-out, manual actions or end-of-test liquidation.
#ifndef TSMC_NOLOSS_POLICY_MQH
#define TSMC_NOLOSS_POLICY_MQH
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_TradeSL362.mqh>
const bool TS_SURVIVAL_POLICY=true;
struct NlPosition { ulong ticket; double sl,tp; datetime attempt,blocked,weekendAttempt,feeAt; long feeEpoch; ulong feeId; double feeVolume,entryAllowance; };
NlPosition g_nl[];
long g_tsPolicyEpoch=0,g_tsScanEpoch=-1;datetime g_tsScanAt=-1;int g_tsScanCount=-1;
datetime g_tsSessionAt=-1;long g_tsSessionClock=-1,g_tsSessionLeft=-1;int g_tsSessionFallback=-1;
bool g_tsCloseSent=false;
void TsPolicyChanged() { g_tsPolicyEpoch++; }
bool TsLastCloseSent() { return g_tsCloseSent; }
void TsPolicyReset()
  {
   ArrayResize(g_nl,0);TsPolicyChanged();g_tsScanAt=-1;g_tsScanEpoch=-1;g_tsScanCount=-1;
   g_tsSessionAt=-1;g_tsCloseSent=false;
  }
int TsNlFind(const ulong tk)
  {
   int lo=0,hi=ArraySize(g_nl)-1;
   while(lo<=hi) {int mid=lo+(hi-lo)/2;if(g_nl[mid].ticket==tk) return mid;if(g_nl[mid].ticket<tk) lo=mid+1;else hi=mid-1;}
   return -1;
  }
double TsVirtualSL(const ulong tk) {int k=TsNlFind(tk);return k>=0?g_nl[k].sl:0.0;}

bool TsAutoSelected()
  {
   return PositionGetString(POSITION_SYMBOL)==_Symbol && PositionGetInteger(POSITION_MAGIC)==(long)(InpMagic+11);
  }
bool TsOwnSelected()
  {
   long magic=PositionGetInteger(POSITION_MAGIC);
   return PositionGetString(POSITION_SYMBOL)==_Symbol && magic==(long)(InpMagic+11);
  }
int TsNlIndex(const ulong tk)
  {
   int lo=0,hi=ArraySize(g_nl)-1;
   while(lo<=hi) {int mid=lo+(hi-lo)/2;if(g_nl[mid].ticket==tk) return mid;if(g_nl[mid].ticket<tk) lo=mid+1;else hi=mid-1;}
   int n=ArraySize(g_nl);if(ArrayResize(g_nl,n+1)!=n+1) return -1;
   for(int j=n;j>lo;j--) g_nl[j]=g_nl[j-1];
   g_nl[lo].ticket=tk;g_nl[lo].sl=0;g_nl[lo].tp=0;g_nl[lo].attempt=0;g_nl[lo].blocked=0;g_nl[lo].weekendAttempt=0;
   g_nl[lo].feeAt=0;g_nl[lo].feeEpoch=-1;g_nl[lo].feeId=0;g_nl[lo].feeVolume=0;g_nl[lo].entryAllowance=0;
   return lo;
  }
// Last Friday session, NOT an intraday break. Broker-server clock.
long TsFridayLeft()
  {
   MqlDateTime tm;TimeToStruct(TimeCurrent(),tm);
   if(tm.day_of_week!=5 && tm.day_of_week!=6) return -1;
   long clock=(long)tm.day_of_week*86400+tm.hour*3600+tm.min*60+tm.sec;
   if(g_tsSessionAt==TimeCurrent() && g_tsSessionClock==clock && g_tsSessionFallback==InpNoSlFriFallbackHour) return g_tsSessionLeft;
   g_tsSessionAt=TimeCurrent();g_tsSessionClock=clock;g_tsSessionFallback=InpNoSlFriFallbackHour;
   long sod=(long)tm.hour*3600+tm.min*60+tm.sec,last=-1;
   if(tm.day_of_week==6) sod+=86400; // Friday session may end after midnight
   for(int i=0;i<32;i++)
     {
      datetime from,to;if(!SymbolInfoSessionTrade(_Symbol,FRIDAY,i,from,to)) break;
      long f=(long)from%86400,t=(long)to%86400;
      if(t<=f) t+=86400;
      if(t>last) last=t;
     }
   // Explicit fallback when the broker supplies no Friday session schedule.
   if(last<0)
     {
      last=(long)MathMax(0,MathMin(23,InpNoSlFriFallbackHour))*3600;
      static datetime warned=0;
      if(warned==0 || TimeCurrent()-warned>=3600)
        {warned=TimeCurrent();/*P294*/{if(TsLogAllowed(0,287)) PrintFormat("TrueSMC FRI_SCHEDULE_FALLBACK | hour=%d brokerServerTime=1 VERIFY_BROKER_SCHEDULE=1 | sym=%s",InpNoSlFriFallbackHour,_Symbol);}}
     }
   g_tsSessionLeft=last-sod;return g_tsSessionLeft;
  }
// Conservative Friday operational deadline, EARLIER than a late/incorrect broker
// session table. Default 20:00 SERVER time; window starts at 19:30 with 30min input.
// The Friday close request remains eligible AFTER this deadline while the reported
// Friday session is still open, so a late first quote does not miss a narrow window.
long TsFridayEffectiveLeft()
  {
   long raw=TsFridayLeft();if(raw<0 || InpNoSlFriHardHour<=0) return raw;
   MqlDateTime tm;TimeToStruct(TimeCurrent(),tm);
   long sod=(long)tm.hour*3600+tm.min*60+tm.sec;if(tm.day_of_week==6) sod+=86400;
   long hard=(long)MathMin(23,InpNoSlFriHardHour)*3600-sod;
   long effective=(long)MathMin(raw,MathMax(0.0,(double)hard));
   static long loggedDay=-1;long day=(long)TimeCurrent()/86400;
   if(tm.day_of_week==5 && day!=loggedDay)
     {
      loggedDay=day;
      if(TsLogAllowed(1,349)) PrintFormat("TrueSMC FRI_DEADLINE | sym=%s rawSessionLeft=%I64d effectiveLeft=%I64d hardServerHour=%d closeWindowMinutes=%.1f",_Symbol,raw,effective,InpNoSlFriHardHour,InpFriCloseMins>0?InpFriCloseMins:30.0);
     }
   return effective;
  }
// 14.302 local deadline OR earlier per-symbol reported-session deadline.
// Saturday release removes only this block; market/cycle/other guards still apply.
bool TsScheduledWeekendWindow(const string symbol="")
  {
   if(!InpFriTimedSchedule) return false;
   MqlDateTime tm;TimeToStruct(TsWeekendClock(),tm);
   return (tm.day_of_week==5 && tm.hour>=InpFriTimedCloseHour)
       || (tm.day_of_week==6 && tm.hour<InpSatResumeHour)
       || TsFridaySessionWindow(symbol==""?_Symbol:symbol);
  }
bool TsWeekendWindow()
  {
   if(InpFriTimedSchedule) return TsScheduledWeekendWindow();
   long left=TsFridayEffectiveLeft();
   double minutes=InpFriCloseMins>0.0?InpFriCloseMins:30.0;
   return left>=0 && left<=(long)(minutes*60.0);
  }
void TsCycleRememberFill(const ulong deal); // guardian accounting only; NEVER suppress ordinary exits
bool TsCycleEntryAllowed(); // implemented by the later cycle header
bool TsAutoEntryAllowed()
  {
   if(TsHolidayCloseWindow(_Symbol) || TsScheduledWeekendWindow()) return false; // BOTH SL modes; final send boundary
   if(!InpNoInitialSL) return TsCycleEntryAllowed();
   // Netting opposite orders can realize a loss without any PositionClose call.
   if(AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
     { /*P294*/{if(TsLogAllowed(2,288)) Print("TrueSMC NOLOSS_ENTRY_BLOCK | HEDGING account required in no-SL/no-loss mode");}return false; }
   if(TsWeekendWindow()) return false;
   return TsCycleEntryAllowed(); // actual automatic entry boundary
  }
// Remaining-position economic net estimate. POSITION_PROFIT already includes spread.
// Use actual entry fees when larger than configured round-trip commission allowance.
bool TsEstimatedNet(const ulong tk,double &net)
  {
   net=0;
   if(!PositionSelectByTicket(tk)) return false;
   double vol=PositionGetDouble(POSITION_VOLUME),profit=PositionGetDouble(POSITION_PROFIT),swap=PositionGetDouble(POSITION_SWAP);
   ulong id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
   if(vol<=0.0 || !MathIsValidNumber(profit) || !MathIsValidNumber(swap)) return false;
   int k=TsNlIndex(tk);if(k<0) return false;
   bool cached=g_nl[k].feeAt>0 && TimeCurrent()>=g_nl[k].feeAt && TimeCurrent()-g_nl[k].feeAt<60
               && g_nl[k].feeEpoch==g_tsPolicyEpoch && g_nl[k].feeId==id && g_nl[k].feeVolume==vol;
   double actualEntry=0;
   if(cached) {actualEntry=g_nl[k].entryAllowance;g_perfFeeHits++;}
   else
     {
   g_perfFeeReads++;
   if(!HistorySelectByPosition(id)) return false; // missing fees/history: fail closed
   double entryVolume=0,entryFees=0;
   for(int d=0;d<HistoryDealsTotal();d++)
     {
      ulong deal=HistoryDealGetTicket(d);if(deal==0) return false;
      long entry=HistoryDealGetInteger(deal,DEAL_ENTRY);
      if(entry!=DEAL_ENTRY_IN && entry!=DEAL_ENTRY_INOUT) continue;
      entryVolume+=HistoryDealGetDouble(deal,DEAL_VOLUME);
      entryFees+=MathMax(0.0,-HistoryDealGetDouble(deal,DEAL_COMMISSION))+MathMax(0.0,-HistoryDealGetDouble(deal,DEAL_FEE));
     }
   if(entryVolume<=0.0 || !MathIsValidNumber(entryFees)) return false;
   actualEntry=entryFees*vol/entryVolume;
   g_nl[k].feeAt=TimeCurrent();g_nl[k].feeEpoch=g_tsPolicyEpoch;g_nl[k].feeId=id;g_nl[k].feeVolume=vol;g_nl[k].entryAllowance=actualEntry;
     }
   double halfConfigured=MathMax(0.0,InpRkCommLot)*vol*0.5;
   // Conservative: actual entry charge + exit estimate, with configured floor on both.
   double cost=2.0*MathMax(actualEntry,halfConfigured);
   net=profit+swap-cost;
   return MathIsValidNumber(net);
  }
bool TsMayClose(const ulong tk,const string route)
  {
   if(!PositionSelectByTicket(tk)) return false;
   if(PositionGetInteger(POSITION_MAGIC)!=(long)(InpMagic+11)) return false; //330 manual and otherEA: NEVER automatic FULL/PARTIAL
   // 14.341 final FULL/PARTIAL boundary across ALL owned AUTO symbols.
   // Only the committed guardian has a direct execution route; no ordinary manager.
   if(PositionGetInteger(POSITION_MAGIC)==(long)(InpMagic+11)) return false;
   if(!InpNoInitialSL || !TsAutoSelected()) return true;
   MqlTick q;bool fresh=SymbolInfoTick(_Symbol,q);
   long age=fresh?(long)TimeCurrent()-(long)q.time:-1;
   fresh=fresh && age>=0 && age<=10 && q.bid>0.0 && q.ask>0.0 && MathIsValidNumber(q.bid) && MathIsValidNumber(q.ask);
   // A negative gross+swap is already a loss because the deducted fee allowance is nonnegative.
   double net=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP);
   bool valid=fresh && MathIsValidNumber(net);
   if(valid && net>=0.0) valid=TsEstimatedNet(tk,net); // only survivors need history/cache access
   if(valid && net>=0.0)
     {/*P294*/{if(TsLogAllowed(2,289)) PrintFormat("TrueSMC NOLOSS_ALLOW | ticket=%I64u route=%s estimatedNet=%.4f | sym=%s",tk,route,net,_Symbol);}return true;}
   g_perfBlocked++;
   int k=TsNlIndex(tk);
   if(k>=0 && (g_nl[k].blocked==0 || TimeCurrent()-g_nl[k].blocked>=60))
     {
      g_nl[k].blocked=TimeCurrent();
      /*P294*/{if(TsLogAllowed(2,290)) PrintFormat("TrueSMC NOLOSS_BLOCK | ticket=%I64u route=%s valid=%d estimatedNet=%.4f requestSent=0 | sym=%s",tk,route,(int)valid,net,_Symbol);}
     }
   return false;
  }
bool TsClose(CTrade &t,const ulong tk)
  {
   g_tsCloseSent=false;
   if(!TsMayClose(tk,"FULL")) return false;
   bool cycleOwned=InpCycleGuardian && PositionGetInteger(POSITION_MAGIC)==(long)(InpMagic+11);
   bool guarded=InpNoInitialSL && TsAutoSelected();
   g_tsCloseSent=true;
   bool ok=t.PositionClose(tk);
   if(cycleOwned && (t.ResultRetcode()==TRADE_RETCODE_DONE || t.ResultRetcode()==TRADE_RETCODE_DONE_PARTIAL)) TsCycleRememberFill(t.ResultDeal());
   return guarded?(ok && t.ResultRetcode()==TRADE_RETCODE_DONE):ok;
  }
bool TsPartialClose(CTrade &t,const ulong tk,const double volume)
  {
   g_tsCloseSent=false;
   if(!TsMayClose(tk,"PARTIAL")) return false;
   bool cycleOwned=InpCycleGuardian && PositionGetInteger(POSITION_MAGIC)==(long)(InpMagic+11);
   bool guarded=InpNoInitialSL && TsAutoSelected();
   g_tsCloseSent=true;
   bool ok=t.PositionClosePartial(tk,volume);uint rc=t.ResultRetcode();
   if(cycleOwned && (rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL)) TsCycleRememberFill(t.ResultDeal());
   return guarded?(ok && (rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL)):ok;
  }
bool TsModify(CTrade &t,const ulong tk,const double sl,const double tp)
  {
   if(!PositionSelectByTicket(tk)) return false;
   if(PositionGetInteger(POSITION_MAGIC)!=(long)(InpMagic+11)) return false; //330 manual/foreign untouched, including user server SLTP
   int disabled=TsNlFind(tk);if(disabled>=0) {g_nl[disabled].sl=0;g_nl[disabled].tp=0;}
   // No virtual stop/target updates accepted in target-only mode. Inherited real
   // protection deletion is centralized in TsClearOwnedServerStops.
   return false;

  }
void TsRememberTarget(const ulong tk,const double tp)
  {
   if(!PositionSelectByTicket(tk)) return;
   if(PositionGetInteger(POSITION_MAGIC)==(long)(InpMagic+11)) return;
   if(!InpNoInitialSL || tp<=0.0) return;
   if(!PositionSelectByTicket(tk) || !TsAutoSelected()) return;
   int k=TsNlIndex(tk);if(k>=0) g_nl[k].tp=tp;
  }
// Verified Friday loss-close route. Cycle basket exception is separately guarded in Tsmc_BasketPeak.mqh.
bool TsFridayOwnSelected()
  {
   if(!InpFriTimedSchedule && !InpHolidayGuard) return TsOwnSelected(); // historical symbol scope
   long magic=PositionGetInteger(POSITION_MAGIC);
   return magic==(long)(InpMagic+11); //330 all AUTO symbols only; manual excluded from weekend/holiday
  }
bool TsWeekendClose(CTrade &t,const ulong tk)
  {
   if(!PositionSelectByTicket(tk) || !TsFridayOwnSelected()) return false;
   if(InpCycleGuardian && PositionGetInteger(POSITION_MAGIC)==(long)(InpMagic+11)) return false; // AUTO whole-cycle closure handled durably by guardian; manual unchanged
   string positionSymbol=PositionGetString(POSITION_SYMBOL);
   bool weekend=InpFriTimedSchedule?TsScheduledWeekendWindow(positionSymbol):TsWeekendWindow();
   bool holiday=!weekend && TsHolidayCloseWindow(positionSymbol);
   if(!weekend && !holiday) return false;
   int k=TsNlIndex(tk);if(k<0) return false;
   if(g_nl[k].weekendAttempt>0 && TimeCurrent()-g_nl[k].weekendAttempt<1) return false;
   g_nl[k].weekendAttempt=TimeCurrent();
   if(!t.SetTypeFillingBySymbol(PositionGetString(POSITION_SYMBOL))) return false;
   // Keep close-deal magic aligned with original position ownership (cycle ledger).
   t.SetExpertMagicNumber(PositionGetInteger(POSITION_MAGIC));
   g_tsCloseSent=true;
   bool ok=t.PositionClose(tk);uint rc=t.ResultRetcode();
   t.SetExpertMagicNumber(InpMagic+11); // restore automatic manager identity
   if(holiday && TsLogAllowed(1,377)) PrintFormat("TrueSMC HOLIDAY_CLOSE | ticket=%I64u ok=%d rc=%u source=CALENDAR_PLUS_REPORTED_SESSION",tk,(int)(ok && rc==TRADE_RETCODE_DONE),rc);
   /*P294*/{if(TsLogAllowed(1,292)) PrintFormat("TrueSMC FRI | ticket=%I64u forced=1 ok=%d rc=%u | sym=%s",tk,(int)(ok && rc==TRADE_RETCODE_DONE),rc,positionSymbol);}
   return ok && rc==TRADE_RETCODE_DONE;
  }
// 14.341 remove inherited real server protection on owned AUTO across ALL symbols.
// Do not turn a foreign/inherited stop into a newly invented virtual loss stop.
void TsClearOwnedServerStops(CTrade &t)
  {
   // EXACT2: preserve existing server protection; never delete or modify it here.
   return;
}
void TsPolicyTick(CTrade &t)
  {
   //368 stop removal is serialized by TsSepWork368 under the shared account lease.
   // No separate modify requests or legacy virtual exits outside that manager.
  }
#endif
