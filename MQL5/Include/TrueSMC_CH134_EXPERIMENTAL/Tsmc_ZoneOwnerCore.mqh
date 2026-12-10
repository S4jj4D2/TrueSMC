// 14.291 causal zone ownership: one engaged source, never a global trend vote.
#ifndef TSMC_ZONE_OWNER_CORE_MQH
#define TSMC_ZONE_OWNER_CORE_MQH
struct ZoBox
  {
   int dir;
   long born;
   double top,bot;
   bool dead;
  };
bool ZoValid(const ZoBox &z)
  { return (z.dir==1 || z.dir==-1) && z.born>0 && z.bot>0.0 && z.top>z.bot; }
bool ZoInside(const ZoBox &z,const double bid)
  { return ZoValid(z) && !z.dead && bid>=z.bot && bid<=z.top; }
bool ZoFailed(const ZoBox &z,const double bid)
  { return ZoValid(z) && bid>0.0 && (z.dir>0 ? bid<z.bot : bid>z.top); }
bool ZoBlocks(const ZoBox &z,const int dir)
  { return ZoValid(z) && !z.dead && dir!=z.dir; }
int ZoCostWhy(const bool on,const double cost,const double distance,const double maximum)
  {
   if(!on) return 0;
   if(!(distance>0.0) || !(cost>=0.0) || !(maximum>0.0)) return 64;
   return cost/distance>maximum+1e-9 ? 66:0;
  }
#endif
