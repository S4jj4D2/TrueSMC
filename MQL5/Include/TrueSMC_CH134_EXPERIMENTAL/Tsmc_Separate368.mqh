//375 Initial-base step-risk sizing; balance5%/multiplier target; no NEW loss exit.
// Storage/API stays SEP368/schema368 to preserve the original base, receipts and settlement.
// Do NOT run any older build alongside370 on the same account/Magic.
#ifndef TSMC_SEPARATE368_MQH
#define TSMC_SEPARATE368_MQH
bool g_sepTesterReset368=false;
string g_sepError368="";
string TsSepKey368() {return TsBasketKey()+"SEP368.";}
bool TsSepFail368(const string why)
  {
   if(why!=g_sepError368) PrintFormat("TrueSMC SEP375_WAIT | reason=%s newEntries=PAUSED noBaseReset=1",why);
   g_sepError368=why;return false;
  }
bool TsSepPut368(const string field,const double value)
  {return GlobalVariableSet(TsSepKey368()+field,value)!=0;}
bool TsSepTicket368(const string field,const ulong ticket)
  {
   string key=TsSepKey368();TsCycleStoreTicket(key,field,ticket);
   return GlobalVariableCheck(key+field+"H") && GlobalVariableCheck(key+field+"L") && TsCycleLoadTicket(key,field)==ticket;
  }
double TsSepBase368()
  {
   string s=TsSepKey368();double b=GlobalVariableGet(s+"base");
   if(GlobalVariableGet(s+"v")!=368 || !MathIsValidNumber(b) || b<=0 || GlobalVariableGet(s+"baseCopy")!=b) return 0;
   return b;
  }
// Anchor file is a permanent anti-rebase marker. Missing GV state after expiry/loss
// is NOT guessed from this file; restore the state backup/operator review is required.
bool TsSepAnchor368(const double base,const bool create)
  {
   if(MQLInfoInteger(MQL_TESTER)) return true; // test-run local GVs only, never live common files
   string name=TsBasketKey()+"SEP368.anchor";
   if(create && FileIsExist(name,FILE_COMMON)) return TsSepFail368("ANCHOR_ALREADY_EXISTS_RESTORE_STATE");
   int f=FileOpen(name,(create?FILE_WRITE:FILE_READ)|FILE_BIN|FILE_COMMON);
   if(f==INVALID_HANDLE) return TsSepFail368("ANCHOR_FILE_UNAVAILABLE");
   bool ok=false;
   if(create)
     {
      FileWriteDouble(f,368);FileWriteDouble(f,base);FileWriteDouble(f,base);FileFlush(f);
      ok=FileSize(f)==24;
     }
   else if(FileSize(f)==24)
     {double v=FileReadDouble(f),a=FileReadDouble(f),b=FileReadDouble(f);ok=v==368 && a==base && b==base;}
   FileClose(f);return ok || TsSepFail368("ANCHOR_CORRUPT_OR_BASE_MISMATCH");
  }
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_RiskCycle370.mqh>
bool TsSepEnsure368(const string key,double &lease)
  {
   string s=TsSepKey368();
   if(GlobalVariableCheck(s+"v"))
     {
      if(TsSepBase368()<=0) return TsSepFail368("INVALID_COMMITTED_BASE");
      for(int i=0;i<8;i++)
        {
         string field=i==0?"state":i==1?"until":i==2?"flight":i==3?"targetH":i==4?"targetL":i==5?"coH":i==6?"coL":"retry";
         if(!GlobalVariableCheck(s+field)) return TsSepFail368("INCOMPLETE_COMMITTED_STATE");
        }
      double state=GlobalVariableGet(s+"state"),until=GlobalVariableGet(s+"until"),flight=GlobalVariableGet(s+"flight");
      if(!MathIsValidNumber(state) || !MathIsValidNumber(until) || !MathIsValidNumber(flight) || state<0 || state>3 || state!=(int)state || (flight!=0 && flight!=1) || until<0 || (state==3 && until<=0)) return TsSepFail368("INVALID_STATE_RESTORE_BACKUP");
      return TsSepAnchor368(TsSepBase368(),false) && TsCycleEnsure370(key,lease);
     }
   if(GlobalVariableCheck(s+"base") || GlobalVariableCheck(s+"state") || GlobalVariableCheck(s+"baseCopy")) return TsSepFail368("PARTIAL_INIT_RESTORE_STATE");
   if(!MQLInfoInteger(MQL_TESTER) && FileIsExist(TsBasketKey()+"SEP368.anchor",FILE_COMMON)) return TsSepFail368("GV_STATE_MISSING_RESTORE_BACKUP_NO_REBASE");
   double oldSchema=GlobalVariableGet(TsRRKey363()+"v");
   if(oldSchema!=0 && oldSchema!=363 && oldSchema!=366 && oldSchema!=367 && oldSchema!=368) return TsSepFail368("UNKNOWN_LEGACY_SCHEMA");
   double b=AccountInfoDouble(ACCOUNT_BALANCE);
   if(!MathIsValidNumber(b) || b<=0 || TimeCurrent()<=0) return TsSepFail368("INITIAL_BALANCE_OR_CLOCK_UNAVAILABLE");
   if(!TsSepPut368("base",b) || !TsSepPut368("baseCopy",b) || !TsSepPut368("state",0) || !TsSepPut368("until",0) || !TsSepPut368("flight",0) || !TsSepPut368("retry",0)
      || !TsSepTicket368("target",0) || !TsSepTicket368("co",0) || !TsSepTicket368("cd",0)) return TsSepFail368("INIT_WRITE_FAILED");
   if(!TsSepAnchor368(b,true) || !TsBasketRenew(key,lease)) return false;
   // Retire old RR authority IN PLACE. Debt/history fields are not deleted or replayed.
   if(GlobalVariableSet(TsRRKey363()+"v",368)==0 || !TsSepPut368("v",368)) return TsSepFail368("INIT_COMMIT_FAILED");
   GlobalVariablesFlush();
   PrintFormat("TrueSMC SEP375_READY | initialBase=%.4f sizing=CURRENT_INTEGER_STEPS_FRACTIONAL_BELOW_INITIAL floatingProfitTarget=DISABLED45 newNetLossClose=OFF individualSLTP=MODE_DEPENDENT oldCommittedSettlement=FINISH_NO_RESET scope=AUTO_MAGIC_PLUS11_ALL_SYMBOLS",b);
   return TsCycleEnsure370(key,lease);
  }
bool TsSepInit368()
  {
   if(MQLInfoInteger(MQL_TESTER) && !g_sepTesterReset368)
     {GlobalVariablesDeleteAll(TsSepKey368());TsBasketResetState(TsBasketKey());GlobalVariableSet(TsBasketKey()+"enPending",0);GlobalVariableSet(TsBasketKey()+"hxReq",0);g_sepTesterReset368=true;}
   string key=TsBasketKey();double lease;if(!TsBasketLock(key,lease)) return true; // attached, not entry permission
   if(TsSepEnsure368(key,lease))
     {
      double base=TsSepBase368(),balance=AccountInfoDouble(ACCOUNT_BALANCE);
      PrintFormat("TrueSMC SEP375_POLICY | initialBase=%.4f currentBalance=%.4f riskMultiplier=%.8f riskBalanceBasis=%.4f retiredTargetDiagnostic=%.4f newBasketProfit=OFF newLoss=OFF state=%d storage=SEP368_PRESERVED",base,balance,TsCycleMultiplier375(base,balance),TsCycleBasis370(),TsCycleTarget375(),(int)GlobalVariableGet(TsSepKey368()+"state"));
     }
   GlobalVariableSetOnCondition(key+"lock",0.0,lease);return true;
  }
// Net of only CURRENT owned open positions: P/L + swap + allocated actual entry
// commission/fee less estimated exit fee. No closed-trade realized profit is added.
bool TsSepSnapshot368(double &net,int &count)
  {
   net=0;count=0;int n=PositionsTotal();
   for(int i=n-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i);if(tk==0) return TsSepFail368("POSITION_SNAPSHOT_UNAVAILABLE");if(!TsBasketOwned()) continue;
      string symbol=PositionGetString(POSITION_SYMBOL);MqlTick q;
      if(!SymbolInfoTick(symbol,q) || q.bid<=0 || q.ask<q.bid || q.time>TimeCurrent() || TimeCurrent()-q.time>10) return TsSepFail368("STALE_OR_MISSING_QUOTE");
      double value=0;if(!TsEstimatedNet(tk,value) || !MathIsValidNumber(value)) return TsSepFail368("OPEN_POSITION_FEES_UNAVAILABLE");
      net+=value;count++;
     }
   return n==PositionsTotal() && MathIsValidNumber(net);
  }
bool TsSepOrdersClear368()
  {
   int n=OrdersTotal();for(int i=n-1;i>=0;i--)
     {if(OrderGetTicket(i)==0 || OrderGetInteger(ORDER_MAGIC)==(long)(InpMagic+11)) return false;}
   return n==OrdersTotal();
  }
// Durable pre-close fence: ambiguous results NEVER produce blind replacement requests.
bool TsSepReviewClose368()
  {
   string s=TsSepKey368();if(GlobalVariableGet(s+"flight")==0) return true;
   ulong order=TsCycleLoadTicket(s,"co"),deal=TsCycleLoadTicket(s,"cd"),target=TsCycleLoadTicket(s,"target");
   if(order==0 && deal>0 && HistoryDealSelect(deal)) order=(ulong)HistoryDealGetInteger(deal,DEAL_ORDER);
   if(order==0 || OrderSelect(order) || !HistoryOrderSelect(order)) return TsSepFail368("CLOSE_RECEIPT_UNRESOLVED_NO_BLIND_RETRY");
   long state=HistoryOrderGetInteger(order,ORDER_STATE);
   if(state!=ORDER_STATE_FILLED && state!=ORDER_STATE_CANCELED && state!=ORDER_STATE_REJECTED && state!=ORDER_STATE_EXPIRED) return false;
   if(HistoryOrderGetInteger(order,ORDER_MAGIC)!=(long)(InpMagic+11)) return TsSepFail368("CLOSE_ORDER_OWNERSHIP_MISMATCH");
   double initial=HistoryOrderGetDouble(order,ORDER_VOLUME_INITIAL),remaining=HistoryOrderGetDouble(order,ORDER_VOLUME_CURRENT),filled=0;
   if(initial<=0 || remaining<0 || remaining>initial || !HistorySelect(0,TimeCurrent())) return false;
   for(int i=0;i<HistoryDealsTotal();i++)
     {
      ulong d=HistoryDealGetTicket(i);if(d==0) return false;
      if((ulong)HistoryDealGetInteger(d,DEAL_ORDER)!=order) continue;
      long e=HistoryDealGetInteger(d,DEAL_ENTRY);
      if((ulong)HistoryDealGetInteger(d,DEAL_POSITION_ID)!=target || (e!=DEAL_ENTRY_OUT && e!=DEAL_ENTRY_OUT_BY)) return TsSepFail368("CLOSE_DEAL_POSITION_MISMATCH");
      filled+=HistoryDealGetDouble(d,DEAL_VOLUME);
     }
   if(!MathIsValidNumber(filled) || MathAbs(filled-(initial-remaining))>1e-7 || (state==ORDER_STATE_FILLED && MathAbs(filled-initial)>1e-7)) return false;
   if(!TsSepPut368("flight",0)) return false;GlobalVariablesFlush();return true;
  }
bool TsSepClearStops368(const string key,double &lease)
  {
   // EXACT2: protection is now required, not a condition to be cleared.
   return true;
}
//375 No NEW loss authorization at any balance. Keep API and old state receipts.
bool TsSepLossEnabled369(const double base,const double balance)
  {return false;}
int TsSepDecision370(const double base,const double balance,const double active,const double net,const int count)
  {
   //45 No new legacy floating-profit/loss liquidation in either mode.
   // Existing state1/2/3 commitments are recovered below, never erased.
   return 0;
  }
bool TsSepLegacyWork368(const string key,double &lease)
  {
   if(TsModeOn37()) return false; //37 legacy liquidation has no authority in cycle-only mode
   if(!TsSepEnsure368(key,lease)) return false;
   string s=TsSepKey368();int state=(int)GlobalVariableGet(s+"state");
   if(state==3)
     {
      // Even unexpected late owned fills during pause must be flattened before resumption.
      if(TsCycleOwnedCount()>0) {if(!TsSepPut368("until",0) || !TsSepPut368("state",2)) return false;GlobalVariablesFlush();state=2;}
      else if(TimeCurrent()<(datetime)GlobalVariableGet(s+"until")) return false;
      else
        {
         if(!TsReviewNormalReceipt(key) || !TsResolveLegacyReceipt(key) || !TsSepOrdersClear368()) return false;
         if(!TsCycleRestart370(key,lease) || !TsSepPut368("state",0)) return false;
         GlobalVariablesFlush();state=0;
        }
     }
   if(state==0)
     {
      if(!TsCycleSync370(key,lease)) return false;
      //45 Individual mode: keep reference bookkeeping, NEVER evaluate or
      // commit a basket target. Broker SL/TP and operational safety own exits.
      return TsSepClearStops368(key,lease);
     }
   if(!TsSepReviewClose368()) return false;
   // Stop-removal rejection must never veto an already committed full close.
   TsSepClearStops368(key,lease);
   if(TsCycleOwnedCount()==0)
     {
      if(!TsReviewNormalReceipt(key) || !TsResolveLegacyReceipt(key) || !TsSepOrdersClear368()) return TsSepFail368("FLAT_NOT_FINAL_PENDING_REQUEST_OR_ORDER");
      if(state==2)
        {
         double until=GlobalVariableGet(s+"until");if(until<=0) {until=(double)TimeCurrent()+86400;if(!TsSepPut368("until",until)) return false;GlobalVariablesFlush();}
         if(!TsSepPut368("state",3)) return false;GlobalVariablesFlush();
         PrintFormat("TrueSMC SEP375_COOLDOWN | until=%I64d full86400SecondsAfterConfirmedFlat=1",(long)until);
        }
      else {if(!TsSepPut368("state",0)) return false;GlobalVariablesFlush();}
      return false; // no entry in the same boundary that finished settlement
     }
   if(TimeCurrent()<(datetime)GlobalVariableGet(s+"retry")) return false;
   if(!TsSepPut368("retry",(double)TimeCurrent()+1)) return false;
   // One synchronous request per pass; re-snapshot on the next quote/timer callback.
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i);if(tk==0) return false;if(!TsBasketOwned()) continue;
      string symbol=PositionGetString(POSITION_SYMBOL);ulong id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
      if(!TsBasketRenew(key,lease) || !g_bpTrade.SetTypeFillingBySymbol(symbol)) return false;
      if(!TsSepTicket368("target",id) || !TsSepTicket368("co",0) || !TsSepTicket368("cd",0) || !TsSepPut368("flight",1)) return false;
      GlobalVariablesFlush();
      bool ok=g_bpTrade.PositionClose(tk);uint rc=g_bpTrade.ResultRetcode();TsPolicyChanged();
      if(!TsSepTicket368("co",g_bpTrade.ResultOrder()) || !TsSepTicket368("cd",g_bpTrade.ResultDeal())) return TsSepFail368("CLOSE_RECEIPT_WRITE_FAILED");
      bool ambiguous=rc==0 || rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL || rc==TRADE_RETCODE_PLACED || rc==TRADE_RETCODE_TIMEOUT || rc==TRADE_RETCODE_CONNECTION;
      if(!ambiguous && !TsSepPut368("flight",0)) return false;GlobalVariablesFlush();
      PrintFormat("TrueSMC SEP375_CLOSE | ticket=%I64u state=%d ok=%d rc=%u receiptPending=%d",tk,state,(int)ok,rc,(int)ambiguous);
      if(ambiguous) TsSepReviewClose368();return false;
     }
   return false;
  }
bool TsSepLegacyPermission368(const string key,double &lease,const bool reserved,const bool workDone=false)
  {
   if(!workDone && !TsSepLegacyWork368(key,lease)) return false;
   if(GlobalVariableGet(TsSepKey368()+"state")!=0 || GlobalVariableGet(TsSepKey368()+"flight")!=0) return false;
   if(TsCycleBasis370()<=0) return TsSepFail368("ACTIVE_CYCLE_EXHAUSTED_NO_NEW_ENTRY");
   if((!reserved && !TsReviewNormalReceipt(key)) || !TsResolveLegacyReceipt(key) || !TsSepOrdersClear368()) return false;
   // Old cycle ledger is now bookkeeping ONLY; it never sets sizing base or exit target.
   if(GlobalVariableGet(key+"phase")!=1 && !TsCycleStart(key)) return false;
   return true;
  }
#endif
