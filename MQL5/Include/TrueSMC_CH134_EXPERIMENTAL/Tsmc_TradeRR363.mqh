//363 history-derived RR ledger, shared account+server+baseMagic, ALL symbols.
// All calls execute under the existing account lease. History is the journal:
// first filled entry reserves waiting stop tokens ONCE; failed/no-fill sends do not.
#ifndef TSMC_TRADE_RR363_MQH
#define TSMC_TRADE_RR363_MQH
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_TradeRRCore363.mqh>
struct TsRRPosition363
  {
   ulong id,order;string symbol;bool buy;long inherited;int baseR;
   double entered,remaining,priceVolume,stop;bool anyStop,closed;
  };
struct TsRRDeal363 {ulong ticket;long at;};
TsRRPosition363 g_rrPositions363[];
long g_rrWaiting363=0;
double g_tsRRTP363=0;
string g_rrError363="NOT_INITIALIZED";
string TsRRKey363() {return TsBasketKey()+"RR363.";}
bool TsRRFail363(const string reason)
  {
   g_rrError363=reason;
   if(TsLogAllowed(0,480)) PrintFormat("TrueSMC RR363_WAIT | reason=%s newEntries=PAUSED noDebtReset=1 noUnprotectedFallback=1",reason);
   return false;
  }
int TsRRFind363(const ulong id)
  {for(int i=0;i<ArraySize(g_rrPositions363);i++) if(g_rrPositions363[i].id==id) return i;return -1;}
bool TsRRBefore363(const TsRRDeal363 &a,const TsRRDeal363 &b)
  {return a.at<b.at || (a.at==b.at && a.ticket<b.ticket);}
void TsRRSort363(TsRRDeal363 &a[],const int lo,const int hi)
  {
   int l=lo,r=hi;TsRRDeal363 pivot=a[(lo+hi)/2];
   while(l<=r)
     {
      while(TsRRBefore363(a[l],pivot)) l++;
      while(TsRRBefore363(pivot,a[r])) r--;
      if(l<=r) {TsRRDeal363 t=a[l];a[l]=a[r];a[r]=t;l++;r--;}
     }
   if(lo<r) TsRRSort363(a,lo,r);if(l<hi) TsRRSort363(a,l,hi);
  }
//364 chart attachment is NOT conditional on transient RR ledger readiness.
//366 Keep the RR363 key; schema366 pins a legacy/split first-fill boundary.
bool g_rrBootReady364=false,g_rrTesterReset364=false;
datetime g_rrRetryAt364=0,g_rrBootLoggedAt364=0;
string g_rrBootLogged364="";
int g_rrBootAttempts364=0;
datetime TsRRBootClock364() {return MQLInfoInteger(MQL_TESTER)?TimeCurrent():TimeLocal();}
bool TsRRBootFail364(const string reason,const int error=0)
  {
   g_rrBootReady364=false;g_rrError363=reason;
   datetime now=TsRRBootClock364();
   if(reason!=g_rrBootLogged364 || now<g_rrBootLoggedAt364 || now-g_rrBootLoggedAt364>=60)
     {
      string key=TsBasketKey();
      PrintFormat("TrueSMC RR364_BOOT_WAIT | reason=%s error=%d chartInitMayContinue=1 newEntries=PAUSED retrySeconds=5 attempt=%d enPending=%.0f enOrder=%I64u enDeal=%I64u legacyPending=%.0f epochVersion=%.0f epochBorderExists=%d noDebtReset=1 noBlindReceiptClear=1",
          reason,error,g_rrBootAttempts364,GlobalVariableGet(key+"enPending"),TsCycleLoadTicket(key,"enOrder"),TsCycleLoadTicket(key,"enDeal"),GlobalVariableGet(key+"hxReq"),GlobalVariableGet(TsRRKey363()+"v"),(int)GlobalVariableCheck(TsRRKey363()+"border"));
      g_rrBootLogged364=reason;g_rrBootLoggedAt364=now;
     }
   return false;
  }
//366 Upgrade journal IN PLACE under the account lease. Keep old assignments/TPs
// via a broker-deal boundary. v366 fences older executables (which accept v363 only).
// A torn policy write pauses for review; no automatic debt reset or marker repair.
bool TsRRPolicy366(const string key,const bool migrating,string &reason)
  {
   if(GlobalVariableCheck(key+"splitB") || GlobalVariableCheck(key+"splitH") || GlobalVariableCheck(key+"splitL"))
     {reason="PARTIAL_SPLIT_POLICY_REQUIRES_REVIEW";return false;}
   long border=(long)GlobalVariableGet(key+"border");ulong cut=TsCycleLoadTicket(key,"cut");
   if(migrating)
     {
      if(!HistorySelect(0,TimeCurrent())) {reason="POLICY_MIGRATION_HISTORY_NOT_READY";return false;}
      for(int i=0;i<HistoryDealsTotal();i++)
        {
         ulong d=HistoryDealGetTicket(i);if(d==0) {reason="POLICY_MIGRATION_DEAL_UNAVAILABLE";return false;}
         long at=HistoryDealGetInteger(d,DEAL_TIME_MSC);
         if(at>border || (at==border && d>cut)) {border=at;cut=d;}
        }
     }
   if(GlobalVariableSet(key+"splitB",(double)border)==0) {reason="SPLIT_POLICY_BOUNDARY_WRITE_FAILED";return false;}
   TsCycleStoreTicket(key,"split",cut);
   if(!GlobalVariableCheck(key+"splitH") || !GlobalVariableCheck(key+"splitL") || TsCycleLoadTicket(key,"split")!=cut)
     {reason="SPLIT_POLICY_TICKET_WRITE_FAILED";return false;}
   GlobalVariablesFlush();return true;
  }
bool TsRRPolicyReady366(const string key)
  {
   return (GlobalVariableGet(key+"v")==366 || GlobalVariableGet(key+"v")==367) && GlobalVariableCheck(key+"splitB")
          && GlobalVariableCheck(key+"splitH") && GlobalVariableCheck(key+"splitL")
          && GlobalVariableGet(key+"splitB")>=GlobalVariableGet(key+"border");
  }
bool TsRRBasePolicy367(const string key,const bool migrating,string &reason)
  {
   if(GlobalVariableCheck(key+"r1B") || GlobalVariableCheck(key+"r1H") || GlobalVariableCheck(key+"r1L"))
     {reason="PARTIAL_BASE1_POLICY_REQUIRES_REVIEW";return false;}
   long border=(long)GlobalVariableGet(key+"border");ulong cut=TsCycleLoadTicket(key,"cut");
   if(migrating)
     {
      if(!HistorySelect(0,TimeCurrent())) {reason="POLICY_MIGRATION_HISTORY_NOT_READY";return false;}
      for(int i=0;i<HistoryDealsTotal();i++)
        {
         ulong d=HistoryDealGetTicket(i);if(d==0) {reason="POLICY_MIGRATION_DEAL_UNAVAILABLE";return false;}
         long at=HistoryDealGetInteger(d,DEAL_TIME_MSC);
         if(at>border || (at==border && d>cut)) {border=at;cut=d;}
        }
     }
   if(GlobalVariableSet(key+"r1B",(double)border)==0) {reason="BASE1_POLICY_BOUNDARY_WRITE_FAILED";return false;}
   TsCycleStoreTicket(key,"r1",cut);
   if(!GlobalVariableCheck(key+"r1H") || !GlobalVariableCheck(key+"r1L") || TsCycleLoadTicket(key,"r1")!=cut)
     {reason="BASE1_POLICY_TICKET_WRITE_FAILED";return false;}
   GlobalVariablesFlush();return true;
  }
bool TsRRBaseReady367(const string key)
  {
   return GlobalVariableGet(key+"v")==367 && GlobalVariableCheck(key+"r1B")
          && GlobalVariableCheck(key+"r1H") && GlobalVariableCheck(key+"r1L")
          && GlobalVariableGet(key+"r1B")>=GlobalVariableGet(key+"border");
  }
bool TsRRInit363()
  {
   g_rrBootReady364=false;g_rrBootAttempts364++;
   if(!InpTradeSLTest || AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      return TsRRBootFail364("REQUIRE_FIXED_SL_ON_AND_HEDGING_ACCOUNT");
   string lock=TsBasketKey(),key=TsRRKey363();double lease;
   if(!TsBasketLock(lock,lease)) return TsRRBootFail364("ACCOUNT_LEASE_BUSY");
   bool ok=false;string reason="UNSPECIFIED_BOOT_WAIT";int error=0;
   do
     {
      if(MQLInfoInteger(MQL_TESTER) && !g_rrTesterReset364)
        {GlobalVariablesDeleteAll(key);g_rrTesterReset364=true;} // ONCE per tester OnInit, never each retry
      if(GlobalVariableCheck(key+"v"))
        {
         double schema=GlobalVariableGet(key+"v");
         if(schema!=363 && schema!=366 && schema!=367) {reason="EXISTING_EPOCH_SCHEMA_MISMATCH";break;}
         if(!GlobalVariableCheck(key+"border") || !GlobalVariableCheck(key+"cutH") || !GlobalVariableCheck(key+"cutL")) {reason="EXISTING_EPOCH_FIELDS_MISSING";break;}
         if(schema==367)
           {if(!TsRRPolicyReady366(key) || !TsRRBaseReady367(key)) {reason="RR367_POLICY_FIELDS_MISSING_OR_INVALID";break;}}
         else
           {
            if(schema==366 && !TsRRPolicyReady366(key)) {reason="SPLIT_POLICY_FIELDS_MISSING_OR_INVALID";break;}
            // No migration across an unresolved physical request or owned pending order.
            if(GlobalVariableGet(lock+"enPending")!=0 && !TsReviewNormalReceipt(lock)) {reason="NORMAL_ENTRY_RECEIPT_UNRESOLVED";break;}
            if(GlobalVariableGet(lock+"hxReq")!=0 && !TsResolveLegacyReceipt(lock)) {reason="LEGACY_RECEIPT_UNRESOLVED";break;}
            for(int i=OrdersTotal()-1;i>=0;i--)
              {if(OrderGetTicket(i)==0 || OrderGetInteger(ORDER_MAGIC)==(long)(InpMagic+11)) {reason="POLICY_MIGRATION_PENDING_ORDER_REQUIRES_REVIEW";break;}}
            if(reason=="POLICY_MIGRATION_PENDING_ORDER_REQUIRES_REVIEW") break;
            if(schema==363 && !TsRRPolicy366(key,true,reason)) break;
            if(!TsRRBasePolicy367(key,true,reason)) break;
            if(!TsBasketRenew(lock,lease)) {reason="ACCOUNT_LEASE_RENEW_FAILED";break;}
            if(GlobalVariableSet(key+"v",367)==0) {reason="EPOCH_COMMIT_WRITE_FAILED";break;}
            GlobalVariablesFlush();
           }
         ok=true;break;
        }
      if(GlobalVariableCheck(key+"border")) {reason="PARTIAL_EPOCH_REQUIRES_REVIEW";break;}
      // Reconcile only actual broker evidence; missing IDs remain fenced.
      if(GlobalVariableGet(lock+"enPending")!=0 && !TsReviewNormalReceipt(lock)) {reason="NORMAL_ENTRY_RECEIPT_UNRESOLVED";break;}
      if(GlobalVariableGet(lock+"hxReq")!=0 && !TsResolveLegacyReceipt(lock)) {reason="LEGACY_RECEIPT_UNRESOLVED";break;}
      bool occupied=false;
      for(int i=PositionsTotal()-1;i>=0;i--)
        {
         ulong ticket=PositionGetTicket(i);
         if(ticket==0) {occupied=true;reason="POSITION_SNAPSHOT_UNAVAILABLE";break;}
         if(TsBasketOwned()) {occupied=true;reason="OWNED_OPEN_POSITION_WITHOUT_RR_EPOCH";break;}
        }
      if(occupied) break;
      for(int i=OrdersTotal()-1;i>=0;i--)
        {
         if(OrderGetTicket(i)==0) {occupied=true;reason="ORDER_SNAPSHOT_UNAVAILABLE";break;}
         if(OrderGetInteger(ORDER_MAGIC)==(long)(InpMagic+11)) {occupied=true;reason="OWNED_PENDING_ORDER_WITHOUT_RR_EPOCH";break;}
        }
      if(occupied) break;
      ResetLastError();
      if(!HistorySelect(0,TimeCurrent())) {reason="BOOT_HISTORY_NOT_READY";error=GetLastError();break;}
      long border=(long)TimeCurrent()*1000;ulong cut=0;
      if(border<=0) {reason="SERVER_TIME_NOT_READY";break;}
      for(int i=0;i<HistoryDealsTotal();i++)
        {
         ulong d=HistoryDealGetTicket(i);
         if(d==0) {occupied=true;reason="BOOT_HISTORY_DEAL_UNAVAILABLE";break;}
         long at=HistoryDealGetInteger(d,DEAL_TIME_MSC);
         if(at>border || (at==border && d>cut)) {border=at;cut=d;}
        }
      if(occupied) break;
      if(!TsBasketRenew(lock,lease)) {reason="ACCOUNT_LEASE_RENEW_FAILED";break;}
      ResetLastError();
      if(GlobalVariableSet(key+"border",(double)border)==0) {reason="EPOCH_BORDER_WRITE_FAILED";error=GetLastError();break;}
      TsCycleStoreTicket(key,"cut",cut);
      if(!GlobalVariableCheck(key+"cutH") || !GlobalVariableCheck(key+"cutL") || TsCycleLoadTicket(key,"cut")!=cut) {reason="EPOCH_CUT_WRITE_FAILED";error=GetLastError();break;}
      if(GlobalVariableSet(key+"high",0)==0) {reason="EPOCH_HIGHWATER_WRITE_FAILED";error=GetLastError();break;}
      GlobalVariablesFlush();
      TsBasketResetState(lock); // fresh, genuinely flat, no unresolved receipts only
      if(!TsRRPolicy366(key,false,reason) || !TsRRBasePolicy367(key,false,reason)) break;
      if(GlobalVariableSet(key+"v",367)==0) {reason="EPOCH_COMMIT_WRITE_FAILED";error=GetLastError();break;}
      GlobalVariablesFlush();ok=true;
     }
   while(false);
   GlobalVariableSetOnCondition(lock+"lock",0.0,lease);
   if(!ok) return TsRRBootFail364(reason,error);
   g_rrBootReady364=true;g_rrError363="";g_rrBootLogged364="";
   Print("TrueSMC RR364_BOOT_READY | persistentSchema=367 legacyAssignments=PRESERVED splitAssignment=ONE_TOKEN_PER_NEW_POSITION chartInitIndependentOfTransientWait=1 journal=PRESERVED historicalReplayStillRequiredBeforeSend=1");
   Print("TrueSMC RR364_CFG | base=1R legacyBase=2R_PRESERVED plus=MAX_ONE_R_PER_NEW_POSITION failedCompensator=RETURN_INHERITED_AND_OWN_AS_SEPARATE_WAITING_TOKENS assignment=FIRST_FILL_ONCE scope=AUTO_MAGIC_PLUS11_ALL_SYMBOLS R=ACTUAL_ENTRY_TO_FIXED_SL_PRICE_DISTANCE feesReduceNetR=1 basketPercentExit=OFF basketBE=OFF sizeMultiplier=NONE hedgeSender=ABSENT restart=HISTORY_REPLAY");
   return true;
  }
bool TsRRStart364()
  {
   g_rrBootReady364=false;g_rrTesterReset364=false;g_rrBootAttempts364=0;
   g_rrRetryAt364=0;g_rrBootLogged364="";g_rrBootLoggedAt364=0;
   // Actual unsupported configuration remains a precise configuration error.
   if(!InpTradeSLTest || AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      return TsRRBootFail364("REQUIRE_FIXED_SL_ON_AND_HEDGING_ACCOUNT");
   TsRRInit363();
   g_rrRetryAt364=TsRRBootClock364()+5;
   PrintFormat("TrueSMC RR364_ATTACH | rrEpochReady=%d chartInitMayContinue=1 entriesNeedReadyEpochAndHistory=1 waitingDoesNotDetachEA=1",(int)g_rrBootReady364);
   return true; // temporary/persistent review-state is NOT INIT_PARAMETERS_INCORRECT
  }
void TsRRBootPulse364()
  {
   if(g_rrBootReady364) return;
   datetime now=TsRRBootClock364();
   if(now<g_rrRetryAt364 && g_rrRetryAt364-now<=5) return;
   g_rrRetryAt364=now+5;
   TsRRInit363(); // obtains its own account lease; invoke BEFORE TsBasketLock
  }
bool TsRRSync363()
  {
   if(!g_rrBootReady364) return TsRRFail363("RR_BOOT_NOT_READY364");
   string key=TsRRKey363();
   if(!TsRRPolicyReady366(key) || !TsRRBaseReady367(key) || !GlobalVariableCheck(key+"border")) return TsRRFail363("MISSING_PERSISTENT_EPOCH");
   long border=(long)GlobalVariableGet(key+"border");ulong cut=TsCycleLoadTicket(key,"cut");
   if(border<=0 || !HistorySelect((datetime)(border/1000),TimeCurrent())) return TsRRFail363("HISTORY_UNAVAILABLE");
   int total=HistoryDealsTotal();
   int oldN=(int)GlobalVariableGet(key+"high");
   TsRRDeal363 deals[];if(ArrayResize(deals,total)!=total) return TsRRFail363("ALLOCATION_FAILED");int dn=0;
   for(int i=0;i<total;i++)
     {
      ulong d=HistoryDealGetTicket(i);if(d==0) return TsRRFail363("MISSING_DEAL");
      long at=HistoryDealGetInteger(d,DEAL_TIME_MSC);
      if(at<border || (at==border && d<=cut)) continue;
      deals[dn].ticket=d;deals[dn].at=at;dn++;
     }
   if(dn>1) TsRRSort363(deals,0,dn-1);
   if(dn<oldN) return TsRRFail363("HISTORY_SHRANK_RESTORE_HISTORY_DO_NOT_RESET");
   uint digest=2166136261;
   for(int j=0;j<dn;j++)
     {
      digest=(digest^(uint)deals[j].ticket)*16777619;
      digest=(digest^(uint)(deals[j].ticket>>32))*16777619;
      if(j+1==oldN && digest!=(uint)GlobalVariableGet(key+"digest")) return TsRRFail363("HISTORY_PREFIX_CHANGED_RESTORE_HISTORY");
     }
   ArrayResize(g_rrPositions363,0);g_rrWaiting363=0;
   for(int i=0;i<dn;i++)
     {
      ulong d=deals[i].ticket,id=(ulong)HistoryDealGetInteger(d,DEAL_POSITION_ID);
      long type=HistoryDealGetInteger(d,DEAL_TYPE),entry=HistoryDealGetInteger(d,DEAL_ENTRY);
      if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL) continue;
      int k=TsRRFind363(id);
      bool own=HistoryDealGetInteger(d,DEAL_MAGIC)==(long)(InpMagic+11);
      if(k<0 && !own) continue; // manual positions excluded; owned manual exits matched by ID
      double v=HistoryDealGetDouble(d,DEAL_VOLUME),price=HistoryDealGetDouble(d,DEAL_PRICE);
      if(id==0 || !MathIsValidNumber(v) || !MathIsValidNumber(price) || v<=0 || price<=0) return TsRRFail363("INVALID_DEAL_DATA");
      if(entry==DEAL_ENTRY_IN)
        {
         ulong order=(ulong)HistoryDealGetInteger(d,DEAL_ORDER);
         if(!own || order==0) return TsRRFail363("MIXED_POSITION_OWNERSHIP");
         if(k<0)
           {
            // Historical initial-order SL is immutable evidence, not current/manual SL.
            double stop=HistoryOrderGetDouble(order,ORDER_SL);
            string symbol=HistoryDealGetString(d,DEAL_SYMBOL);bool buy=type==DEAL_TYPE_BUY;
            if(symbol=="" || !MathIsValidNumber(stop) || stop<=0 || (buy?stop>=price:stop<=price)) return TsRRFail363("INITIAL_ORDER_SL_NOT_READY_OR_INVALID");
            k=ArraySize(g_rrPositions363);if(ArrayResize(g_rrPositions363,k+1)!=k+1) return TsRRFail363("ALLOCATION_FAILED");
            g_rrPositions363[k].id=id;g_rrPositions363[k].order=order;g_rrPositions363[k].symbol=symbol;g_rrPositions363[k].buy=buy;
            long split=(long)GlobalVariableGet(key+"splitB");ulong splitTicket=TsCycleLoadTicket(key,"split");
            bool legacy=deals[i].at<split || (deals[i].at==split && d<=splitTicket);
            long r1=(long)GlobalVariableGet(key+"r1B");ulong r1Ticket=TsCycleLoadTicket(key,"r1");
            bool priorBase=deals[i].at<r1 || (deals[i].at==r1 && d<=r1Ticket);
            g_rrPositions363[k].baseR=priorBase?2:1; // FIRST fill only, partials never reassign
            bool assigned=legacy?TsRRAssign363(g_rrWaiting363,g_rrPositions363[k].inherited):TsRRAssignOne366(g_rrWaiting363,g_rrPositions363[k].inherited);
            if(!assigned) return TsRRFail363("DEBT_OVERFLOW");
            g_rrPositions363[k].entered=0;g_rrPositions363[k].remaining=0;g_rrPositions363[k].priceVolume=0;g_rrPositions363[k].stop=stop;g_rrPositions363[k].anyStop=false;g_rrPositions363[k].closed=false;
           }
         if(g_rrPositions363[k].closed || g_rrPositions363[k].order!=order || g_rrPositions363[k].buy!=(type==DEAL_TYPE_BUY)) return TsRRFail363("UNEXPECTED_ADD_OR_REOPEN_SAME_POSITION_ID");
         g_rrPositions363[k].entered+=v;g_rrPositions363[k].remaining+=v;g_rrPositions363[k].priceVolume+=v*price;
        }
      else if(entry==DEAL_ENTRY_OUT || entry==DEAL_ENTRY_OUT_BY)
        {
         if(k<0 || g_rrPositions363[k].closed) return TsRRFail363("EXIT_WITHOUT_ENTRY_HISTORY");
         double eps=MathMax(1e-9,g_rrPositions363[k].entered*1e-8);
         if(v>g_rrPositions363[k].remaining+eps) return TsRRFail363("EXIT_VOLUME_EXCEEDS_ENTRY");
         long reason=HistoryDealGetInteger(d,DEAL_REASON);
         if(reason==DEAL_REASON_SL) g_rrPositions363[k].anyStop=true;
         g_rrPositions363[k].remaining-=v;
         if(g_rrPositions363[k].remaining<=eps)
           {
            g_rrPositions363[k].remaining=0;g_rrPositions363[k].closed=true;
            double expected=0;TsRRPosition363 p=g_rrPositions363[k];
            if(!TsRRPriceBase367(p.baseR,p.buy,p.priceVolume/p.entered,p.stop,p.inherited,SymbolInfoDouble(p.symbol,SYMBOL_TRADE_TICK_SIZE),(int)SymbolInfoInteger(p.symbol,SYMBOL_DIGITS),expected)) return TsRRFail363("CLOSED_TARGET_INVALID");
            double orderTP=HistoryOrderGetDouble((ulong)HistoryDealGetInteger(d,DEAL_ORDER),ORDER_TP);
            double intent=GlobalVariableGet(key+"hit"+IntegerToString((long)id));
            bool target=(reason==DEAL_REASON_TP && orderTP>0 && (p.buy?orderTP>=expected-1e-8:orderTP<=expected+1e-8))
                || (reason==DEAL_REASON_EXPERT && intent>0 && MathAbs(intent-expected)<1e-8 && (p.buy?price>=expected-1e-8:price<=expected+1e-8));
            if(!TsRRReturn363(g_rrWaiting363,g_rrPositions363[k].inherited,g_rrPositions363[k].anyStop,target)) return TsRRFail363("DEBT_OVERFLOW");
           }
        }
      else return TsRRFail363("NETTING_OR_REVERSAL_UNSUPPORTED");
     }
   // Broker positions must agree with replay before assigning responsibility again.
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      if(PositionGetTicket(i)==0) return TsRRFail363("POSITION_SNAPSHOT_CHANGED");
      if(!TsBasketOwned()) continue;
      int k=TsRRFind363((ulong)PositionGetInteger(POSITION_IDENTIFIER));
      if(k<0 || g_rrPositions363[k].closed || MathAbs(g_rrPositions363[k].remaining-PositionGetDouble(POSITION_VOLUME))>1e-7) return TsRRFail363("POSITION_HISTORY_NOT_RECONCILED");
      double tick=SymbolInfoDouble(g_rrPositions363[k].symbol,SYMBOL_TRADE_TICK_SIZE);
      if(tick<=0 || MathAbs(PositionGetDouble(POSITION_SL)-g_rrPositions363[k].stop)>tick*0.01) return TsRRFail363("FIXED_SL_CHANGED_EXTERNALLY_NO_OVERWRITE");
      if(MathAbs(PositionGetDouble(POSITION_PRICE_OPEN)-g_rrPositions363[k].priceVolume/g_rrPositions363[k].entered)>tick*0.01) return TsRRFail363("ENTRY_PRICE_HISTORY_NOT_RECONCILED");
     }
   for(int k=0;k<ArraySize(g_rrPositions363);k++)
     {
      if(g_rrPositions363[k].closed) continue;bool found=false;
      for(int i=PositionsTotal()-1;i>=0;i--)
        {if(PositionGetTicket(i)!=0 && (ulong)PositionGetInteger(POSITION_IDENTIFIER)==g_rrPositions363[k].id && TsBasketOwned()) {found=true;break;}}
      if(!found) return TsRRFail363("CLOSING_DEALS_NOT_YET_VISIBLE");
     }
   if(dn!=oldN)
     {
      // Write count last. A torn write fails prefix validation, never erases debt.
      if(GlobalVariableSet(key+"digest",(double)digest)==0 || GlobalVariableSet(key+"high",dn)==0) return TsRRFail363("EPOCH_PERSIST_FAILED");
      GlobalVariablesFlush();
     }
   g_rrError363="";return true;
  }
bool TsRRPrepareSend363(const bool buy,const double stop)
  {
   g_tsRRTP363=0;
   if(!TsRRSync363()) return false;
   double entry=SymbolInfoDouble(_Symbol,buy?SYMBOL_ASK:SYMBOL_BID);
   if(!TsRRPriceBase367(1,buy,entry,stop,(g_rrWaiting363>0?1:0),SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE),(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS),g_tsRRTP363)) return TsRRFail363("TARGET_PRICE_INVALID_NO_SEND");
   return true;
  }
// Rebase TP to actual volume-weighted fill, not the indicative pre-send quote.
// Fixed SL NEVER trails/widens. Broker TP stays active during terminal outages.
void TsRRWork363(const string key,double &lease)
  {
   if(TsModeOn37()) return; //37 no individual target close/SLTP installation
   if(!TsRRSync363()) return;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong ticket=PositionGetTicket(i);if(ticket==0 || !TsBasketOwned()) continue;
      int k=TsRRFind363((ulong)PositionGetInteger(POSITION_IDENTIFIER));if(k<0) continue;
      TsRRPosition363 p=g_rrPositions363[k];double target=0;
      double tick=SymbolInfoDouble(p.symbol,SYMBOL_TRADE_TICK_SIZE);
      if(!TsRRPriceBase367(p.baseR,p.buy,p.priceVolume/p.entered,p.stop,p.inherited,tick,(int)SymbolInfoInteger(p.symbol,SYMBOL_DIGITS),target)) {TsRRFail363("ACTUAL_FILL_TARGET_INVALID");continue;}
      double sl=PositionGetDouble(POSITION_SL),tp=PositionGetDouble(POSITION_TP);
      if(MathAbs(sl-p.stop)>tick*0.01) {TsRRFail363("FIXED_SL_CHANGED_EXTERNALLY_NO_OVERWRITE");continue;}
      if(MathAbs(tp-target)<=tick*0.01) continue;
      MqlTick quote;if(!SymbolInfoTick(p.symbol,quote)) continue;
      bool reached=p.buy?quote.bid>=target:quote.ask<=target;
      if(!TsBasketRenew(key,lease) || !PositionSelectByTicket(ticket) || !TsBasketOwned()) return;
      // When actual target already crossed, close THIS position only, no basket latch.
      if(reached)
        {
         if(GlobalVariableSet(TsRRKey363()+"hit"+IntegerToString((long)p.id),target)==0) continue;
         GlobalVariablesFlush(); // durable target-close intent before actual request
        }
      if(!g_bpTrade.SetTypeFillingBySymbol(p.symbol) || !TsBasketRenew(key,lease)) continue;
      bool ok=reached?g_bpTrade.PositionClose(ticket):g_bpTrade.PositionModify(ticket,sl,target);
      uint rc=g_bpTrade.ResultRetcode();TsPolicyChanged();
      PrintFormat("TrueSMC RR363_TARGET | position=%I64u ticket=%I64u inheritedStops=%I64d RR=%.0f entry=%.8f fixedSL=%.8f TP=%.8f action=%s ok=%d rc=%u",p.id,ticket,p.inherited,(double)p.baseR+(double)p.inherited,p.priceVolume/p.entered,p.stop,target,reached?"CLOSE_REACHED":"SET_TP",(int)ok,rc);
     }
  }
#endif
