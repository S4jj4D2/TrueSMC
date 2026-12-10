//14.341 serialized normal-entry boundary: actual projected account margin/broker/receipt permission ONLY.
// Serialized normal entry boundary; per-entry sizing, broker legality and send dedup retained.
#ifndef TSMC_EXPOSURE_GUARD_MQH
#define TSMC_EXPOSURE_GUARD_MQH
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_PoiEntryCore.mqh>
#define TSMC_EXPOSURE_BUILD "14.377"
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_EntryCapacity376.mqh>
// Set only while the shared account/magic cycle lease is held; never persisted as permission.
string g_tsEntryLeaseKey339="";
double g_tsEntryLease339=0;
double g_tsEntryReference339=0;
double g_tsEntrySL362=0;
double g_tsEntryTarget376=0; // scoped reference target, NEVER a broker TP or persisted permission
datetime g_tsPortfolioNotice339=0;
bool TsNormalAttempt339(const bool buy,const double lot)
  {
   if(!PeSignalPermit366() || !g_exactReady377) return false; // exact scoped confirmed receipt on EVERY physical retry
   if(!TsDirPermit45(buy?1:-1,"PHYSICAL_RETRY")) return false;
   if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="RETRY_LEASE";
   string key=g_tsEntryLeaseKey339;
   if(key=="" || key!=TsBasketKey() || !TsBasketRenew(key,g_tsEntryLease339)) return false;
   if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="RETRY_RECEIPT";
   if(!TsSepPermission368(key,g_tsEntryLease339,true)) return false;
   if(!MQLInfoInteger(MQL_TESTER) && !TerminalInfoInteger(TERMINAL_CONNECTED)) return false;
   if(!TsSafetyAllowed(key) || TsHolidayCloseWindow(_Symbol) || TsScheduledWeekendWindow() || TsWeekendWindow()) return false;
   double r,f,wn;int n;ulong worst;
   if(!TsGuardHistoryReady(key) || !TsCycleRealized(key,r,true) || !TsBasketSnapshot(f,n,worst,wn,true)) return false;
   if(TsGuardExitReached(key,r,f)) {TsGuardCommit(key,1,r+f);return false;}
   if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="RETRY_FINANCIAL_GATE";
   if(!TsEntryGateAllowed(key,buy,lot,r,f,TsExactStrategyReceipt5(g_pePermit) && g_exactReady377)) return false;
   MqlTick q;if(!SymbolInfoTick(_Symbol,q)) return false;
   double tick=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE),tv=MathMax(SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE),SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE_LOSS));
   if(!MathIsValidNumber(tick) || !MathIsValidNumber(tv) || tick<=0 || tv<=0 || !MathIsValidNumber(g_tsEntryReference339) || g_tsEntryReference339<=0) return false;
   if(buy?g_tsEntryReference339>=q.bid:g_tsEntryReference339<=q.ask) return false;
   if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="RETRY_GROSS_CAP_AND_GEOMETRY";
   if(!TsEntryPermit376(buy,lot,g_tsEntryReference339,g_tsEntryTarget376,q.bid,q.ask,g_pePermit==6,TsExactScobReceipt5(g_pePermit))) return false; // every physical retry, under shared lease
   double checkSL377=0,checkTP377=0;
   if(!TsExactPlan377(buy,g_exactBoundary377,g_exactTarget377,q.bid,q.ask,
                     SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE),_Point,_Digits,
                     (double)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL),checkSL377,checkTP377,g_pePermit==6)
      || !TsExactSame377(checkSL377,g_exactSL377) || !TsExactSame377(checkTP377,g_exactTP377)) return false;
   double retrySL=0;
   if(!TsPrepareTradeSL362(_Symbol,buy,g_tsEntryReference339,q.bid,q.ask,retrySL) || (MathAbs(retrySL-g_tsEntrySL362)>1e-8))
     {TsSLBlockLog362("RETRY",g_tsEntryReference339);return false;}
   double per=MathAbs((buy?q.ask:q.bid)-g_tsEntryReference339)/tick*tv+MathMax(0.0,InpRkCommLot);
   double legal=TsRiskBudgetVolume(lot,TsEntryBudget7(),per,SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP),SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN),SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX));
   if(legal<lot-1e-8) return false; //339 a changed quote on retry must not exceed329's original per-entry risk budget
   if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="RETRY_BROKER_AND_MARGIN";
   if(!TsBoundedOrderAllowed(_Symbol,buy,lot,buy?q.ask:q.bid,0,g_tsEntrySL362))
     {
      if(g_tsPortfolioNotice339==0 || TimeCurrent()<g_tsPortfolioNotice339 || TimeCurrent()-g_tsPortfolioNotice339>=60)
        {g_tsPortfolioNotice339=TimeCurrent();if(TsLogAllowed(1,475)) PrintFormat("TrueSMC ENTRY_PERMISSION_BLOCK341 | reason=%s projectedMarginLevel=%.2f requestedLot=%.8f noSend=1 noClip=1 manualUntouched=1",TsBoundDiag329(),g_tsProjectedMargin341,lot);}
      return false;
     }
   return TsSepPermission368(key,g_tsEntryLease339,true) && TsBasketRenew(key,g_tsEntryLease339)
       && TsCyclePrepare37(key,g_tsEntryLease339); //37 freeze baseline before first physical request
  }
bool TsOperationalInit()
  {
   if(InpTesterLocalOffsetMinutes < -1440 || InpTesterLocalOffsetMinutes>1440 || InpHolidayLeadMinutes<1 || InpHolidayLeadMinutes>1440)
     {if(TsLogAllowed(0,374)) Print("TrueSMC OPERATIONAL_CONFIG_ERROR");return false;}
   if(!TsEntryInputs376()) {Print("TrueSMC ENTRY376_CONFIG_ERROR | positive finite lot cap and reference RR required; no silent disable");return false;}
   PrintFormat("TrueSMC ENTRY376_CFG | maxGrossLots=%.8f minReferenceRR=%.8f unknownTarget=REJECT scope=ACCOUNT_BASEMAGIC_PLUS11_ALL_SYMBOLS includesPendingRemaining=1 physicalRetry=RECHECK brokerSLTP=MODE_DEPENDENT triggeredMajorCH_MinRR=WAIVED confirmedSCOB_MinRR=EXACT_1 strategyFilters=CH_AND_SCOB_BYPASS_EXCEPT_LOCAL_SCENARIO47 geometryAndGrossCap=RETAINED noVolumeClip=1 noForcedClose=1 existingOverCap=BLOCK_NEW_ONLY",InpMaxGrossLots376,InpMinReferenceRR376);
   Print("TrueSMC ENTRY_LIMITS | build=14.341 scenarioBudget=REMOVED legacy329DirectionGate=CONFIGURABLE actualProjectedMargin341=MANDATORY brokerLegalityAndUnknownOrderFences=RETAINED");
   if(MQLInfoInteger(MQL_TESTER)) GlobalVariablesDeleteAll(TsBasketKey()+"EG.");
   if(TsLogAllowed(1,375)) PrintFormat("TrueSMC OPERATIONAL_CFG | version=14.341 weekendClock=%s testerLocalOffsetMinutes=%d FridayCloseHour=%d SaturdayResumeHour=%d holidayGuard=%d leadMinutes=%d scenarioBudget=REMOVED syntheticShockMargin=REMOVED marginEntryFloor=ACTUAL_PROJECTED_ACCOUNT_341 individualSLTP=MODE_DEPENDENT legacyBasketProfitExit=DISABLED45 cycleNetTarget=ONLY_WHEN_EFFECTIVE_CYCLE_MODE fridayPolicy=EARLIER_LOCAL_OR_REPORTED_SESSION sessionLeadMinutes=30 EOD_DAILY_LIVE=NOT_ENABLED_RESEARCH_ONLY",InpWeekendLocalClock?"PC_LOCAL":"SERVER",InpTesterLocalOffsetMinutes,InpFriTimedCloseHour,InpSatResumeHour,(int)InpHolidayGuard,InpHolidayLeadMinutes);
   return true;
  }
bool TsGuardedAutoMarket(CTrade &entryTrade,const bool buy,const double requested,const double serverSL,
                         const double serverTP,const string comment,const double reference,uint &rc,const double plannedTarget376=0.0)
  {
   // EXACT2 raw geometry -> actual broker SL/TP, retaining lease/risk/receipt fences.
   rc=0; // local refusal is NOT the stale CTrade result of an older successful order
   if(!PeSignalPermit366() || !g_exactReady377 || !TsExactSame377(serverSL,g_exactSL377) || !TsExactSame377(serverTP,g_exactTP377)) return false;
   if(!TsDirPermit45(buy?1:-1,"SERIALIZED_ENTRY")) return false;
   // Caller must preserve the scoped exact SL/TP. Budget/receipt/account fences unchanged.
   // A broker SL is not a guarantee of execution at that price (gaps/slippage remain).
   if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="ACCOUNT_LEASE";
   string key=TsBasketKey();double lease;if(!TsBasketLock(key,lease)) return false;
   bool ok=false;
   do
     {
      if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="FINANCIAL_RECEIPT";
      if(!TsSepPermission368(key,lease)) break;
      if(!TsReviewNormalReceipt(key) || !TsResolveLegacyReceipt(key)) break;
      double realized,net,wn;int count;ulong worst;
      if(!TsGuardHistoryReady(key) || !TsCycleRealized(key,realized,true) || !TsBasketSnapshot(net,count,worst,wn,true)) break;
      if(TsGuardExitReached(key,realized,net)) {TsGuardCommit(key,1,realized+net);break;}
      if(!TsReviewNormalReceipt(key) || !TsResolveLegacyReceipt(key) || !TsBasketRenew(key,lease)) break;
      double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK),bid=SymbolInfoDouble(_Symbol,SYMBOL_BID),price=buy?ask:bid;
      if(!MathIsValidNumber(reference) || reference<=0 || !MathIsValidNumber(ask) || !MathIsValidNumber(bid) || bid<=0 || ask<bid) break;
      double tick=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE),tv=MathMax(SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE),SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE_LOSS));
      if(!MathIsValidNumber(tick) || !MathIsValidNumber(tv) || tick<=0 || tv<=0) break;
      if(buy?reference>=bid:reference<=ask) break;
      double protectiveSL=0;
      if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="BROKER_SL";
      if(!TsPrepareTradeSL362(_Symbol,buy,reference,bid,ask,protectiveSL)) {TsSLBlockLog362("PREPARE",reference);break;}
      double actualReference=protectiveSL;
      double per=MathAbs(price-actualReference)/tick*tv+MathMax(0.0,InpRkCommLot);
      //329 per-entry budget+round-down unchanged;339 portfolio permission NEVER clips the resulting lot.
      double lot=TsRiskBudgetVolume(requested,TsEntryBudget7(),per,
                    SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP),SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN),SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX));
      if(lot>0 && TsLogAllowed(1,502)) PrintFormat("TrueSMC R7_SEND_PLAN | balance=%.4f targetPct=%.4f budget=%.4f lot=%.8f plannedRisk=%.4f plannedPct=%.4f realSL=%.8f actualFillRiskMayDiffer=1",AccountInfoDouble(ACCOUNT_BALANCE),InpMtRisk,TsEntryBudget7(),lot,lot*per,lot*per/AccountInfoDouble(ACCOUNT_BALANCE)*100.0,actualReference);
      if(lot<=0)
        {if(InpTradeSLTest) {TsSLRefuse362("REFERENCE_RISK_BUDGET_BELOW_MINIMUM_LOT");TsSLBlockLog362("SIZING",actualReference);}break;}
      if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="GROSS_CAP_AND_GEOMETRY";
      if(!TsEntryPermit376(buy,lot,actualReference,plannedTarget376,bid,ask,g_pePermit==6,TsExactScobReceipt5(g_pePermit))) break; // no new receipt for known local refusal
      //339 baseline signal and role-size preserved; actual authorization runs inside
      // TsMarket BEFORE every physical attempt, including definite broker refusals.
      if(!TsCycleRealized(key,realized,true) || !TsBasketSnapshot(net,count,worst,wn,true)) break;
      if(TsGuardExitReached(key,realized,net)) {TsGuardCommit(key,1,realized+net);break;}
      if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="FINANCIAL_ENTRY_GATE";
      if(!TsEntryGateAllowed(key,buy,lot,realized,net,TsExactStrategyReceipt5(g_pePermit) && g_exactReady377)) break; //329 atomic final boundary, no clipping/no hedge interception
      if(!MQLInfoInteger(MQL_TESTER) && !TerminalInfoInteger(TERMINAL_CONNECTED)) {rc=TRADE_RETCODE_CONNECTION;break;}
      // Durable pre-send fence. Ambiguous broker entry results require reconciliation,
      // not a blind replacement order. This is NOT an exposure/margin risk gate.
      TsCycleStoreTicket(key,"enOrder",0);TsCycleStoreTicket(key,"enDeal",0);
      if(TsCycleLoadTicket(key,"enOrder")!=0 || TsCycleLoadTicket(key,"enDeal")!=0 || GlobalVariableSet(key+"enPending",1)==0) break;
      GlobalVariablesFlush();
      g_tsEntryLeaseKey339=key;g_tsEntryLease339=lease;g_tsEntryReference339=actualReference;g_tsEntrySL362=protectiveSL;g_tsEntryTarget376=plannedTarget376;
      if(TsExactStrategyReceipt5(g_pePermit) && g_exactReady377) g_chStage377="PHYSICAL_ATTEMPT";
      ok=TsMarket(entryTrade,buy,lot,protectiveSL,serverTP,comment,rc,true);
      if(TsExactStrategyReceipt5(g_pePermit) && !ok) g_chStage377+=StringFormat("|sendRC=%u",rc);
      lease=g_tsEntryLease339;g_tsEntryLeaseKey339="";g_tsEntryLease339=0;g_tsEntryReference339=0;g_tsEntrySL362=0;g_tsEntryTarget376=0;
      if((rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL) && TsLogAllowed(1,474)) PrintFormat("TrueSMC ENTRY_GATE_SEND329 | mode=%d buy=%d lot=%.8f trend15=%d trend60=%d bar15=%I64d bar60=%I64d ledgerNetBefore=%.4f order=%I64u rc=%u brokerReported=1 notIndependentFillProof=1",InpEntryGateMode,(int)buy,lot,g_egTrend15,g_egTrend60,(long)g_egBar15,(long)g_egBar60,realized+net,entryTrade.ResultOrder(),rc);
      if(rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL)
         PrintFormat("TrueSMC TRADE_SL362_SEND | enabled=%d reference=%.8f requestedSL=%.8f requestedLot=%.8f order=%I64u deal=%I64u rc=%u brokerReceiptNotIndependentProtectionProof=1",(int)InpTradeSLTest,reference,(TsModeOn37()?0.0:protectiveSL),lot,entryTrade.ResultOrder(),entryTrade.ResultDeal(),rc);
      TsCycleStoreTicket(key,"enOrder",g_tsAutoLocalRefusal339?0:entryTrade.ResultOrder());TsCycleStoreTicket(key,"enDeal",g_tsAutoLocalRefusal339?0:entryTrade.ResultDeal());TsPolicyChanged();
      bool uncertain=!g_tsAutoLocalRefusal339 && (rc==0 || rc==TRADE_RETCODE_TIMEOUT || rc==TRADE_RETCODE_PLACED || rc==TRADE_RETCODE_CONNECTION || rc==TRADE_RETCODE_DONE_PARTIAL || rc==TRADE_RETCODE_DONE);
      if(!uncertain) GlobalVariableSet(key+"enPending",0);
      GlobalVariablesFlush();
      if(uncertain && TsReviewNormalReceipt(key)) uncertain=false;
      if(uncertain) PrintFormat("TrueSMC AUTO_ENTRY_UNCERTAIN | rc=%u order=%I64u deal=%I64u enPending=1 awaitBrokerHistoryOrOperatorReview=1 noBlindDuplicate=1",rc,entryTrade.ResultOrder(),entryTrade.ResultDeal());
     }
   while(false);
   if(ok && TsBasketRenew(key,lease)) TsSepWork368(key,lease);
   GlobalVariableSetOnCondition(key+"lock",0.0,lease);return ok;
  }
#endif
