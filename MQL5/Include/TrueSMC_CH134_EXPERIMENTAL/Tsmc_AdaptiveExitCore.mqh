// 14.291 deterministic per-position decision kernel; no terminal/order APIs.
#ifndef TSMC_ADAPTIVE_EXIT_CORE_MQH
#define TSMC_ADAPTIVE_EXIT_CORE_MQH
struct AxConfig
  {
   bool peakOn, trailOn, failOn;
   double armR, giveR, startR, armAtr, giveAtr, hardAtr, hardFrac, trailAtr, trailFrac, bufferAtr;
   bool reactionOn;
   double reactionR;
  };
struct AxFeature
  {
   bool valid;
   long bar;
   double atr, atrLong, close, previousClose, impulse, low, high;
  };
struct AxPosition
  {
   int dir;
   long opened;
   double entry, distance, peakR, current, entryAtr, peakAtr, cost;
  };
struct AxDecision
  {
   int state, reason; // 0 DEVELOP, 1 DEFEND, 2 EXIT; reason 1 failure, 2 reversal, 3 hard giveback
   bool closeNow, haveStop;
   double stop, arm, give, hardGive, volatility;
  };
double AxMax(const double a,const double b) { return a>b?a:b; }
double AxMin(const double a,const double b) { return a<b?a:b; }
// Reject oversize; NEVER compress a valid structural stop to make it pass.
// Long ATR limits temporary spike inflation; no pip/symbol-specific price assumption.
int AxStopWhy(const bool enabled,const bool valid,const double distance,const double atr,const double atrLong,const double maxAtr)
  {
   if(!enabled) return 0;
   if(!valid || !(distance>0.0) || !(atr>0.0) || !(atrLong>0.0) || !(maxAtr>0.0)) return 64;
   double reference=AxMin(atr,1.5*atrLong);
   return distance>maxAtr*reference+1e-9 ? 63:0;
  }
void AxDecide(const AxConfig &c,const AxFeature &f,const AxPosition &p,AxDecision &o)
  {
   o.state=0;o.reason=0;o.closeNow=false;o.haveStop=false;o.stop=0.0;
   o.arm=0.0;o.give=0.0;o.hardGive=0.0;o.volatility=0.0;
   if(!f.valid || p.distance<=0.0 || (p.dir!=1 && p.dir!=-1) || f.atr<=0.0 || f.atrLong<=0.0) return;
   double vol=AxMax(AxMax(f.atr,f.atrLong),AxMax(p.entryAtr,p.peakAtr));
   o.volatility=vol;
   double peak=AxMax(0.0,p.peakR)*p.distance;
   double gain=(p.current-p.entry)*p.dir;
   double draw=AxMax(0.0,peak-gain);
   o.arm=AxMax(c.armR*p.distance,c.armAtr*vol);
   o.give=AxMax(AxMax(c.giveR*p.distance,c.giveAtr*vol),c.trailFrac*peak);
   o.hardGive=AxMax(o.give,AxMax(c.hardAtr*vol,c.hardFrac*peak));
   bool afterEntry=f.bar>=p.opened;
   bool broken=p.dir>0 ? f.close<f.low-c.bufferAtr*vol : f.close>f.high+c.bufferAtr*vol;
   bool adverse=f.impulse*p.dir<=-0.5;
   bool acceleratingAgainst=(f.close-f.previousClose)*p.dir<0.0;
   bool failed=afterEntry && broken && adverse && acceleratingAgainst;
   if(adverse || broken) o.state=1;
   // A side change alone NEVER closes the other side. Only its OWN post-entry price failure does.
   if(c.failOn && failed && gain<=0.0)
     { o.closeNow=true;o.state=2;o.reason=1;return; }
   if(c.peakOn && peak>=o.arm)
     {
      if(failed && draw>=o.give) { o.closeNow=true;o.state=2;o.reason=2;return; }
      // Tick-level emergency profit protection; volatility AND peak-scaled, not a fixed 0.8R exit.
      if(peak>=AxMax(o.arm,c.hardAtr*vol) && draw>=o.hardGive)
        { o.closeNow=true;o.state=2;o.reason=3;return; }
     }
   // 14.291 Recover meaningful reactions ONLY after a full post-entry closed-bar failure.
   // No future MFE, no automatic close at 1R, and no tight unconditional break-even.
   if(c.reactionOn && c.reactionR>0.0 && failed && peak>=c.reactionR*p.distance+p.cost)
     { o.closeNow=true;o.state=2;o.reason=4;return; }
   // No forced break-even on a mere level touch or 3R print in adaptive mode.
   // Trail only after meaningful expansion, behind local structure AND a volatility-sized gap.
   if(c.trailOn && c.startR>0.0 && peak>=AxMax(c.startR*p.distance,c.hardAtr*vol))
     {
      double gap=AxMax(c.trailAtr*vol,c.trailFrac*peak);
      double peakPrice=p.entry+p.dir*peak;
      double structure=p.dir>0 ? f.low-c.bufferAtr*vol : f.high+c.bufferAtr*vol;
      o.stop=p.dir>0 ? AxMin(structure,peakPrice-gap) : AxMax(structure,peakPrice+gap);
      if((o.stop-p.entry)*p.dir>p.cost) o.haveStop=true;
     }
  }
#endif
