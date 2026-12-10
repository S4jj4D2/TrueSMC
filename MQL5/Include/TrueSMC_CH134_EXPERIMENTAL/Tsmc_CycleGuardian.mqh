// 14.341 additive protector; ordinary entry/exit managers are restored304.
// A financial guard epoch survives ordinary flat gaps. R is SIGNED net of ALL
// owned deals, not only winning exits. F deducts only remaining exit allowance.
#ifndef TSMC_CYCLE_GUARDIAN_MQH
#define TSMC_CYCLE_GUARDIAN_MQH
// 14.341 explicit shared trigger. FLOATING MAY BE NEGATIVE: no per-position or
// floating-positive gate. Closed P/L must cover residual loss AND the fixed target.
// Merely reducing a floating loss is NOT additional realized profit.
bool TsGuardTargetReached(const double realized,const double floating,const double target)
  {
   if(!MathIsValidNumber(realized) || !MathIsValidNumber(floating) || !MathIsValidNumber(target) || target<=0) return false;
   double total=realized+floating;
   return MathIsValidNumber(total) && total>=target;
  }
bool TsGuardOverdue(const ulong ticket)
  {
   if(!PositionSelectByTicket(ticket) || !TsBasketOwned()) return false;
   datetime opened=(datetime)PositionGetInteger(POSITION_TIME);
   if(opened<=0 || opened>TimeCurrent()) return false;
   MqlDateTime tm;TimeToStruct(opened,tm);
   int days=(5-tm.day_of_week+7)%7;
   datetime firstFriday=(datetime)((long)TsServerDay(opened)+(long)days*86400);
   return TimeCurrent()>=(datetime)((long)firstFriday+86400);
  }
bool TsGuardClosureDue()
  {
   return false; // 14.341 USER: profit target OR profit-armed basket breakeven; no scheduled/negative liquidation.
  }
void TsGuardAddFill(const string key,const ulong deal)
  {
   if(deal==0) {GlobalVariableSet(key+"unknownFill",1);return;}
   int n=(int)GlobalVariableGet(key+"fenceN");
   for(int i=n-1;i>=0;i--) if(TsCycleLoadTicket(key,"f"+IntegerToString(i))==deal) return;
   TsCycleStoreTicket(key,"f"+IntegerToString(n),deal);GlobalVariableSet(key+"fenceN",n+1);
   GlobalVariableSet(key+"valid",0);g_bpLedgerEpoch=-1;
  }
void TsCycleRememberFill(const ulong deal)
  {
   if(!InpCycleGuardian) return;
   string key=TsBasketKey();int phase=(int)GlobalVariableGet(key+"phase");
   if(phase==1 || phase==2) {TsGuardAddFill(key,deal);GlobalVariablesFlush();} // bookkeeping ONLY; ordinary AUTO exits remain disabled
  }
bool TsGuardHistoryReady(const string key)
  {
   if(GlobalVariableGet(key+"unknownFill")==1)
     {
      if(TsLogAllowed(0,383)) Print("TrueSMC GUARD_FILL_REVIEW | reported fill without deal id; no invented profit/baseline; guardian entries/next epoch paused pending reconciliation; committed liquidation continues");
      return false;
     }
   int n=(int)GlobalVariableGet(key+"fenceN");
   for(int i=0;i<n;i++)
     {
      ulong deal=TsCycleLoadTicket(key,"f"+IntegerToString(i));
      if(deal==0 || !HistoryDealSelect(deal)) return false;
     }
   return true;
  }
void TsGuardCommit(const string key,const int requestedReason,const double net)
  {
   int reason=requestedReason;
   if(reason==1 && GlobalVariableGet(key+"phase")==1 && InpBasketBeOn340 && GlobalVariableGet(key+"beArmed340")==1 && GlobalVariableGet(key+"beEpoch340")==GlobalVariableGet(key+"start") && net<=1e-8 && net<GlobalVariableGet(key+"target")) reason=5;
   if(reason!=1 && reason!=3 && reason!=5) return; // profit target OR profit-armed basket breakeven only; NO forced negative liquidation
   GlobalVariableSet(key+"settleReason",reason);GlobalVariableSet(key+"pending",1);
   GlobalVariableSet(key+"phase",2);GlobalVariableSet(key+"retry",0);GlobalVariableSet(key+"flatAt",0);
   GlobalVariablesFlush();
   if(TsLogAllowed(1,381)) PrintFormat("TrueSMC GUARD_COMMIT | reason=%s netAtTrigger=%.4f target=%.4f latch=UNTIL_ALL_AUTO_FLAT ordinaryExits=DISABLED triggerMetric=SIGNED_REALIZED_PLUS_FLOATING negativeFloatingAllowed=1",reason==5?"PROFIT_ARMED_BASKET_BE340":(reason==3?"LEGACY_RECOVERY_BREAKEVEN":"TARGET"),net,TsGuardGoal(key));
  }
void TsGuardResume(const string key)
  {
   // A forced closure below target does not erase its loss or prior earned profit.
   // Keep balance/start/cut/realized; clear only fulfilled execution/cooldown state.
   GlobalVariableSet(key+"phase",1);GlobalVariableSet(key+"pending",0);
   GlobalVariableSet(key+"settleReason",0);GlobalVariableSet(key+"resume",0);
   GlobalVariableSet(key+"flatAt",0);GlobalVariableSet(key+"retry",0);GlobalVariableSet(key+"until",0);
   GlobalVariablesFlush();
   if(TsLogAllowed(1,386)) PrintFormat("TrueSMC GUARD_RESUME | fixedBase=%.4f signedRealized=%.4f target=%.4f priorClosureNetRetained=1",GlobalVariableGet(key+"balance"),GlobalVariableGet(key+"realized"),GlobalVariableGet(key+"target"));
  }
bool TsGuardClose(const string key,double &lease,const ulong ticket)
  {
   return false; //363 basket close route retired
   if(!InpCycleGuardian || GlobalVariableGet(key+"phase")!=2 || GlobalVariableGet(key+"pending")!=1 || !TsBasketRenew(key,lease)) return false;
   int reason=(int)GlobalVariableGet(key+"settleReason");if(reason!=1 && reason!=3 && reason!=5) return false; //340 reason5: new340 profit BE or preserved committed337/338 BE
   if(!PositionSelectByTicket(ticket) || !TsBasketOwned()) return false;
   string symbol=PositionGetString(POSITION_SYMBOL);
   if(!g_bpTrade.SetTypeFillingBySymbol(symbol) || !TsBasketRenew(key,lease)) return false;
   if(!PositionSelectByTicket(ticket) || !TsBasketOwned()) return false;
   bool ok=g_bpTrade.PositionClose(ticket);uint rc=g_bpTrade.ResultRetcode();TsPolicyChanged();
   if(rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL) TsGuardAddFill(key,g_bpTrade.ResultDeal());
   GlobalVariablesFlush();
   if(TsLogAllowed((ok && rc==TRADE_RETCODE_DONE)?1:0,382))
      PrintFormat("TrueSMC GUARD_CLOSE | ticket=%I64u sym=%s reason=%d ok=%d rc=%u continueUntilFlat=1",ticket,symbol,reason,(int)(ok && rc==TRADE_RETCODE_DONE),rc);
   return ok && rc==TRADE_RETCODE_DONE;
  }
void TsGuardStatus(const string key,const double realized,const double floating,const int count)
  {
   long day=(long)TimeCurrent()/86400;if(GlobalVariableGet(key+"reportDay")==day) return;
   GlobalVariableSet(key+"reportDay",(double)day);
   if(TsLogAllowed(1,350)) PrintFormat("TrueSMC CYCLE_STATUS | base=%.4f currentBalance=%.4f signedRealized=%.4f floatingNet=%.4f cycleNet=%.4f profitTarget=%.4f effectiveExitGoal=%.4f recovery=%d open=%d",GlobalVariableGet(key+"balance"),AccountInfoDouble(ACCOUNT_BALANCE),realized,floating,realized+floating,GlobalVariableGet(key+"target"),TsGuardGoal(key),0,count);
  }
void TsGuardWork(const string key,double &lease)
  {
   return; //363 old basket state must never close individual-RR trades
   int count=TsCycleOwnedCount(),phase=(int)GlobalVariableGet(key+"phase");
   //326 explicit USER cancels old LOSS/forced-closure debt, never a target/BE latch.
   if(phase==2 && (GlobalVariableGet(key+"settleReason")==2 || GlobalVariableGet(key+"settleReason")==4))
     {
      TsGuardResume(key);phase=1;
      if(TsLogAllowed(0,390)) Print("TrueSMC TARGET_ONLY_MIGRATION | legacyLossOrForcedClosureCancelled=1 financialBaseAndNetRetained=1 targetCommitmentsPreserved=1");
     }
   if(phase==3)
     {
      if(count>0)
        {if(TsLogAllowed(0,347)) Print("TrueSMC GUARD_EXTERNAL_AUTO_DURING_COOLDOWN | entry gate bypassed externally; defer until cooldown then inspect overdue closure, no invented profit trigger");}
      if(TimeCurrent()<(datetime)GlobalVariableGet(key+"until")) return;
      if(GlobalVariableGet(key+"resume")==1 || count>0) {TsGuardResume(key);phase=1;}
      else {TsBasketResetState(key);return;}
     }
   if(phase==0)
     {
      if(count==0 || !TsCycleStart(key)) return;
      phase=1;
     }
   //322 evaluate BEFORE migration/requests/history; known positions may be closed
   // even while an old accepted order is unresolved. Settlement waits for receipt.
   if(phase!=2 && !TsCycleSyncTarget(key)) return; //314 lock held: update before any uncommitted target decision
   if(phase==2 && GlobalVariableGet(key+"pending")==1 && GlobalVariableGet(key+"settleReason")==0)
      TsGuardCommit(key,1,0); // adopt previously committed target across upgrade
   if(phase==1 && (!TsReviewNormalReceipt(key) || !TsResolveLegacyReceipt(key))) return; // signed ledger must include every accepted entry
   if(phase==1 && count==0)
     {
      double realized;if(!TsGuardHistoryReady(key) || !TsCycleRealized(key,realized,true)) return;
      TsGuardStatus(key,realized,0,0);
      if(!TsGuardExitReached(key,realized,0)) return; // KEEP financial epoch, NO ordinary-flat cooldown/reset
      TsGuardCommit(key,1,realized);phase=2;
     }
   if(phase==1)
     {
      double realized,net,worstNet;int n;ulong worst;
      if(!TsGuardHistoryReady(key) || !TsCycleRealized(key,realized,true)) return;
      if(!TsBasketSnapshot(net,n,worst,worstNet,true)) return;
      TsGuardStatus(key,realized,net,n);
      if(!TsGuardExitReached(key,realized,net)) return;
      if(!TsCycleRealized(key,realized,true) || !TsBasketSnapshot(net,n,worst,worstNet,true) || !TsGuardExitReached(key,realized,net)) return;
      TsGuardCommit(key,1,realized+net);phase=2;
     }
   if(phase!=2 || GlobalVariableGet(key+"pending")!=1) return;
   bool requestsSettled=(TsReviewNormalReceipt(key) && TsResolveLegacyReceipt(key)); // close KNOWN positions now; retain target latch until all broker requests terminal
   if(count>0) GlobalVariableSet(key+"flatAt",0); // a late fill restarts actual-flat cooldown timestamp
   if(count==0)
     {
      if(GlobalVariableGet(key+"flatAt")==0) GlobalVariableSet(key+"flatAt",(double)TimeCurrent());
      if(requestsSettled && TsGuardHistoryReady(key)) TsCycleFinish(key);
      return;
     }
   if(TimeCurrent()<(datetime)GlobalVariableGet(key+"retry")) return;
   GlobalVariableSet(key+"retry",(double)TimeCurrent()+1);
   // One attempt per owned ticket per pass. One unavailable symbol must NOT starve
   // other executable symbols; failed/partial tickets are retried on later passes.
   ulong tickets[];int total=PositionsTotal(),n=0;if(ArrayResize(tickets,total)!=total) return;
   for(int i=total-1;i>=0;i--)
     {ulong t=PositionGetTicket(i);if(t!=0 && TsBasketOwned()) {tickets[n]=t;n++;}}
   for(int i=0;i<n;i++) TsGuardClose(key,lease,tickets[i]);
   if(TsCycleOwnedCount()==0)
     {
      if(GlobalVariableGet(key+"flatAt")==0) GlobalVariableSet(key+"flatAt",(double)TimeCurrent());
      if((TsReviewNormalReceipt(key) && TsResolveLegacyReceipt(key)) && TsGuardHistoryReady(key)) TsCycleFinish(key);
     }
  }
#endif
