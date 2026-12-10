//329 pure causal entry-permission arithmetic. NOT a probability or stopout guarantee.
#ifndef TSMC_ENTRY_GATE_CORE_MQH
#define TSMC_ENTRY_GATE_CORE_MQH
bool EgIncreasing(const double net,const int side,const double lot)
  {return MathAbs(net+side*lot)>MathAbs(net)+1e-8;}
int EgDirectionWhy(const int mode,const int side,const int trend15,const int trend60,const bool upBreak,const bool downBreak)
  {
   if(mode==0) return 0;
   int trend=mode==1?trend15:trend60;
   if(trend==0 || trend*side>=0) return 0;
   if(mode==3 && ((side==1 && upBreak) || (side==-1 && downBreak))) return 0;
   return 68;
  }
bool EgDangerBlocked(const double cutoff,const double base,const double signedCycleNet,const bool increasing)
  {return cutoff>0 && increasing && base>0 && signedCycleNet<=-base*cutoff/100.0;}
// Input arrays chronological, oldest first. Exactly128 fully CLOSED bars.
int EgTrend128(const double &cl[],const double &hi[],const double &lo[])
  {
   double ema=cl[0],older=ema;
   for(int j=1;j<128;j++) {ema+=(2.0/21.0)*(cl[j]-ema);if(j==124) older=ema;}
   double tr=0;
   for(int j=114;j<128;j++) tr+=MathMax(hi[j]-lo[j],MathMax(MathAbs(hi[j]-cl[j-1]),MathAbs(lo[j]-cl[j-1])));
   double atr=tr/14.0,d=cl[127]-ema,s=ema-older;
   if(atr>0 && MathAbs(d)>=0.5*atr && MathAbs(s)>=0.10*atr && d*s>0) return d>0?1:-1;
   return 0;
  }
#endif
