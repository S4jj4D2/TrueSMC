// 14.286 portable causal touch/late-direction state. No orders/platform calls.
#ifndef TSMC_POIENTRY_CORE_MQH
#define TSMC_POIENTRY_CORE_MQH
struct PeState
  {
   bool live, dead, used;
   double top, bot;
   int dir;
   int origin357; // immutable trade-only provenance of this bound identity
   long born, observed, touch, retry;
  };
void PeReset(PeState &s)
  {
   s.live=false; s.dead=false; s.used=false; s.top=0; s.bot=0;
   s.origin357=0;
   s.dir=0; s.born=0; s.observed=0; s.touch=0; s.retry=0;
  }
bool PeSame(const PeState &s,const double top,const double bot,const int dir,const long born,const double eps)
  {
   return s.observed>0 && s.dir==dir && s.born==born && MathAbs(s.top-top)<=eps && MathAbs(s.bot-bot)<=eps;
  }
void PeBind(PeState &s,const double top,const double bot,const int dir,const long born,const long now)
  {
   PeReset(s); s.top=top; s.bot=bot; s.dir=dir; s.born=born; s.observed=now; s.live=true;
  }
// Signal geometry uses BID on both sides, matching the OHLC used by structure engines.
// Executable ask/bid distance is checked separately, so spread cannot bypass the chase cap.
void PePrice(PeState &s,const double bid,const long now)
  {
   if(!s.live || s.dead || bid<=0) return;
   if(s.dir>0 ? bid<s.bot : bid>s.top) { s.dead=true; return; }
   if(bid>=s.bot && bid<=s.top) s.touch=now;
  }
// Touch has NO time expiry. Proximity is an absolute price distance chosen by user.
// Leaving the proximity band pauses eligibility but does not erase the touch.
bool PeReady(const PeState &s,const int direction,const double executable,
             const double maxDistPrice,const long retrySec,const long now)
  {
   if(!s.live || s.dead || s.used || s.touch<=0 || direction!=s.dir || direction==0 || executable<=0) return false;
   if(now<s.touch || (s.retry>0 && now-s.retry<retrySec)) return false;
   if(s.dir>0 ? executable<s.bot : executable>s.top) return false;
   double distance=s.dir>0 ? executable-s.top : s.bot-executable;
   return distance<=maxDistPrice;
  }
//366 mandatory automatic entry family fence. No direct POI/flip or legacy bypass.
bool g_peTouchProof9=false; // scoped price-contact proof; context/direction never grants this
int g_pePermit=0; // synchronous receipt:2/4=SCOB,3=prior-touch CH,6=engine-triggered CH
int g_peSource367=-1; // scoped alongside permit, never inferred from order comments
bool PeSourceAllowed367(const bool enabled,const int permit,const int src)
  {return permit!=4 || src==2 || src==1;} // 102 all confirmed POI SCOBs; source validity/one-use unchanged
bool PeSignalPermit366()
  {return (g_pePermit==2 || g_pePermit==4 || g_pePermit==6) // E8 no ordinary/prior-touch CH substitute
          && g_peTouchProof9 && PeSourceAllowed367(InpPoiScob367,g_pePermit,g_peSource367)
          && (!InpStructuralSL || g_pePermit!=3);}
// Entry provenance cannot be granted by src=0 alone (other legacy paths use it too).
bool PeRoute(const bool on,const int permit,const int typ,const int src)
  {
   if(!on || !PeSourceAllowed367(InpPoiScob367,permit,src)) return false; //367 src=1 fence; disabling hybrid never restores legacy entries
   return (permit==2 && typ==6 && src==0) // E8 SCOB entry-timeframe family ONLY
          || (permit==4 && typ==6 && (src==1 || src==2))
          || (permit==6 && typ==7 && src==0);
  }
// E8 trade-only gate; native detectors/drawings remain unchanged. kind1 is entry chain.
bool PeScobEntryTf8(const int kind,const int sourceTF,const int entryTF)
  {return kind==1 && sourceTF>0 && entryTF>0 && sourceTF==entryTF;}
// A confirmed POI SCOB is an independent trigger, NOT another direct touch.
int PeScobPermit(const bool liquidity,const bool flip,const bool validZone)
  {
   if(liquidity) return flip?0:2;
   return validZone?4:0;
  }
// Mother uses the SAME live source geometry, but not the direct-entry consumed/retry flags.
bool PeMotherReady(const PeState &source,const int direction,const double executable,
                   const double maxDistPrice,const long confirmed,const long now)
  {
   if(source.touch<=0 || source.touch>=confirmed || source.observed>=confirmed) return false;
   PeState candidate=source; candidate.used=false; candidate.retry=0;
   return PeReady(candidate,direction,executable,maxDistPrice,1,now);
  }
#endif
