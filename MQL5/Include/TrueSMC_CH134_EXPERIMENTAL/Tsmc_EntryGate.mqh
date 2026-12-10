//329 Experimental permission layer. Existing signal/context/size retained; no order/exit creation.
#ifndef TSMC_ENTRY_GATE_MQH
#define TSMC_ENTRY_GATE_MQH
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_EntryGateCore.mqh>
int g_egTrend15=0,g_egTrend60=0,g_egLastWhy=0;
bool g_egOk15=false,g_egOk60=false,g_egOkEntry=false,g_egUp=false,g_egDown=false;
datetime g_egBar15=0,g_egBar60=0,g_egBarEntry=0,g_egAttempt15=0,g_egAttempt60=0,g_egAttemptEntry=0,g_egNotice[2];
long g_egCalls=0,g_egPass=0,g_egDirectionBlocks=0,g_egDangerBlocks=0,g_egMarginBlocks=0,g_egDataBlocks=0,g_egDay=-1;
bool EgRatesValid(const MqlRates &r[],const int n)
  {
   if(ArraySize(r)<n) return false;
   for(int i=0;i<n;i++)
      if(r[i].time<=0 || !MathIsValidNumber(r[i].close) || !MathIsValidNumber(r[i].high) || !MathIsValidNumber(r[i].low) || r[i].low<=0 || r[i].high<r[i].low || r[i].close<r[i].low || r[i].close>r[i].high || (i>0 && r[i].time>=r[i-1].time)) return false;
   return true;
  }
bool EgReadTrend(const ENUM_TIMEFRAMES tf,datetime &cached,datetime &attempt,bool &ok,int &trend)
  {
   datetime b=iTime(_Symbol,tf,1),now=TimeCurrent();
   if(b<=0 || now<b+PeriodSeconds(tf) || now-b>3*PeriodSeconds(tf)) return false;
   if(cached==b && ok) return true;
   if(attempt==now) return false; // no busy-loop CopyRates while history unavailable
   attempt=now;ok=false;MqlRates r[];ArraySetAsSeries(r,true);
   if(CopyRates(_Symbol,tf,1,128,r)!=128 || !EgRatesValid(r,128) || r[0].time!=b) return false;
   double cl[128],hi[128],lo[128];
   for(int i=0;i<128;i++) {cl[i]=r[127-i].close;hi[i]=r[127-i].high;lo[i]=r[127-i].low;}
   trend=EgTrend128(cl,hi,lo);cached=b;ok=true;return true;
  }
bool EgReadBreak()
  {
   datetime b=iTime(_Symbol,InpEntryTF,1),now=TimeCurrent();
   if(b<=0 || now<b+PeriodSeconds(InpEntryTF) || now-b>3*PeriodSeconds(InpEntryTF)) return false;
   if(g_egBarEntry==b && g_egOkEntry) return true;
   if(g_egAttemptEntry==now) return false;
   g_egAttemptEntry=now;g_egOkEntry=false;MqlRates r[];ArraySetAsSeries(r,true);
   if(CopyRates(_Symbol,InpEntryTF,1,17,r)!=17 || !EgRatesValid(r,17) || r[0].time!=b) return false;
   double atr=0,hi=r[1].high,lo=r[1].low;
   for(int i=0;i<14;i++) atr+=MathMax(r[i].high-r[i].low,MathMax(MathAbs(r[i].high-r[i+1].close),MathAbs(r[i].low-r[i+1].close)));
   atr/=14.0;if(!(atr>0)) return false;
   for(int i=2;i<=8;i++) {hi=MathMax(hi,r[i].high);lo=MathMin(lo,r[i].low);}
   double impulse=r[0].close-r[3].close;
   g_egUp=r[0].close>hi+0.10*atr && impulse>=0.75*atr;
   g_egDown=r[0].close<lo-0.10*atr && impulse<=-0.75*atr;
   g_egBarEntry=b;g_egOkEntry=true;return true;
  }
bool TsEntryGateRefuse(const int why,const int side,const double cycleNet,const double base,const double net,const double lot)
  {
   g_egLastWhy=why;
   if(why==68) g_egDirectionBlocks++;
   else if(why==69) g_egDangerBlocks++;
   else if(why==71) g_egMarginBlocks++;
   else g_egDataBlocks++;
   int k=side>0?1:0;datetime now=TimeCurrent();
   if(now-g_egNotice[k]>=300 && TsLogAllowed(2,471))
     {g_egNotice[k]=now;PrintFormat("TrueSMC ENTRY_GATE329 | why=%d mode=%d side=%d trend15=%d trend60=%d signedCycleNet=%.4f base=%.4f netLot=%.8f candidateLot=%.8f VETO_ONLY_NO_SIZE_OR_EXIT=1",why,InpEntryGateMode,side,g_egTrend15,g_egTrend60,cycleNet,base,net,lot);}
   return false;
  }
bool TsEntryGateAllowed(const string key,const bool buy,const double lot,const double realized,const double floating,const bool bypassStrategy=false)
  {
   g_egCalls++;g_egLastWhy=0;int side=buy?1:-1;
   double base=GlobalVariableGet(key+"balance"),net=0,cycleNet=realized+floating;
   if(!bypassStrategy && InpEntryGateMode>0)
     {
      bool valid=InpEntryGateMode==1?EgReadTrend(PERIOD_M15,g_egBar15,g_egAttempt15,g_egOk15,g_egTrend15):EgReadTrend(PERIOD_H1,g_egBar60,g_egAttempt60,g_egOk60,g_egTrend60);
      if(InpEntryGateMode==3) valid=EgReadBreak() && valid;
      if(!valid) return TsEntryGateRefuse(70,side,cycleNet,base,net,lot);
      int why=EgDirectionWhy(InpEntryGateMode,side,g_egTrend15,g_egTrend60,g_egUp,g_egDown);
      if(why!=0) return TsEntryGateRefuse(why,side,cycleNet,base,net,lot);
     }
   if(InpEntryDangerLossPct>0 || InpEntryMinMarginLevel>0)
     {
      if(!MathIsValidNumber(base) || base<=0 || !MathIsValidNumber(cycleNet) || !TsOwnedNetNow(_Symbol,net)) return TsEntryGateRefuse(70,side,cycleNet,base,net,lot);
      bool increasing=EgIncreasing(net,side,lot);
      if(EgDangerBlocked(InpEntryDangerLossPct,base,cycleNet,increasing)) return TsEntryGateRefuse(69,side,cycleNet,base,net,lot);
      if(increasing && InpEntryMinMarginLevel>0)
        {
         MqlTick q;if(!SymbolInfoTick(_Symbol,q) || TimeCurrent()<q.time || TimeCurrent()-q.time>10 || q.bid<=0 || q.ask<q.bid) return TsEntryGateRefuse(70,side,cycleNet,base,net,lot);
         MqlTradeRequest request={};MqlTradeCheckResult check={};
         request.action=TRADE_ACTION_DEAL;request.magic=InpMagic+11;request.symbol=_Symbol;request.volume=lot;request.price=buy?q.ask:q.bid;request.sl=0;request.tp=0;request.deviation=30;request.type=buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL;
         long filling=SymbolInfoInteger(_Symbol,SYMBOL_FILLING_MODE);
         request.type_filling=((filling & SYMBOL_FILLING_FOK)!=0)?ORDER_FILLING_FOK:(((filling & SYMBOL_FILLING_IOC)!=0)?ORDER_FILLING_IOC:ORDER_FILLING_RETURN);
         if(!OrderCheck(request,check) || (check.retcode!=0 && check.retcode!=TRADE_RETCODE_DONE) || !MathIsValidNumber(check.equity) || !MathIsValidNumber(check.margin) || !MathIsValidNumber(check.margin_free) || check.equity<=0 || check.margin<0 || check.margin_free<0) return TsEntryGateRefuse(71,side,cycleNet,base,net,lot);
         if(check.margin>0 && check.equity*100.0<InpEntryMinMarginLevel*check.margin) return TsEntryGateRefuse(71,side,cycleNet,base,net,lot);
        }
     }
   g_egPass++;return true;
  }
void TsEntryGateSummary(const bool isFinal=false)
  {
   long day=(long)TimeCurrent()/86400;
   if(!isFinal && day==g_egDay) return;
   g_egDay=day;
   if(TsLogAllowed(1,472)) PrintFormat("TrueSMC ENTRY_GATE_SUMMARY329 | final=%d mode=%d calls=%I64d pass=%I64d directionVeto=%I64d dangerVeto=%I64d marginVeto=%I64d dataVeto=%I64d projectedMarginFloor=%.2f dangerLossPct=%.2f noStopoutGuarantee=1",(int)isFinal,InpEntryGateMode,g_egCalls,g_egPass,g_egDirectionBlocks,g_egDangerBlocks,g_egMarginBlocks,g_egDataBlocks,InpEntryMinMarginLevel,InpEntryDangerLossPct);
  }
bool TsEntryGateInit()
  {
   if(InpEntryGateMode<0 || InpEntryGateMode>3 || !MathIsValidNumber(InpEntryDangerLossPct) || InpEntryDangerLossPct<0 || InpEntryDangerLossPct>=100 || !MathIsValidNumber(InpEntryMinMarginLevel) || InpEntryMinMarginLevel<0 || InpEntryMinMarginLevel>100000) return false;
   g_egTrend15=0;g_egTrend60=0;g_egLastWhy=0;g_egOk15=false;g_egOk60=false;g_egOkEntry=false;g_egUp=false;g_egDown=false;
   g_egBar15=0;g_egBar60=0;g_egBarEntry=0;g_egAttempt15=0;g_egAttempt60=0;g_egAttemptEntry=0;g_egNotice[0]=0;g_egNotice[1]=0;
   g_egCalls=0;g_egPass=0;g_egDirectionBlocks=0;g_egDangerBlocks=0;g_egMarginBlocks=0;g_egDataBlocks=0;g_egDay=-1;
   if(TsLogAllowed(1,473)) PrintFormat("TrueSMC ENTRY_GATE_CFG329 | mode=%d dangerLossPct=%.2f minProjectedMarginLevel=%.2f closedBarsOnly=1 volumeScaling=OFF selectedRoleShares=PRESERVED TEST_CANDIDATE_NOT_VALIDATED=1",InpEntryGateMode,InpEntryDangerLossPct,InpEntryMinMarginLevel);
   return true;
  }
#endif
