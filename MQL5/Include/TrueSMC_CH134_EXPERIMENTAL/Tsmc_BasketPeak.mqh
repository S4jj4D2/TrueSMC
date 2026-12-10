// 14.296 Fixed-reference, realized+floating AUTO basket cycles. No profitability guarantee.
#ifndef TSMC_BASKET_PEAK_MQH
#define TSMC_BASKET_PEAK_MQH
#define TSMC_CYCLE_BUILD "14.377"
input group "۱۰) مجوز مارجین؛ سرمایهٔ ثابت اولیه و خروج سود/زیان شناور سبد"
const bool   InpBasketPeakOn=true;
double InpBasketPeakStartPct=5.0; //363 legacy internal bookkeeping ONLY; NOT an exit input
bool InpBasketBeOn340=false; //340 profit-armed SOFTWARE basket BE, AUTO only, NOT broker SL
double InpBasketBeArmPct340=2.0; //340 signed cycle R+F >= fixedBase*2%; on retrace nearzero commit settlement
const double InpBasketPeakGivePct=25.0; // Optional peak-mode giveback, NOT balance DD
const bool   InpBasketCycleTargetClose=true; // true: close AT target; false: arm then peak giveback
const int    InpBasketCooldownSeconds=600;
const double InpBasketMarginWarnPct=300.0; // WARNING ONLY, does not reinstate risk caps
double InpCycleLossLimitPct=2.0; // OBSOLETE326: ignored; no loss exit or loss-pause reset
double InpFloatingLossLimitPct=2.0; // OBSOLETE326: ignored; no loss exit or loss-pause reset
double InpAccountPeakLossPct=8.0; // OBSOLETE326: ignored; no loss exit or loss-pause reset
input bool InpCycleOnly37=false; //51 حالت چرخه‌ای؛ در نسخهٔ سناریویی خاموش بماند
input double InpCycleProfitPct=1.0; // درصد سود هدف چرخه؛ تغییر فقط از چرخهٔ بعدی (پیش‌فرض ۱٪)
bool TsModeOn37();
input double InpMinPostMarginLevel=500.0; // حداقل مارجین پیش‌بینی‌شدهٔ حساب برای ورود؛ همان ۳۴۶
int InpSafetyResetToken=0; // OBSOLETE326: ignored; no loss exit or loss-pause reset
bool TsBoundedOrderAllowed(const string symbol,const bool buy,const double lot,const double price,const int kind,const double serverSL=0.0);
bool TsSafetyInit();
bool TsRRInit363();
bool TsRRStart364();
bool TsSafetyAllowed(const string key);
bool TsSepInit368();
bool TsSepWork368(const string key,double &lease);
bool TsSepPermission368(const string key,double &lease,const bool reserved=false);
double TsSepBase368();
string g_bpKey="";
CTrade g_bpTrade;
bool g_bpTargetSyncPending=true; //314 apply edited percent once per initialization under cycle lock
long g_bpLedgerEpoch=-1;
datetime g_bpLedgerAt=-1;
double g_bpLedgerStart=-1;
// Short hash key leaves room for suffixes under MT5's 63-character name limit.
string TsBasketKey()
  {
   if(g_bpKey!="") return g_bpKey;
   string identity=AccountInfoString(ACCOUNT_SERVER)+"|"+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+"|"+IntegerToString(InpMagic);
   uint a=2166136261,b=5381;
   for(int i=0;i<StringLen(identity);i++) {uint c=(uint)StringGetCharacter(identity,i);a=(a^c)*16777619;b=((b<<5)+b)^c;}
   g_bpKey=StringFormat("BC296.%u.%u.",a,b);return g_bpKey;
  }
bool TsBasketOwned() { return PositionGetInteger(POSITION_MAGIC)==(long)(InpMagic+11); }
bool TsBasketRenew(const string key,double &lease)
  {
   double next=(double)TimeLocal()+300;
   if(!GlobalVariableSetOnCondition(key+"lock",next,lease)) return false;
   lease=next;return true;
  }
bool TsBasketLock(const string key,double &lease)
  {
   string name=key+"lock";
   // GlobalVariableTemp returns FALSE/4502 when the variable ALREADY EXISTS.
   // Existence is not lock ownership. Accept a create race only if it now exists;
   // NEVER reset a pre-existing lock to zero to make this test pass.
   if(!GlobalVariableCheck(name))
     {
      ResetLastError();
      if(!GlobalVariableTemp(name) && !GlobalVariableCheck(name))
        {if(TsLogAllowed(0,354)) PrintFormat("TrueSMC CYCLE_LOCK_ERROR | stage=CREATE err=%d key=%s",GetLastError(),name);return false;}
     }
   double old=0;ResetLastError();
   if(!GlobalVariableGet(name,old))
     {if(TsLogAllowed(0,355)) PrintFormat("TrueSMC CYCLE_LOCK_ERROR | stage=READ err=%d key=%s",GetLastError(),name);return false;}
   double clock=(double)TimeLocal();
   if(old>clock) return false; // legitimately owned by another chart; defer, don't steal
   lease=clock+300;ResetLastError();
   bool acquired=GlobalVariableSetOnCondition(name,lease,old);
   if(!acquired && GetLastError()!=0)
     {if(TsLogAllowed(0,356)) PrintFormat("TrueSMC CYCLE_LOCK_ERROR | stage=CAS err=%d key=%s",GetLastError(),name);}
   return acquired;
  }
void TsCycleStoreTicket(const string key,const string field,const ulong ticket)
  {
   GlobalVariableSet(key+field+"H",(double)(ticket>>32));
   GlobalVariableSet(key+field+"L",(double)(uint)ticket);
  }
ulong TsCycleLoadTicket(const string key,const string field)
  {
   return ((ulong)GlobalVariableGet(key+field+"H")<<32) | (ulong)GlobalVariableGet(key+field+"L");
  }
void TsBasketResetState(const string key)
  {
   GlobalVariableSet(key+"beArmed340",0);GlobalVariableSet(key+"beEpoch340",0);
   GlobalVariableSet(key+"phase",0);GlobalVariableSet(key+"peak",0);
   GlobalVariableSet(key+"armed",0);GlobalVariableSet(key+"pending",0);
   GlobalVariableSet(key+"balance",0);GlobalVariableSet(key+"start",0);
   GlobalVariableSet(key+"realized",0);GlobalVariableSet(key+"valid",0);
   GlobalVariableSet(key+"until",0);GlobalVariableSet(key+"retry",0);
   GlobalVariableSet(key+"flatAt",0);GlobalVariableSet(key+"fenceN",0);GlobalVariableSet(key+"settleReason",0);GlobalVariableSet(key+"resume",0);
   GlobalVariableSet(key+"had",0);GlobalVariableSet(key+"reportDay",-1);
   TsCycleStoreTicket(key,"await",0);GlobalVariableSet(key+"unknownFill",0);g_bpLedgerEpoch=-1;
  }
// Caller MUST own the account-cycle lock. Never rebase capital or reset signed R.
// One-shot per initialization avoids old charts continuously fighting new settings.
bool TsCycleSyncTarget(const string key)
  {
   if(!g_bpTargetSyncPending || !InpCycleGuardian) return true;
   if(GlobalVariableGet(key+"phase")!=1 || GlobalVariableGet(key+"pending")!=0) return true;
   double base=GlobalVariableGet(key+"balance"),target=base*InpBasketPeakStartPct/100.0;
   if(!MathIsValidNumber(base) || base<=0 || !MathIsValidNumber(target) || target<=0)
     {if(TsLogAllowed(0,392)) Print("TrueSMC TARGET_UPDATE_WAIT | invalid fixed base or target; no entry or settlement decision made");return false;}
   double old=GlobalVariableGet(key+"target");
   if(old!=target)
     {
      if(GlobalVariableSet(key+"target",target)==0) return false;
      GlobalVariablesFlush();
      PrintFormat("TrueSMC LEGACY_LEDGER_METADATA363 | exitAuthority=NONE build=14.377 base=%.4f targetPct=%.8f oldTarget=%.4f newTarget=%.4f realizedAndBase=PRESERVED applies=UNCOMMITTED_CYCLE",base,InpBasketPeakStartPct,old,target);
     }
   g_bpTargetSyncPending=false;return true;
  }
bool TsBasketInit()
  {
   if(InpTradeSLTest || AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING || !MathIsValidNumber(InpMtRisk) || InpMtRisk<=0 || !TsSafetyInit()) return false;
   g_bpTrade.SetExpertMagicNumber(InpMagic+11);g_bpTrade.SetDeviationInPoints(30);g_bpTrade.SetAsyncMode(false);
   return TsSepInit368();
  }
int TsCycleOwnedCount()
  {
   int n=0;for(int i=PositionsTotal()-1;i>=0;i--) {if(PositionGetTicket(i)!=0 && TsBasketOwned()) n++;}return n;
  }
// Start BEFORE an actual first entry request, so entry commission is in the cycle.
// Live adoption starts at CURRENT balance, excludes earlier realized P/L, and counts
// only remaining exit fees. Does not claim reconstruction of an unknown prior cycle.
bool TsCycleStart(const string key)
  {
   double balance=AccountInfoDouble(ACCOUNT_BALANCE);datetime now=TimeCurrent();
   if(balance<=0 || !MathIsValidNumber(balance))
     {if(TsLogAllowed(0,357)) PrintFormat("TrueSMC CYCLE_START_WAIT | stage=BALANCE balance=%.4f",balance);return false;}
   double target=balance*InpBasketPeakStartPct/100.0;
   if(!MathIsValidNumber(target) || target<=0) return false; // reject overflow/underflow before first request
   ResetLastError();
   if(!HistorySelect(now,now))
     {if(TsLogAllowed(0,358)) PrintFormat("TrueSMC CYCLE_START_WAIT | stage=HISTORY err=%d serverTime=%I64d",GetLastError(),(long)now);return false;}
   ulong cut=0;
   for(int i=0;i<HistoryDealsTotal();i++) {ulong d=HistoryDealGetTicket(i);if(d==0) return false;if(d>cut) cut=d;}
   GlobalVariableSet(key+"beArmed340",0);GlobalVariableSet(key+"beEpoch340",0);
   GlobalVariableSet(key+"phase",1);GlobalVariableSet(key+"balance",balance);
   GlobalVariableSet(key+"start",(double)now);TsCycleStoreTicket(key,"cut",cut);
   GlobalVariableSet(key+"target",target);
   GlobalVariableSet(key+"realized",0);GlobalVariableSet(key+"valid",1);
   GlobalVariableSet(key+"peak",0);GlobalVariableSet(key+"armed",0);GlobalVariableSet(key+"pending",0);
   GlobalVariableSet(key+"had",TsCycleOwnedCount()>0?1:0);GlobalVariableSet(key+"retry",0);
   g_bpLedgerEpoch=-1;
   if(InpCycleGuardian) GlobalVariablesFlush();
   if(TsLogAllowed(1,345)) PrintFormat("TrueSMC ENTRY_LEDGER_START363 | balance=%.4f nominalLegacyTargetIgnored=%.4f start=%I64d adoptedOpen=%d",balance,target,(long)now,TsCycleOwnedCount());
   return true;
  }
// Terminal deals from other closing magic (e.g. manual close of an AUTO position)
// are owned by their entry POSITION_ID, not by close-deal magic alone.
bool TsCycleDealOwned(const ulong id,const long dealMagic,bool &owned)
  {
   owned=false;if(id==0) return true;
   if(dealMagic==(long)(InpMagic+11)) {owned=true;return true;}
   if(!HistorySelectByPosition(id)) return false;
   for(int i=0;i<HistoryDealsTotal();i++)
     {
      ulong d=HistoryDealGetTicket(i);if(d==0) return false;
      long entry=HistoryDealGetInteger(d,DEAL_ENTRY);
      if((entry==DEAL_ENTRY_IN || entry==DEAL_ENTRY_INOUT) && HistoryDealGetInteger(d,DEAL_MAGIC)==(long)(InpMagic+11)) {owned=true;return true;}
     }
   return true;
  }
// Event-invalidated ledger, plus a 60-server-second authoritative refresh for
// history corrections/missed callbacks. Profit and swap are NEVER cached.
bool TsCycleRealized(const string key,double &realized,const bool force=false)
  {
   datetime start=(datetime)GlobalVariableGet(key+"start"),now=TimeCurrent();
   if(GlobalVariableGet(key+"unknownFill")==1)
     {if(TsLogAllowed(0,353)) Print("TrueSMC CYCLE_FILL_REVIEW | broker reported a fill without deal id; no further basket request until reconciliation/operator review");return false;}
   ulong awaiting=TsCycleLoadTicket(key,"await");bool seen=(awaiting==0);
   if(!force && awaiting==0 && g_bpLedgerEpoch==g_tsPolicyEpoch && g_bpLedgerStart==(double)start && now>=g_bpLedgerAt && now-g_bpLedgerAt<60 && GlobalVariableGet(key+"valid")==1)
     {realized=GlobalVariableGet(key+"realized");return true;}
   GlobalVariableSet(key+"valid",0);
   if(start<=0 || !HistorySelect(start,now))
     {if(TsLogAllowed(0,351)) Print("TrueSMC CYCLE_HISTORY_WAIT | reliable deal ledger unavailable; settlement/flat-cycle completion deferred");return false;}
   int n=HistoryDealsTotal();ulong tickets[];if(ArrayResize(tickets,n)!=n) return false;
   for(int i=0;i<n;i++) {tickets[i]=HistoryDealGetTicket(i);if(tickets[i]==0) return false;}
   ulong cut=TsCycleLoadTicket(key,"cut");realized=0;
   for(int i=0;i<n;i++)
     {
      ulong d=tickets[i];if(!HistoryDealSelect(d)) return false;
      if(d==awaiting) seen=true;
      long msc=HistoryDealGetInteger(d,DEAL_TIME_MSC);
      if(msc<(long)start*1000 || (msc<((long)start+1)*1000 && d<=cut)) continue;
      ulong id=(ulong)HistoryDealGetInteger(d,DEAL_POSITION_ID);long magic=HistoryDealGetInteger(d,DEAL_MAGIC);
      double value=HistoryDealGetDouble(d,DEAL_PROFIT)+HistoryDealGetDouble(d,DEAL_SWAP)+HistoryDealGetDouble(d,DEAL_COMMISSION)+HistoryDealGetDouble(d,DEAL_FEE);
      if(!MathIsValidNumber(value)) return false;
      bool owned;if(!TsCycleDealOwned(id,magic,owned)) return false;
      if(owned) {realized+=value;GlobalVariableSet(key+"had",1);}
     }
   if(!seen || !MathIsValidNumber(realized)) return false;
   TsCycleStoreTicket(key,"await",0);
   GlobalVariableSet(key+"realized",realized);GlobalVariableSet(key+"valid",1);
   g_bpLedgerEpoch=g_tsPolicyEpoch;g_bpLedgerStart=(double)start;g_bpLedgerAt=now;return true;
  }
// Floating subtracts EXIT allowance only: actual entry costs already occur once
// in cycle realized ledger (or predate a live adoption). Never count entry fees twice.
bool TsBasketSnapshot(double &net,int &count,ulong &worst,double &worstNet,const bool exact)
  {
   net=0;count=0;worst=0;worstNet=0;int total=PositionsTotal();
   for(int i=total-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i);if(tk==0) return false;if(!TsBasketOwned()) continue;
      string symbol=PositionGetString(POSITION_SYMBOL);
      MqlTick q;if(!SymbolInfoTick(symbol,q))
        {if(TsLogAllowed(0,352)) PrintFormat("TrueSMC CYCLE_QUOTE_WAIT | sym=%s quote unavailable",symbol);return false;}
      long age=(long)TimeCurrent()-(long)q.time;
      if(age<0 || age>10 || q.bid<=0 || q.ask<=0 || !MathIsValidNumber(q.bid) || !MathIsValidNumber(q.ask))
        {if(TsLogAllowed(0,352)) PrintFormat("TrueSMC CYCLE_QUOTE_WAIT | sym=%s ageSeconds=%I64d stale/invalid quote; no blind settlement",symbol,age);return false;}
      double value=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP);
      if(exact)
        {
         if(!TsEstimatedNet(tk,value)) return false;
         int k=TsNlFind(tk);if(k<0) return false;
         value+=MathMax(g_nl[k].entryAllowance,MathMax(0.0,InpRkCommLot)*PositionGetDouble(POSITION_VOLUME)*0.5);
        }
      if(!MathIsValidNumber(value)) return false;
      net+=value;count++;
      if(worst==0 || value<worstNet) {worst=tk;worstNet=value;}
     }
   return PositionsTotal()==total && MathIsValidNumber(net);
  }
void TsCycleFinish(const string key)
  {
   double realized;if(!TsCycleRealized(key,realized,true)) return;
   if(GlobalVariableGet(key+"had")!=1) {TsBasketResetState(key);return;}
   GlobalVariableSet(key+"beArmed340",0); // clear only after actual managed settlement, never restart
   GlobalVariableSet(key+"phase",3);GlobalVariableSet(key+"pending",0);
   datetime flatAt=InpCycleGuardian?(datetime)GlobalVariableGet(key+"flatAt"):TimeCurrent();
   if(flatAt<=0) flatAt=TimeCurrent();
   GlobalVariableSet(key+"resume",InpCycleGuardian && (GlobalVariableGet(key+"settleReason")==2 || GlobalVariableGet(key+"settleReason")==5) && realized<GlobalVariableGet(key+"target")?1:0);
   GlobalVariableSet(key+"until",(double)flatAt+InpBasketCooldownSeconds);
   if(InpCycleGuardian) GlobalVariablesFlush();
   if(TsLogAllowed(1,346)) PrintFormat("TrueSMC CYCLE_DONE | startBalance=%.4f actualRealized=%.4f target=%.4f cooldownUntil=%I64d",GlobalVariableGet(key+"balance"),realized,GlobalVariableGet(key+"target"),(long)GlobalVariableGet(key+"until"));
  }
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_LegacyReceipts346.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_EntryFinance346.mqh>
double TsGuardGoal(const string key) {return GlobalVariableGet(key+"target");}
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_BasketBe340.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_Survival.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_CycleGuardian.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_TradeRR363.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_Separate368.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_CycleOnly37.mqh>

// ONLY cycle ownership+armed trigger can close a loser outside Friday. Cumulative
// ACTUAL realized + fresh remaining floating must meet the FIXED target before EVERY
// request in target-close mode (optional peak mode retains its positive-net policy).
// This intentionally replaces the old 'remaining open net >0' restriction: winners
// closed by CH/trail count, so already banked cycle profit can cover residual losers.
bool TsBasketClose(const string key,double &lease,const ulong tk)
  {
   if(InpCycleGuardian) return false; // target-only sole committed route is TsGuardClose

   if(!InpBasketPeakOn || GlobalVariableGet(key+"phase")!=2 || GlobalVariableGet(key+"pending")!=1 || !TsBasketRenew(key,lease)) return false;
   double realized,net,worstNet;int count;ulong worst;
   if(!TsCycleRealized(key,realized,true) || !TsBasketSnapshot(net,count,worst,worstNet,true) || count==0 || (realized+net<=0 || (InpBasketCycleTargetClose && realized+net<GlobalVariableGet(key+"target"))) || worst!=tk) return false;
   if(!PositionSelectByTicket(tk) || !TsBasketOwned()) return false;
   string symbol=PositionGetString(POSITION_SYMBOL);
   if(!g_bpTrade.SetTypeFillingBySymbol(symbol) || !TsBasketRenew(key,lease)) return false;
   // Final boundary recheck after filling-mode preparation; ignore an old armed/trigger latch.
   if(!TsCycleRealized(key,realized,true) || !TsBasketSnapshot(net,count,worst,worstNet,true) ||
      count==0 || worst!=tk || realized+net<=0 || (InpBasketCycleTargetClose && realized+net<GlobalVariableGet(key+"target")))
     {
      static datetime lastBoundaryWait=0;
      if(lastBoundaryWait==0 || TimeCurrent()<lastBoundaryWait || TimeCurrent()-lastBoundaryWait>=60)
        {lastBoundaryWait=TimeCurrent();if(TsLogAllowed(1,363)) Print("TrueSMC CYCLE_TARGET_WAIT | refreshed net below target or snapshot unavailable; no basket close request");}
      return false;
     }
   bool ok=g_bpTrade.PositionClose(tk);uint rc=g_bpTrade.ResultRetcode();TsPolicyChanged();
   // A synchronous DONE is not proof that its deal has reached local HistorySelect.
   // Fence the next request/flat completion until the actual fill appears in the ledger.
   if(rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL)
     {
      ulong deal=g_bpTrade.ResultDeal();
      if(deal==0) GlobalVariableSet(key+"unknownFill",1);
      else TsCycleStoreTicket(key,"await",deal);
     }
   if(TsLogAllowed((ok && rc==TRADE_RETCODE_DONE)?1:0,341)) PrintFormat("TrueSMC CYCLE_CLOSE | ticket=%I64u sym=%s cycleNetBefore=%.4f realizedBefore=%.4f floatingBefore=%.4f ticketNetBefore=%.4f target=%.4f ok=%d rc=%u",tk,symbol,realized+net,realized,net,worstNet,GlobalVariableGet(key+"target"),(int)(ok && rc==TRADE_RETCODE_DONE),rc);
   return ok && rc==TRADE_RETCODE_DONE;
  }
void TsBasketWork(const string key,double &lease)
  {
   if(InpCycleGuardian) {TsGuardWork(key,lease);return;}
   int count=TsCycleOwnedCount(),phase=(int)GlobalVariableGet(key+"phase");
   if(phase==3)
     {
      if(count>0) {if(TsLogAllowed(0,347)) Print("TrueSMC CYCLE_EXTERNAL_AUTO_DURING_COOLDOWN | entry gate bypassed externally");return;}
      if(TimeCurrent()<(datetime)GlobalVariableGet(key+"until")) return;
      TsBasketResetState(key);phase=0;
     }
   if(phase==0) {if(count==0 || !TsCycleStart(key)) return;phase=1;}
   if(count==0) {TsCycleFinish(key);return;}
   GlobalVariableSet(key+"had",1);
   double level=AccountInfoDouble(ACCOUNT_MARGIN_LEVEL);
   if(level>0 && InpBasketMarginWarnPct>0 && level<InpBasketMarginWarnPct)
      {if(TsLogAllowed(0,348)) PrintFormat("TrueSMC CYCLE_MARGIN_WARNING | marginLevel=%.2f warningOnly=1 lossGateCannotPreventBrokerStopout=1",level);}
   double realized;if(!TsCycleRealized(key,realized)) return;
   double net,worstNet;ulong worst;
   if(!TsBasketSnapshot(net,count,worst,worstNet,false)) return;
   double target=GlobalVariableGet(key+"target");
   long day=(long)TimeCurrent()/86400;
   if(GlobalVariableGet(key+"reportDay")!=(double)day)
     {
      double exactNet,wn;int nc;ulong wt;
      if(TsBasketSnapshot(exactNet,nc,wt,wn,true))
        {
         GlobalVariableSet(key+"reportDay",(double)day);
         if(TsLogAllowed(1,350)) PrintFormat("TrueSMC CYCLE_STATUS | base=%.4f currentBalance=%.4f realized=%.4f floatingNet=%.4f cycleNet=%.4f target=%.4f remaining=%.4f open=%d phase=%d marginLevel=%.2f",GlobalVariableGet(key+"balance"),AccountInfoDouble(ACCOUNT_BALANCE),realized,exactNet,realized+exactNet,target,MathMax(0.0,target-realized-exactNet),nc,phase,level);
        }
     }
   if(phase!=2 && GlobalVariableGet(key+"armed")!=1 && realized+net<target) return;
   if(!TsBasketSnapshot(net,count,worst,worstNet,true)) return;
   double cycleNet=realized+net,peak=GlobalVariableGet(key+"peak");
   if(cycleNet>peak) {peak=cycleNet;GlobalVariableSet(key+"peak",peak);}
   if(phase!=2)
     {
      if(cycleNet>=target) GlobalVariableSet(key+"armed",1);
      bool trigger=InpBasketCycleTargetClose ? cycleNet>=target : (GlobalVariableGet(key+"armed")==1 && cycleNet>0 && cycleNet<=peak*(1-InpBasketPeakGivePct/100.0));
      if(!trigger) return;
      GlobalVariableSet(key+"phase",2);GlobalVariableSet(key+"pending",1);
      if(TsLogAllowed(1,343)) PrintFormat("TrueSMC CYCLE_TRIGGER | cycleNet=%.4f realized=%.4f floating=%.4f target=%.4f",cycleNet,realized,net,target);
     }
   if(InpBasketCycleTargetClose && cycleNet<target)
     {
      static datetime lastTargetWait=0;
      if(lastTargetWait==0 || TimeCurrent()<lastTargetWait || TimeCurrent()-lastTargetWait>=60)
        {lastTargetWait=TimeCurrent();if(TsLogAllowed(1,363)) PrintFormat("TrueSMC CYCLE_TARGET_WAIT | realized=%.4f floating=%.4f net=%.4f target=%.4f",realized,net,cycleNet,target);}
      return;
     }
   if(TimeCurrent()<(datetime)GlobalVariableGet(key+"retry")) return;
   GlobalVariableSet(key+"retry",(double)TimeCurrent()+1);
   for(int request=0;request<64;request++)
     {
      if(TsCycleOwnedCount()==0) {TsCycleFinish(key);return;}
      if(!TsCycleRealized(key,realized,true) || !TsBasketSnapshot(net,count,worst,worstNet,true) || (realized+net<=0 || (InpBasketCycleTargetClose && realized+net<GlobalVariableGet(key+"target"))) || !TsBasketClose(key,lease,worst)) return;
     }
   if(TsCycleOwnedCount()==0) TsCycleFinish(key);
  }
void TsBasketTick()
  {
   string key=TsBasketKey();double lease;if(!TsBasketLock(key,lease)) return;
   TsSepWork368(key,lease);GlobalVariableSetOnCondition(key+"lock",0.0,lease);
  }
// Real market-entry boundary. No new automatic orders while settling/cooling.
// Called for ALL automatic sends, independent of NoInitialSL and UI/readiness.
bool TsCycleEntryAllowed()
  {
   string key=TsBasketKey();double lease;if(!TsBasketLock(key,lease)) return false;
   bool allowed=TsSepPermission368(key,lease);GlobalVariableSetOnCondition(key+"lock",0.0,lease);return allowed;
  }
#endif
