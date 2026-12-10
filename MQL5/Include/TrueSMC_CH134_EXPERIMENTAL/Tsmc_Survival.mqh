//14.341 USER removed scenario budget AND synthetic-shock margin. Actual account/broker permission only.
//346 emergency hedge/recovery senders removed; normal entries preserved; no new loss exit.
#ifndef TSMC_SURVIVAL_MQH
#define TSMC_SURVIVAL_MQH
bool TsSafetyPct(const double x) {return MathIsValidNumber(x) && x>0 && x<100;}
//326 explicit USER reversal: no NEW account/cycle/floating loss liquidation.
// Previously stored safe.paused/cycleTrip are NOT consulted or financial-reset.
bool TsSafetyInit()
  {
   bool valid=TS_SURVIVAL_POLICY && MathIsValidNumber(InpMinPostMarginLevel) && InpMinPostMarginLevel>=500;
   Print("TrueSMC ENTRY_POLICY341 | scenarioBudget=REMOVED syntheticShockMargin=REMOVED actualProjectedMarginFloor=INPUT emergencyHedge=REMOVED recovery=OFF profitBE=OFF363 discretionaryLossExit=OFF brokerSL362=SEE_INPUT noSurvivalGuarantee=1");
   return valid;
  }
bool TsSafetyAllowed(const string key)
  {
   if(!TS_SURVIVAL_POLICY) return true;
   double eq=AccountInfoDouble(ACCOUNT_EQUITY),bal=AccountInfoDouble(ACCOUNT_BALANCE);
   return MathIsValidNumber(eq) && MathIsValidNumber(bal) && eq>0 && bal>0 && GlobalVariableGet(key+"phase")!=2;
  }
//346 retained permission API for normal entries only.
// NO synthetic shock estimate, gross exposure budget, ATR-series dependency or down-clipping.
string g_tsBoundReason="";
double g_tsProjectedMargin341=0;
string TsBoundDiag329() {return g_tsBoundReason;}
bool TsBoundRefuse(const string reason) {g_tsBoundReason=reason;return false;}
bool TsBoundedOrderAllowed(const string symbol,const bool buy,const double lot,const double price,const int kind,const double serverSL)
  {
   g_tsBoundReason="";g_tsProjectedMargin341=0;
   if(!TS_SURVIVAL_POLICY) return false; //339 fail closed: this entry permission is mandatory
   if(kind<0 || kind>2 || !MathIsValidNumber(lot) || lot<=0 || !TsSafetyAllowed(TsBasketKey())) return TsBoundRefuse("INVALID_OR_SAFETY_PAUSED");
   double eq=AccountInfoDouble(ACCOUNT_EQUITY),bal=AccountInfoDouble(ACCOUNT_BALANCE),base=MathMin(eq,bal);
   if(!MathIsValidNumber(base) || base<=0) return TsBoundRefuse("INVALID_ACCOUNT_BASE");
   // Financial/receipt validity retained; NO loss buffer or synthetic scenario used.
   MqlTick quote;double fee=0,entryPnl=0,realized=0,floating=0,wn=0;int owned=0;ulong worst=0;
   if(!SymbolInfoTick(symbol,quote) || !MathIsValidNumber(quote.bid) || !MathIsValidNumber(quote.ask) || quote.bid<=0 || quote.ask<quote.bid || TimeCurrent()<quote.time || TimeCurrent()-quote.time>10 || !MathIsValidNumber(price) || price<=0 || !TsEntryCommission(symbol,fee) || !OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,symbol,lot,price,buy?quote.bid:quote.ask,entryPnl) || !MathIsValidNumber(entryPnl) || !TsCycleRealized(TsBasketKey(),realized,true) || !TsBasketSnapshot(floating,owned,worst,wn,true)) return TsBoundRefuse("FINANCE_OR_QUOTE_UNAVAILABLE");
   if(true) // EXACT2 real broker SL is mandatory
     {
      double checkedSL=0;
      if(kind!=0 || serverSL<=0 || !TsPrepareTradeSL362(symbol,buy,serverSL,quote.bid,quote.ask,checkedSL) || MathAbs(checkedSL-serverSL)>1e-8)
         return TsBoundRefuse("INVALID_REQUIRED_BROKER_SL");
     }
   //326 fee/finance validity remains, but no disabled2% loss-headroom veto.
   double cost=MathMax(0.,-entryPnl)+fee*lot;
   if(!MathIsValidNumber(cost)) return TsBoundRefuse("INVALID_ENTRY_COST");
   int on=OrdersTotal();
   for(int i=0;i<on;i++) {if(OrderGetTicket(i)==0) return TsBoundRefuse("PENDING_SCAN_UNAVAILABLE");if(OrderGetInteger(ORDER_MAGIC)==(long)(InpMagic+11)) return TsBoundRefuse("OWNED_PENDING_ORDER_FENCE");}
   if(on!=OrdersTotal()) return TsBoundRefuse("PENDING_SCAN_CHANGED");
   double room=0;if(!TsEntryBrokerRoom(symbol,buy?1:-1,lot,room) || room<lot-1e-8) return TsBoundRefuse("BROKER_DIRECTIONAL_VOLUME_ROOM");
   MqlTradeRequest request={};MqlTradeCheckResult check={};
   request.action=TRADE_ACTION_DEAL;request.magic=InpMagic+11;request.symbol=symbol;request.volume=lot;request.price=price;request.sl=TsModeOn37()?0.0:serverSL;request.tp=TsModeOn37()?0.0:g_exactTP377;request.deviation=30;request.type=buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL;
   long filling=SymbolInfoInteger(symbol,SYMBOL_FILLING_MODE);
   request.type_filling=((filling & SYMBOL_FILLING_FOK)!=0)?ORDER_FILLING_FOK:(((filling & SYMBOL_FILLING_IOC)!=0)?ORDER_FILLING_IOC:ORDER_FILLING_RETURN);
   if(!OrderCheck(request,check) || (check.retcode!=0 && check.retcode!=TRADE_RETCODE_DONE) || !MathIsValidNumber(check.equity) || !MathIsValidNumber(check.margin) || !MathIsValidNumber(check.margin_free) || check.equity<=0 || check.margin<0 || check.margin_free<0) return TsBoundRefuse("BROKER_ORDER_CHECK_FAILED");
   double projectedEquity=MathMin(eq,check.equity);
   g_tsProjectedMargin341=check.margin>0?projectedEquity/check.margin*100:0;
   if(!(projectedEquity>0 && (check.margin==0 || g_tsProjectedMargin341>=InpMinPostMarginLevel))) return TsBoundRefuse("PROJECTED_ACCOUNT_MARGIN_FLOOR");
   g_tsBoundReason="ALLOWED";return true;
  }
#endif
