//362 initial BROKER SL experiment. No hedge, no close sender, no trailing.
#ifndef TSMC_TRADE_SL362_MQH
#define TSMC_TRADE_SL362_MQH
string g_tsSLReason362="";
bool TsSLRefuse362(const string reason) {g_tsSLReason362=reason;return false;}
// EXACT2: validate exact grid and broker distances; NEVER round, widen or omit SL.
// Caller sizes/rechecks against this unchanged physical stop.
bool TsPrepareTradeSL362(const string symbol,const bool buy,const double reference,
                         const double bid,const double ask,double &stop)
  {
   stop=0;g_tsSLReason362="";
   // EXACT2: fixed real broker SL is mandatory; legacy sizing-only flag cannot strip it.
   double tick=SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_SIZE),point=SymbolInfoDouble(symbol,SYMBOL_POINT);
   long level=SymbolInfoInteger(symbol,SYMBOL_TRADE_STOPS_LEVEL);
   if(!MathIsValidNumber(reference) || !MathIsValidNumber(bid) || !MathIsValidNumber(ask)
      || !MathIsValidNumber(tick) || !MathIsValidNumber(point) || reference<=0 || bid<=0 || ask<bid || tick<=0 || point<=0 || level<0)
      return TsSLRefuse362("INVALID_SL_OR_SYMBOL_DATA");
   if(buy?reference>=bid:reference<=ask) return TsSLRefuse362("REFERENCE_ALREADY_CROSSED_OR_WRONG_SIDE");
   if(!TsExactGrid377(reference,tick,(int)SymbolInfoInteger(symbol,SYMBOL_DIGITS))) return TsSLRefuse362("EXACT_SL_NOT_ON_TICK_GRID");
   double price=reference; // reject mismatch; never round away from requested geometry
   double distance=buy?bid-price:price-ask;
   if(!MathIsValidNumber(price) || !MathIsValidNumber(distance) || price<=0 || distance<=0)
      return TsSLRefuse362("REFERENCE_ALREADY_CROSSED_OR_WRONG_SIDE");
   if(distance+point*1e-7<(double)level*point) return TsSLRefuse362("REFERENCE_INSIDE_BROKER_MIN_STOPS");
   stop=price;return true;
  }
void TsSLBlockLog362(const string stage,const double reference)
  {
   if(TsLogAllowed(1,479)) PrintFormat("TrueSMC TRADE_SL362_BLOCK | stage=%s reason=%s reference=%.8f noNakedFallback=1 noWidenToBrokerMinimum=1",stage,g_tsSLReason362,reference);
  }
#endif
