// 377-EXACT2: exact physical SL/TP from raw source/confirmed structure + ONE spread.
// No commission, ATR, extra points, artificial RR target or broker-minimum widening.
#ifndef TSMC_EXACT_STOPS377_MQH
#define TSMC_EXACT_STOPS377_MQH
//56 Shared executable threshold, no per-family waiver or invented TP. Floor1 retained.
bool TsMinExecutableRR56Valid()
  {return MathIsValidNumber(InpMinExecutableRR56) && InpMinExecutableRR56>=1.0 && InpMinExecutableRR56<1e100;}
bool g_exactReady377=false;
double g_exactBoundary377=0,g_exactTarget377=0,g_exactSL377=0,g_exactTP377=0;
string g_exactWhy377="";
string g_chStage377=""; // CH4 event-local diagnostic, never persisted permission
bool TsExactPositive377(const double value)
  {return MathIsValidNumber(value) && value>0 && value<1e100;}
//52 SCOB stop follows the frozen native CONFIRMATION event, never a later owner level.
// Liquidity: High2/Low2 sweep extreme (evX), NOT SC/IFC rectangle or liquidity price.
// POI/FLIP: original source distal edge, unchanged. NO fallback if sweep proof missing.
// Return RAW boundary; the physical planner still applies ONE live spread at send.
double TsScobStop10(const bool buy,const int src,const double scTop,const double scBot,
                    const double sourceTop,const double sourceBot,
                    const double sweepExtreme,const double sourceLevel)
  {
   if(src<0 || src>2) return 0;
   if(src==0)
     {
      if(!TsExactPositive377(sweepExtreme) || !TsExactPositive377(sourceLevel)) return 0;
      if(buy?sweepExtreme>=sourceLevel:sweepExtreme<=sourceLevel) return 0;
      return sweepExtreme;
     }
   if(!TsExactPositive377(sourceTop) || !TsExactPositive377(sourceBot) || sourceTop<=sourceBot) return 0;
   return buy?sourceBot:sourceTop;
  }
bool TsExactSame377(const double a,const double b)
  {return MathIsValidNumber(a) && MathIsValidNumber(b) && MathAbs(a-b)<=1e-8;}
bool TsExactScobReceipt5(const int receipt)
  {return receipt==2 || receipt==4;}
bool TsExactScob5(const int receipt,const int typ)
  {return TsExactScobReceipt5(receipt) && (typ==5 || typ==6);}
bool TsExactStrategyReceipt5(const int receipt)
  {return receipt==6 || TsExactScobReceipt5(receipt);}
bool TsExactTriggeredCh377(const int receipt,const int typ)
  {return receipt==6 && typ==7;} // CH3: ONLY native triggered major CH
bool TsExactReceipt377(const bool structural,const int receipt,const int typ)
  {
   if((typ==5 || typ==6) && (receipt==2 || receipt==4)) return true;
   if(typ==7 && receipt==6) return true;
   return !structural && typ==7 && receipt==3;
  }
void TsExactClear377()
  {g_exactReady377=false;g_exactBoundary377=0;g_exactTarget377=0;g_exactSL377=0;g_exactTP377=0;}
void TsExactArm377(const double boundary,const double target)
  {
   TsExactClear377();g_exactBoundary377=boundary;g_exactTarget377=target;
   g_exactReady377=TsExactPositive377(boundary) && TsExactPositive377(target);
  }
bool TsExactGrid377(const double price,const double tick,const int digits)
  {
   if(!TsExactPositive377(price) || !TsExactPositive377(tick) || digits<0 || digits>8) return false;
   double units=price/tick;
   return MathAbs(units-MathRound(units))<=1e-7
          && MathAbs(NormalizeDouble(price,digits)-price)<=tick*1e-7;
  }
bool TsExactReject377(const string why)
  {g_exactWhy377=why;return false;}
bool TsExactPlan377(const bool buy,const double rawStop,const double rawTarget,
                     const double bid,const double ask,const double tick,const double point,
                     const int digits,const double stopsLevel,double &sl,double &tp,const bool waiveMinimumRR=false)
  {
   //56 Legacy waiver argument is ignored: ALL routes use the configured executable threshold.
   sl=0;tp=0;g_exactWhy377="";
   if(!TsExactPositive377(rawStop) || !TsExactPositive377(rawTarget) || !TsExactPositive377(bid)
      || !TsExactPositive377(ask) || ask<bid || !TsExactPositive377(tick) || !TsExactPositive377(point)
      || !MathIsValidNumber(stopsLevel) || stopsLevel<0)
      return TsExactReject377("UNKNOWN_RAW_GEOMETRY_OR_QUOTE");
   if(!TsMinExecutableRR56Valid()) return TsExactReject377("INVALID_MIN_EXECUTABLE_RR56_INPUT");
   double spread=ask-bid;
   double stop=rawStop+(buy?-spread:spread),target=rawTarget+(buy?-spread:spread);
   if(!TsExactGrid377(stop,tick,digits) || !TsExactGrid377(target,tick,digits))
      return TsExactReject377("EXACT_PRICE_NOT_REPRESENTABLE_NO_ROUNDING");
   // Canonical decimal representation only; the grid check forbids a price shift.
   stop=NormalizeDouble(stop,digits);target=NormalizeDouble(target,digits);
   double entry=buy?ask:bid,risk=buy?entry-stop:stop-entry,reward=buy?target-entry:entry-target;
   if(risk<=0 || reward<=0 || (reward+tick*1e-7<InpMinExecutableRR56*risk))
      return TsExactReject377("EXECUTABLE_RR_BELOW_CONFIGURED_MINIMUM_OR_WRONG_SIDE");
   double stopGap=buy?bid-stop:stop-ask,targetGap=buy?target-bid:ask-target;
   if(stopGap<=0 || targetGap<=0 || stopGap+point*1e-7<stopsLevel*point || targetGap+point*1e-7<stopsLevel*point)
      return TsExactReject377("BROKER_DISTANCE_NO_WIDENING");
   sl=stop;tp=target;return true;
  }
#endif
