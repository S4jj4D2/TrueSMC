//363 deterministic per-position stop-token allocation. NO sizing or entries here.
#ifndef TSMC_TRADE_RR_CORE363_MQH
#define TSMC_TRADE_RR_CORE363_MQH
const long TS_RR_MAX_DEBT363=1000000000; // refuse overflow, NEVER silently clip debt
bool TsRRAssign363(long &waiting,long &inherited)
  {
   if(waiting<0 || waiting>TS_RR_MAX_DEBT363) return false;
   inherited=waiting;waiting=0;return true;
  }
//366 each new filled POSITION consumes at most ONE waiting1R token.
bool TsRRAssignOne366(long &waiting,long &inherited)
  {
   if(waiting<0 || waiting>TS_RR_MAX_DEBT363) return false;
   inherited=waiting>0?1:0;waiting-=inherited;return true;
  }
bool TsRRReturn363(long &waiting,const long inherited,const bool stopped,const bool target)
  {
   if(inherited<0 || waiting<0 || inherited>TS_RR_MAX_DEBT363 || waiting>TS_RR_MAX_DEBT363) return false;
   // A stopped compensator returns ALL inherited tokens plus its OWN stop.
   // Other non-target closures return inherited responsibility; no invented stop.
   long returned=stopped?inherited+1:(target?0:inherited);
   if(returned>TS_RR_MAX_DEBT363-waiting) return false;
   waiting+=returned;return true;
  }
bool TsRRPriceBase367(const int baseR,const bool buy,const double entry,const double stop,const long inherited,
                  const double tick,const int digits,double &target)
  {
   target=0;
   if(!MathIsValidNumber(entry) || !MathIsValidNumber(stop) || !MathIsValidNumber(tick)
      || (baseR!=1 && baseR!=2) || entry<=0 || stop<=0 || tick<=0 || inherited<0 || inherited>TS_RR_MAX_DEBT363 || digits<0 || digits>8) return false;
   double risk=buy?entry-stop:stop-entry;
   if(!MathIsValidNumber(risk) || risk<=0) return false;
   double raw=entry+(buy?1.0:-1.0)*((double)baseR+(double)inherited)*risk;
   if(!MathIsValidNumber(raw) || raw<=0) return false;
   // Outward tick rounding: never deliberately set less than the assigned RR.
   target=NormalizeDouble((buy?MathCeil(raw/tick-1e-9):MathFloor(raw/tick+1e-9))*tick,digits);
   return MathIsValidNumber(target) && target>0 && (buy?target>entry:target<entry);
  }
// Historical363/366 helper is intentionally base2 for old epoch assignments.
bool TsRRPrice363(const bool buy,const double entry,const double stop,const long inherited,
                  const double tick,const int digits,double &target)
  {return TsRRPriceBase367(2,buy,entry,stop,inherited,tick,digits,target);}
#endif
