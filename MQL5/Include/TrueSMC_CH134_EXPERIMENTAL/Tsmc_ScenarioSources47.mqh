//47 Native-engine adapter. Included after Engine, before SCOB and CChain.
#ifndef TSMC_SCENARIO_SOURCES47_MQH
#define TSMC_SCENARIO_SOURCES47_MQH
#include "Tsmc_ScenarioCore47.mqh"
struct TsScOwner47 {CTsmcEngine *engine;int layer;string lastLog;int chSource;string chEvent;datetime chTime;};
TsScOwner47 g_scOwners47[];
int g_scScopeSource47=-1,g_scScopeContext47=-1;
string g_scScopeEvent47="",g_scLastPermit47[2];
long g_scMutation47=0,g_scRebuild47=0;
long g_scPermit47=0,g_scBlocked47=0,g_scPoiConsumed47=0,g_scSourceRejected47=0;
int TsScOwnerIndex47(CTsmcEngine *e,const bool create=false,const int layer=-1)
  {
   if(e==NULL) return -1;
   for(int k=0;k<ArraySize(g_scOwners47);k++) if(g_scOwners47[k].engine==e) return k;
   if(!create) return -1;
   int n=ArraySize(g_scOwners47);
   if(ArrayResize(g_scOwners47,n+1)!=n+1 || ArrayResize(g_scContexts47,n+1)!=n+1) return -1;
   g_scOwners47[n].engine=e;g_scOwners47[n].layer=layer;g_scOwners47[n].lastLog="";g_scOwners47[n].chSource=-1;g_scOwners47[n].chEvent="";g_scOwners47[n].chTime=0;TsScContextEmpty47(g_scContexts47[n]);
/*R67_OBSERVER_BEGIN*/
   TsR67Owner(n,e.tf,layer);
/*R67_OBSERVER_END*/
return n;
  }
datetime TsScBorn47(CTsmcEngine *e,const int b)
  {return e!=NULL && b>=0 && b<ArraySize(e.T)?e.T[b]:0;}
int TsScFamily47(CTsmcEngine *e,const string kind,const int dir)
  {
   if(e==NULL) return -1;
   if(kind=="IDM" || kind==e.st.txtIDM) return SC47_IDM;
   if(kind=="ENG" || kind==e.st.txtENG) return SC47_ENG;
   if(kind=="DP" || kind==e.st.txtDP) return SC47_DP;
   if(kind=="EX" || kind==e.st.txtEX || kind=="MPL") return SC47_EXTREME;
   if(kind=="FLIP" || kind=="S2D" || kind=="D2S") return dir>0?SC47_S2D:SC47_D2S;
   if(kind=="H" || kind=="L" || kind=="سقف ساختار" || kind=="کف ساختار") return SC47_BOUNDARY;
   return -1;
  }
int TsScNativeBind47(CTsmcEngine *e,const int slot,const string kind,const int dir,const bool poi,
                     const double top,const double bot,const double level,const int bornBar,const datetime at)
  {
   int c=TsScOwnerIndex47(e);datetime born=TsScBorn47(e,bornBar);if(c<0 || born<=0) return -1;
   if((slot==SC47_D2S || slot==SC47_S2D) && e.FlipIsRetired57(born,slot==SC47_D2S?0:1)) return -1; //57 no stale rebind
   // A refind/trim/EX-MPL relabel of the SAME source candle is not a fresh POI.
   // Freeze its first finalized geometry and its one-confirmation/failed tombstone.
   string key=poi?StringFormat("POI|%d|%d|%I64d",slot,dir,(long)born):StringFormat("LQ|%d|%d|%I64d|%.10f",slot,dir,(long)born,level);
   return TsScBind47(c,slot,key,kind,dir,poi,top,bot,level,born,at);
  }
//57 Retire the exact removed identity, not every FLIP or every source in its context.
void TsScRetireFlip57(CTsmcEngine *e)
  {
   int c=TsScOwnerIndex47(e);if(c<0) return;
   for(int d=0;d<2;d++)
     {
      int id=g_scContexts47[c].source[d==0?SC47_D2S:SC47_S2D];
      if(!TsScIndex47(id) || g_scSources47[id].obsolete || !e.FlipIsRetired57(g_scSources47[id].born,d)) continue;
      g_scSources47[id].obsolete=true;g_scSources47[id].active=false;g_scSources47[id].dead=true;
      g_scSources47[id].failedAt=e.CloseTime(e.cur);g_scMutation47++;
     }
  }
void TsScCapture47(CTsmcEngine *e,const int i)
  {
   TsScRetireFlip57(e); // before capture/route selection and ALL native entry queues
   int c=TsScOwnerIndex47(e);if(c<0 || i<0 || i>=ArraySize(e.T) || e.mTrend==0) return;
   datetime at=e.T[i]+PeriodSeconds(e.tf);int d=e.mTrend;
   bool leg=(d>0?!e.mHOn:!e.mLOn);
   double id=leg?e.idLvl:e.idDoneLvl;int idb=leg?e.idBar:e.idDoneBar;
   if(!IsNa(id)) TsScNativeBind47(e,SC47_IDM,"IDM",d,false,0,0,id,idb,at);
   if(e.dOn && !e.zSrch && !e.DpGapBlocked19(e.dTop,e.dBot))
      TsScNativeBind47(e,SC47_DP,"DP",e.zDir,true,e.dTop,e.dBot,0,e.dX,at);
   if(e.eOn && !e.zSrch) TsScNativeBind47(e,SC47_ENG,"ENG",e.zDir,false,0,0,e.eLvl,e.eBar,at);
   if(e.zOn && !e.zSrch && !e.zProv)
      TsScNativeBind47(e,SC47_EXTREME,e.zTyp==2?"MPL":"EX",e.zDir,true,e.zTop,e.zBot,0,e.zZB,at);
   if(d<0 && e.mHOn) TsScNativeBind47(e,SC47_BOUNDARY,"H",d,false,0,0,e.mH,e.mHBar,at);
   if(d>0 && e.mLOn) TsScNativeBind47(e,SC47_BOUNDARY,"L",d,false,0,0,e.mL,e.mLBar,at);
   for(int f=0;f<2;f++)
      if(e.fSt[f]!=0 && !e.fPrv[f] && !e.noFlipTrade)
         {int id=TsScNativeBind47(e,f==0?SC47_D2S:SC47_S2D,f==0?"D2S":"S2D",f==0?-1:1,true,e.fT[f],e.fB[f],0,e.fK[f],at);if(TsScIndex47(id) && g_scSources47[id].nativeBreak<0)
           {
            g_scSources47[id].nativeBreak=e.fBrk[f];
            // Seed only from this native owner's same-direction departure leg.
            // Thereafter raw bars/quotes extend it ONLY until the first contact.
            if(e.mTrend==(f==0?-1:1) && TsScPrice47(e.exLvl)) g_scSources47[id].flipTarget54=e.exLvl;
           }}
  }
void TsScLog47(const int c,const datetime at)
  {
   if(c<0 || c>=ArraySize(g_scContexts47)) return;
   // Historical warmup contributes state/consumption but never floods the live audit.
   CTsmcEngine *e=g_scOwners47[c].engine;
   if(e==NULL || at<TimeCurrent()-2*PeriodSeconds(e.tf)) return;
   TsScContext47 s=g_scContexts47[c];string target=TsScIndex47(s.target)?g_scSources47[s.target].kind:"NONE";
   string sig=StringFormat("%d:%d:%d:%d:%d:%s",s.trend,s.expect,(int)s.correction,(int)s.waiting,s.target,s.reason);
   if(sig==g_scOwners47[c].lastLog) return;g_scOwners47[c].lastLog=sig;
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO47 | tf=%s layer=%d context=%d nativeBar=%I64d structure=%d expected=%d correction=%d wait=%d destination=%s sourceID=%d reason=%s authority=LOCAL_SOURCE_LINKED votes9=OFF predictionCertainty=NOT_CLAIMED",TfName(e.tf),g_scOwners47[c].layer,c,(long)s.bar,s.trend,s.expect,(int)s.correction,(int)s.waiting,target,s.target,s.reason);
  }
void TsScPreBar47(CTsmcEngine *e,const int i,const double high,const double low,const double close)
  {
   int c=TsScOwnerIndex47(e);if(c<0 || i<0 || i>=ArraySize(e.T)) return;
   datetime open=e.T[i],at=open+PeriodSeconds(e.tf);
   // RAW CopyRates close, not the synthetic TC2 structural clipping close.
   for(int j=0;j<SC47_SLOTS;j++)
     {int id=g_scContexts47[c].source[j];if(TsScIndex47(id)) TsScSourceBar47(g_scSources47[id],open,at,high,low,close);}
  }
void TsScPostBar47(CTsmcEngine *e,CTsmcEngine *child,const int layer,const int i)
  {
   int c=TsScOwnerIndex47(e,true,layer);if(c<0 || i<0 || i>=ArraySize(e.T)) return;
   datetime at=e.T[i]+PeriodSeconds(e.tf);
   if(g_scContexts47[c].bar>=at) return;
   if(e.evBullCH || e.evBearCH || e.evBullBOS || e.evBearBOS || e.rst || e.trgCH || g_scContexts47[c].trend!=e.mTrend)
      TsScOwnBreak47(c,e.mTrend,at);
   g_scMutation47++;
   g_scContexts47[c].bar=at;
   if(child!=NULL) {int cc=TsScOwnerIndex47(child,true,layer+1);if(cc>=0) g_scContexts47[cc].parent=c;}
   TsScCapture47(e,i);
   int ch=0;if(child!=NULL && child.cur==i) ch=child.evBullCH?1:(child.evBearCH?-1:((child.rst || child.trgCH)?child.mTrend:0));
   TsScChildCh47(g_scContexts47[c],ch);
   TsScEvaluate47(g_scContexts47[c],e.C[i]);TsScLog47(c,at);
  }
void TsScResetOwner47(CTsmcEngine *e)
  {int c=TsScOwnerIndex47(e);if(c>=0) {TsScResetContext47(c);g_scOwners47[c].lastLog="";g_scRebuild47++;g_scMutation47++;}}
void TsScForgetOwner47(CTsmcEngine *e)
  {
   int c=TsScOwnerIndex47(e);if(c<0) return;TsScResetContext47(c);
   g_scRebuild47++;g_scOwners47[c].engine=NULL;g_scOwners47[c].chSource=-1;g_scOwners47[c].chEvent="";
   g_scMutation47++;
  }
void TsScTick47()
  {
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);if(!TsScPrice47(bid)) return;datetime now=TimeCurrent();
   //71 Do not dedup only by bid: same quote after history/gate synchronization must be observed.
   for(int c=0;c<ArraySize(g_scContexts47);c++)
     {
      CTsmcEngine *priceOwner71=g_scOwners47[c].engine;
      if(priceOwner71==NULL || !Ts71Live((int)priceOwner71.tf)) continue; //71 ownerTF, not chartTF
      for(int j=0;j<SC47_SLOTS;j++) {int id=g_scContexts47[c].source[j];if(TsScIndex47(id)) TsScSourceQuote47(g_scSources47[id],bid,now);}
      int prevExpect=g_scContexts47[c].expect,prevTarget=g_scContexts47[c].target;bool prevWait=g_scContexts47[c].waiting;string prevReason=g_scContexts47[c].reason;
      TsScEvaluate47(g_scContexts47[c],bid);
      if(prevExpect!=g_scContexts47[c].expect || prevTarget!=g_scContexts47[c].target || prevWait!=g_scContexts47[c].waiting || prevReason!=g_scContexts47[c].reason) TsScLog47(c,now);
     }
  }
// Sources are matched to the NATIVE receipt's exact owner, family, side and geometry.
// Never choose an unrelated scenario merely because it permits the requested side.
int TsScFindSource47(CTsmcEngine *e,const string kind,const int dir,const double top,const double bot,const double level)
  {
   int c=TsScOwnerIndex47(e),slot=TsScFamily47(e,kind,dir);if(c<0 || slot<0) return -1;
   int id=g_scContexts47[c].source[slot];if(!TsScIndex47(id)) return -1;
   if(!TsScLive47(id) || g_scSources47[id].dir!=dir) return -1;
   if(!g_scSources47[id].poi && TsScPrice47(top) && TsScPrice47(bot) && top>bot)
     {
      // Native SCOB can retain a POI constraint when later armed by liquidity.
      // Do not launder that POI's one-confirmation limit through a liquidity label.
      int poi=-1;
      for(int j=SC47_DP;j<SC47_SLOTS;j++)
        {int z=g_scContexts47[c].source[j];if(TsScLive47(z) && g_scSources47[z].poi && g_scSources47[z].dir==dir && g_scSources47[z].top==top && g_scSources47[z].bot==bot) {poi=z;break;}}
      if(poi<0) return -1;
      return poi;
     }
   if(g_scSources47[id].poi)
     {
      if(TsScPrice47(top) && TsScPrice47(bot))
        {if(g_scSources47[id].top!=top || g_scSources47[id].bot!=bot) return -1;}
      else if(!TsScPrice47(level) || (level!=g_scSources47[id].top && level!=g_scSources47[id].bot)) return -1;
     }
   else if(g_scSources47[id].level!=level) return -1;
   return id;
  }
int TsScNativeConfirm47(CTsmcEngine *e,const string kind,const int dir,const double top,const double bot,
                       const double level,const datetime confirmed,const string event,const datetime touch=0)
  {
   if(e==NULL) return -1;
   int id=TsScFindSource47(e,kind,dir,top,bot,level);
   int family=TsScFamily47(e,kind,dir);
   if(family==SC47_IDM || family==SC47_ENG || family==SC47_BOUNDARY)
     {int liq=TsScFindSource47(e,kind,dir,0,0,level);if(!TsScLive47(liq) || touch<=0 || g_scSources47[liq].sweep<touch || g_scSources47[liq].sweep>confirmed) id=-1;}
   if(TsScIndex47(id) && !g_scSources47[id].poi && (touch<=0 || touch>confirmed || g_scSources47[id].sweep<touch)) id=-1;
   bool first=TsScIndex47(id) && g_scSources47[id].poi && g_scSources47[id].firstConfirmation=="";
   if(id<0 || !TsScConfirm47(id,event,confirmed))
     {
      g_scSourceRejected47++;
/*R67_OBSERVER_BEGIN*/
      if(TsR67Ready(e.tf) && TsScOwnerIndex47(e)>=0) TsR67Row("CONFIRM_REJECT",PeriodSeconds(e.tf),g_scOwners47[TsScOwnerIndex47(e)].layer,dir,confirmed,id,event,kind,-1,0,touch,0,0,0,0,0,"FAILED_OR_CONSUMED_OR_NO_OWN_TF_SWEEP");
/*R67_OBSERVER_END*/

      if(confirmed>=TimeCurrent()-2*PeriodSeconds(e.tf) && TsLogAllowed(1))
         PrintFormat("TrueSMC SOURCE47_REJECT | event=%s tf=%s source=%s dir=%d reason=FAILED_OR_CONSUMED_OR_NO_OWN_TF_SWEEP id=%d",event,TfName(e.tf),kind,dir,id);
      return -1;
     }
   g_scMutation47++;
   if(first) g_scPoiConsumed47++;
/*R67_OBSERVER_BEGIN*/
   if(TsR67Ready(e.tf) && TsScOwnerIndex47(e)>=0) TsR67Row("CONFIRM_ACCEPT",PeriodSeconds(e.tf),g_scOwners47[TsScOwnerIndex47(e)].layer,dir,confirmed,id,event,kind,-1,0,touch,(double)g_scSources47[id].confirmations,0,0,0,0,g_scSources47[id].key);
/*R67_OBSERVER_END*/

   if(confirmed>=TimeCurrent()-2*PeriodSeconds(e.tf) && TsLogAllowed(1))
      PrintFormat("TrueSMC SOURCE47_CONFIRM | event=%s id=%d tf=%s source=%s poi=%d first=%s confirmed=%I64d policy=%s confirmationCount=%I64d",event,id,TfName(e.tf),kind,(int)g_scSources47[id].poi,g_scSources47[id].firstConfirmation,(long)confirmed,g_scSources47[id].poi?"ONE_POI_CONFIRMATION":"REUSABLE_LIQUIDITY",g_scSources47[id].confirmations);
   return id;
  }
void TsScScope47(const int source,const string event)
  {
   g_scScopeSource47=source;g_scScopeEvent47=event;
   g_scScopeContext47=TsScIndex47(source)?g_scSources47[source].context:-1;
  }
void TsScClearScope47() {g_scScopeSource47=-1;g_scScopeContext47=-1;g_scScopeEvent47="";}
// Reusable liquidity cache for the SAME native source leg after its drawing's first touch.
bool TsScLiquidityCache47(CTsmcEngine *e,const int slot,double &price,int &born)
  {
   int c=TsScOwnerIndex47(e);if(c<0) return false;int id=g_scContexts47[c].source[slot];
   if(!TsScLive47(id) || g_scSources47[id].poi || g_scSources47[id].dir!=e.mTrend) return false;
   price=g_scSources47[id].level;born=-1;
   for(int k=e.cur;k>=0;k--) if(e.T[k]==g_scSources47[id].born) {born=k;break;}
   return born>=0;
  }
bool TsScNativeSourceAvailable47(CTsmcEngine *e,const string kind,const int dir,const double top,const double bot,const double level)
  {
   if(TsScOwnerIndex47(e)<0) return true; // non-trading display engines retain their native drawings
   int id=TsScFindSource47(e,kind,dir,top,bot,level);if(id<0) return false;
   return !g_scSources47[id].poi || g_scSources47[id].firstConfirmation=="";
  }
// A POI touch alone does not spend its one confirmation. The ledger is the authority.
bool TsScPoiCache47(CTsmcEngine *e,const int slot,double &top,double &bot,int &born)
  {
   int c=TsScOwnerIndex47(e);if(c<0) return false;int id=g_scContexts47[c].source[slot];
   if(!TsScLive47(id) || !g_scSources47[id].poi || g_scSources47[id].firstConfirmation!="") return false;
   top=g_scSources47[id].top;bot=g_scSources47[id].bot;born=-1;
   // Same-layer native overlap guard at cache read: keep MPL/EX intact, suppress only DP.
   if(slot==SC47_DP && e.zOn && e.zDir==g_scSources47[id].dir && e.zTop>e.zBot)
     {
      double sep=0.0;
      if(bot>e.zTop) sep=bot-e.zTop;
      else if(top<e.zBot) sep=e.zBot-top;
      if(sep+_Point*1.0e-7<TSMC_POI_GAP_POINTS134*_Point) return false;
     }
   for(int k=e.cur;k>=0;k--) if(e.T[k]==g_scSources47[id].born) {born=k;break;}
   return born>=0;
  }
// Query by engine+family only; used in native HTF trigger snapshots, never alters drawings.
bool TsScLiquidityLevel47(CTsmcEngine *e,const int slot,double &level,const datetime asof)
  {int c=TsScOwnerIndex47(e);if(c<0 || g_scContexts47[c].bar>asof) return false;int b=-1;return TsScLiquidityCache47(e,slot,level,b);}
#endif
