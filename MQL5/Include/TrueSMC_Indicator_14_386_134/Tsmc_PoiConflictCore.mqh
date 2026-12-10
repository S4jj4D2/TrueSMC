//14.342 inclusive price/time contact; no creation-age or minimum-overlap exception.
#ifndef TSMC_POICONFLICTCORE_MQH
#define TSMC_POICONFLICTCORE_MQH
bool TsPoiTouch342(const double at,const double ab,const double bt,const double bb,const double eps)
  {
   if(!(at>ab && bt>bb && ab>0 && bb>0 && at<EMPTY_VALUE && bt<EMPTY_VALUE && eps>=0)) return false;
   return MathMax(ab,bb)<=MathMin(at,bt)+eps;
  }
bool TsPoiMeet342(const double at,const double ab,const int al,const int ar,
                  const double bt,const double bb,const int bl,const int br,const double eps)
  {
   return al>=0 && bl>=0 && ar>=al && br>=bl && al<=br && bl<=ar && TsPoiTouch342(at,ab,bt,bb,eps);
  }
//0=D2S(highest wins),1=S2D(lowest wins). Mixed directions: farther edge from closed price.
//Exact spatial ties: higher structure, then older formation; caller retains stable existing identity on full ties.
bool TsFlipWins342(const int ad,const double at,const double ab,const int ak,const int rankA,
                   const int bd,const double bt,const double bb,const int bk,const int rankB,
                   const double closed,const double eps)
  {
   if(ad==bd)
     {
      double a=(ad==1)?-ab:at,b=(bd==1)?-bb:bt;
      if(MathAbs(a-b)>eps) return a>b;
      a=(ad==1)?-at:ab;b=(bd==1)?-bt:bb;
      if(MathAbs(a-b)>eps) return a>b;
     }
   else
     {
      double a=MathMax(MathAbs(at-closed),MathAbs(ab-closed));
      double b=MathMax(MathAbs(bt-closed),MathAbs(bb-closed));
      if(MathAbs(a-b)>eps) return a>b;
     }
   if(rankA!=rankB) return rankA<rankB;
   return ak<bk;
  }
//365 narrow exception: independently-confirmed structural/liquidity SCOB AFTER
// an older opposite flip; confirmation CLOSE (not wick/future price) fails its far edge.
// Indices are from the SAME timeframe peer group. Retain old <1pip contact rule.
bool TsScobRetiresFlip365(const int scSide,const int scK,const int scConfirmed,
                         const double scTop,const double scBot,const bool independent,
                         const int flipSide,const int flipK,const int flipConfirmed,const int flipRight,
                         const double flipTop,const double flipBot,const double close,const double contact)
  {
   if(!independent || scSide<0 || scSide>1 || flipSide<0 || flipSide>1 || scSide==flipSide) return false;
   if(scK<0 || scConfirmed<scK || flipK<0 || flipK>=scK || flipConfirmed<flipK || flipConfirmed>=scConfirmed || flipRight<scK) return false;
   if(!(scTop>scBot && scBot>0 && flipTop>flipBot && flipBot>0 && scTop<EMPTY_VALUE && flipTop<EMPTY_VALUE && close>0 && close<EMPTY_VALUE && contact>0 && contact<EMPTY_VALUE)) return false;
   if(MathMax(scBot-flipTop,flipBot-scTop)>=contact) return false;
   return scSide==1?close>flipTop:close<flipBot;
  }
#endif
