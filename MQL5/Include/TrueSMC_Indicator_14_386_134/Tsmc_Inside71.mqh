//71 Effective chronological candles. Inside siblings NEVER replace their mother.
// One shared policy for all structure layers/TFs. No account/order/storage APIs.
#ifndef TSMC_INSIDE71_MQH
#define TSMC_INSIDE71_MQH
bool Ts71Inside(const double high,const double low,const double motherHigh,const double motherLow)
  {return high<=motherHigh && low>=motherLow;}
struct Ts71Frame
  {
   int tf;
   datetime seed,motherTime,checkedClosed;
   double motherHigh,motherLow;
   datetime effective[];
  };
Ts71Frame g_ts71Frames[];
int Ts71Index(const int tf,const bool create=false)
  {
   for(int k=0;k<ArraySize(g_ts71Frames);k++) if(g_ts71Frames[k].tf==tf) return k;
   if(!create) return -1;
   int k=ArraySize(g_ts71Frames);if(ArrayResize(g_ts71Frames,k+1)!=k+1) return -1;
   g_ts71Frames[k].tf=tf;g_ts71Frames[k].seed=0;g_ts71Frames[k].motherTime=0;
   g_ts71Frames[k].checkedClosed=0;g_ts71Frames[k].motherHigh=0;g_ts71Frames[k].motherLow=0;return k;
  }
// In-place stable compaction; incremental calls MUST begin at the previously
// accepted done-bar anchor. Raw timestamps/OHLC unchanged; only inside bars removed.
// An open candle is kept only AFTER its observed H/L irreversibly escapes mother.
int Ts71Compact(MqlRates &rates[])
  {
   int n=ArraySize(rates);if(n<1) return 0;
   int kept=1;
   for(int k=1;k<n;k++)
     {
      if(Ts71Inside(rates[k].high,rates[k].low,rates[kept-1].high,rates[kept-1].low)) continue;
      if(kept!=k) rates[kept]=rates[k];kept++;
     }
   ArrayResize(rates,kept);return kept;
  }
void Ts71Remember(const int tf,const MqlRates &rates[],const bool reset,const datetime asof,const datetime rawClosedTime)
  {
   int n=ArraySize(rates),f=Ts71Index(tf,true);if(n<1 || f<0) return;
   int keep=0,old=ArraySize(g_ts71Frames[f].effective);
   if(!reset) while(keep<old && g_ts71Frames[f].effective[keep]<rates[0].time) keep++;
   if(ArrayResize(g_ts71Frames[f].effective,keep+n)!=keep+n) {g_ts71Frames[f].motherTime=0;return;}
   for(int k=0;k<n;k++) g_ts71Frames[f].effective[keep+k]=rates[k].time;
   g_ts71Frames[f].seed=g_ts71Frames[f].effective[0];g_ts71Frames[f].checkedClosed=rawClosedTime;
   // Clear first: failed/insufficient history must never retain a future/stale gate.
   g_ts71Frames[f].motherTime=0;
   for(int k=n-1;k>=0;k--) if(rates[k].time+PeriodSeconds((ENUM_TIMEFRAMES)tf)<=asof)
     {
      g_ts71Frames[f].motherTime=rates[k].time;g_ts71Frames[f].motherHigh=rates[k].high;
      g_ts71Frames[f].motherLow=rates[k].low;break;
     }
  }
bool Ts71Contains(const int tf,const datetime when)
  {
   int f=Ts71Index(tf);if(f<0) return false;
   int lo=0,hi=ArraySize(g_ts71Frames[f].effective)-1;
   while(lo<=hi) {int m=(lo+hi)/2;datetime t=g_ts71Frames[f].effective[m];if(t==when) return true;if(t<when) lo=m+1;else hi=m-1;}
   return false;
  }
// Current-prefix gate: CURRENT H/L, not final OHLC; strict escape is irreversible.
// A quote after escape is usable; earlier quotes are NEVER replayed as touches.
// Missing/stale history denies price events. Broker SL/TP and account risk unaffected.
bool Ts71Live(const int tf)
  {
   int f=Ts71Index(tf);if(f<0 || g_ts71Frames[f].motherTime<=0) return false;
   // A new raw closed candle must be normalized BEFORE live observers run.
   if(iTime(_Symbol,(ENUM_TIMEFRAMES)tf,1)!=g_ts71Frames[f].checkedClosed) return false;
   MqlRates current[];
   if(CopyRates(_Symbol,(ENUM_TIMEFRAMES)tf,0,1,current)!=1) return false;
   datetime now=TimeCurrent();
   if(current[0].time<=g_ts71Frames[f].motherTime || current[0].time>now
      || current[0].time+PeriodSeconds((ENUM_TIMEFRAMES)tf)<=now
      || !MathIsValidNumber(current[0].high) || !MathIsValidNumber(current[0].low)
      || current[0].low<=0 || current[0].high<current[0].low) return false;
   return !Ts71Inside(current[0].high,current[0].low,g_ts71Frames[f].motherHigh,g_ts71Frames[f].motherLow);
  }
#endif
