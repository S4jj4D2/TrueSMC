//47 Replaces LIVE9 authority at every existing AUTO candidate/serialized/retry/wire boundary.
#ifndef TSMC_SCENARIO_GATE47_MQH
#define TSMC_SCENARIO_GATE47_MQH
bool g_scConfigAccepted47=false;
long g_scUnprovenHistory47=0;
void TsScCoverage47()
  {
   static long checked=-1;if(checked==g_scRebuild47 || gChB==NULL || gChB.Maj()==NULL) return;
   CTsmcEngine *lower=gChB.Maj();if(ArraySize(lower.T)==0) return;
   checked=g_scRebuild47;datetime first=lower.T[0];
   for(int k=0;k<ArraySize(g_scSources47);k++)
     {
      if(!TsScLive47(k) || !g_scSources47[k].poi || g_scSources47[k].firstConfirmation!=""
         || g_scSources47[k].touch<=0 || g_scSources47[k].touch>=first) continue;
      int c=g_scSources47[k].context;CTsmcEngine *owner=g_scOwners47[c].engine;
      if(owner==NULL || PeriodSeconds(owner.tf)<=PeriodSeconds(lower.tf)) continue;
      // A source touched before available lower-TF history cannot be proved unused.
      // Do not invent a fresh confirmation after restart or inspect future lower bars.
      g_scSources47[k].firstConfirmation="UNPROVEN_PRE_ENTRY_HISTORY";g_scUnprovenHistory47++;
      if(TsLogAllowed(1)) PrintFormat("TrueSMC SOURCE47_HISTORY_WAIT | id=%d source=%s touch=%I64d entryHistoryFrom=%I64d reason=CANNOT_PROVE_UNUSED noFreshConfirmation=1",k,g_scSources47[k].kind,(long)g_scSources47[k].touch,(long)first);
     }
  }
void TsScenarioFinish47()
  {
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO47_SUMMARY | contexts=%d sources=%d gateAllow=%I64d gateBlock=%I64d poiFirstConfirmations=%I64d sourceRejected=%I64d unprovenHistory=%I64d votes9Permission=OFF riskBoost=OFF sourceConsumption=CONFIRMATION_NOT_FILL nativeMT5Audit=REQUIRED",ArraySize(g_scContexts47),ArraySize(g_scSources47),g_scPermit47,g_scBlocked47,g_scPoiConsumed47,g_scSourceRejected47,g_scUnprovenHistory47);
  }
bool TsScenarioInit47()
  {
   g_scConfigAccepted47=false;
   if(!TsMinExecutableRR56Valid())
     {PrintFormat("TrueSMC RR56_CONFIG_ERROR | InpMinExecutableRR56=%.8f reason=MUST_BE_FINITE_AND_AT_LEAST_1 noFinancialReset=1",InpMinExecutableRR56);return false;}
   if(InpCycleOnly37 || InpTestA_NoOverlap46 || InpTestB_Hours46 || InpTestC_RR46 || InpTestD_MajorScob46)
     {
      string reason51=InpCycleOnly37?"CYCLE_INPUT_MUST_BE_FALSE":"OLD_ABCD_FILTERS_MUST_BE_FALSE";
      PrintFormat("TrueSMC SCENARIO51_CONFIG_ERROR | reason=%s InpCycleOnly37=%d A=%d B=%d C=%d D=%d action=Inputs_Reset_or_disable_named_conflict noFinancialReset=1",reason51,(int)InpCycleOnly37,(int)InpTestA_NoOverlap46,(int)InpTestB_Hours46,(int)InpTestC_RR46,(int)InpTestD_MajorScob46);
      return false;
     }
   g_scConfigAccepted47=true;
   PrintFormat("TrueSMC RR56_CONFIG | minExecutableRR=%.4f scope=ENTRY_TF_SCOB_AND_TRIGGERED_CH immediateAndDelayed=1 physicalRetry=RECHECK rawSLTP=FROZEN noWaiver=1",InpMinExecutableRR56);
   Print("TrueSMC SCENARIO48_CFG | accountTypeRestriction=OFF enabled=1 votes9Permission=OFF localNested=1 bothLegs=1 riskBoost=OFF SLTP=UNCHANGED sourcePOI=ONE_CONFIRMATION sourceLiquidity=REUSABLE_UNTIL_OWN_TF_FAILED poiFailure=STRICT_DISTAL_WICK liquidityFailure=STRICT_OWN_TF_CLOSE equalClose=VALID_SWEEP cancelUnfilledSourceFailure=1 autoCloseOnScenarioChange=0 onlineLearning=NOT_IMPLEMENTED");
   return true;
  }
//104 TEST CANDIDATE: H1 structure source -> M5 SCOB direction; CH entry unchanged.
// The source observer is live/forward only. It never replays A's final state into old B bars.
int g104Phase=0,g104Dir=0,g104Source=-1,g104Layer=3,g104SourceDir=0;
datetime g104Touch=0,g104RefBar=0,g104OwnerCut=0,g104LastCh=0;
long g104Epoch=0; // rebuild counter, same type as g_scRebuild47
double g104Top=0,g104Bot=0,g104Level=0,g104Extreme=0,g104Ref=0;
bool g104Poi=false;bool g104Was[];bool g110NativeConfirmed=false;
int g104SlotId[3][SC47_SLOTS];
string g104Reason="NO_CONTEXT",g104Key="";
void Ts106ResetParks();
void Ts104Clear()
  {g104Phase=0;g104Dir=0;g104Source=-1;g104Layer=3;g104SourceDir=0;g104Touch=0;g104RefBar=0;g104OwnerCut=0;g104LastCh=0;g110NativeConfirmed=false;g104Key="";g104Reason="RESET_OR_REBUILD";ArrayResize(g104Was,0);for(int l=0;l<3;l++) for(int j=0;j<SC47_SLOTS;j++) g104SlotId[l][j]=-1;Ts106ResetParks();}
int Ts104Layer(CTsmcEngine *owner)
  {
   if(gChA==NULL || owner==NULL) return -1;
   if(owner==gChA.Maj()) return 0;if(owner==gChA.mi) return 1;if(owner==gChA.si) return 2;return -1;
  }
bool Ts104Ready()
  {
   if(!gReady || !gRdA || !gRdB || gChA==NULL || gChB==NULL || gChA.ci<0 || gChB.ci<0) return false;
   CTsmcEngine *a=gChA.Maj(),*b=gChB.Maj();
   if(a==NULL || b==NULL || a.tf!=InpStructTF || b.tf!=InpEntryTF || a.cur<0 || b.cur<0
      || a.cur>=ArraySize(a.T) || b.cur>=ArraySize(b.T) || gChA.done[gChA.ci]!=a.cur || gChB.done[gChB.ci]!=b.cur) return false;
   int f=Ts71Index((int)a.tf),c=TsScOwnerIndex47(a);
   datetime raw=iTime(_Symbol,a.tf,1);
   return f>=0 && c>=0 && c<ArraySize(g_scContexts47) && raw>0
       && g_ts71Frames[f].checkedClosed==raw && g_ts71Frames[f].motherTime==a.T[a.cur]
       && g_scContexts47[c].bar==a.T[a.cur]+PeriodSeconds(a.tf) && g_scContexts47[c].bar<=TimeCurrent()
       && g_scContexts47[c].trend==a.mTrend;
  }
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_Scenario117.mqh>
//112 TESTER-ONLY read-only diagnostic for the 2-Dec-2025 source. It never
//changes gate, trigger, risk, account, candle arrays or the outcome of a call.
// Hourly raw closed OHLC and the latest projected M5 trigger states are samples,
//not proof that a given native arm historically belonged to this gate source.
double Ts112TraceNumber(const double v)
  {return (IsNa(v) || !MathIsValidNumber(v))?-1.0:v;}
void Ts112Trace(const bool ready112)
  {
   if(!MQLInfoInteger(MQL_TESTER) || g104Key!="LQ|0|1|1764550800|4205.7800000000" || g104Phase!=2) return;
   datetime raw112=iTime(_Symbol,InpStructTF,1);
   static datetime lastRawBad112=0,lastRawReady112=0,lastRawLive112=0,lastEntry112=0;
   bool liveA112=ready112 && Ts71Live((int)InpStructTF);
   bool liveB112=ready112 && Ts71Live((int)InpEntryTF);
   bool live112=liveA112 && liveB112 && TsScPrice47(SymbolInfoDouble(_Symbol,SYMBOL_BID));
   bool sample112=false;
   if(!ready112 && raw112>0 && raw112!=lastRawBad112) {lastRawBad112=raw112;sample112=true;}
   if(ready112 && raw112>0 && raw112!=lastRawReady112) {lastRawReady112=raw112;sample112=true;}
   if(live112 && raw112>0 && raw112!=lastRawLive112) {lastRawLive112=raw112;sample112=true;}
   CTsmcEngine *b112=NULL;
   if(ready112 && gChB!=NULL) b112=gChB.Maj();
   if(b112!=NULL && b112.cur>=0 && b112.cur<ArraySize(b112.T) && b112.T[b112.cur]!=lastEntry112)
     {lastEntry112=b112.T[b112.cur];sample112=true;}
   if(!sample112) return;
   if(!TsScIndex47(g104Source)) return;
   TsScSource47 s112=g_scSources47[g104Source];
   PrintFormat("TrueSMC DIAG112_BAR | now=%I64d source=%d key=%s phase=%d ready=%d liveH1=%d liveM5=%d rawClosed=%I64d rawH=%.8f rawL=%.8f rawC=%.8f refBar=%I64d ref=%.8f extreme=%.8f bid=%.8f active=%d dead=%d obsolete=%d failedAt=%I64d touch=%I64d cut=%I64d",(long)TimeCurrent(),g104Source,g104Key,g104Phase,(int)ready112,(int)liveA112,(int)liveB112,(long)raw112,iHigh(_Symbol,InpStructTF,1),iLow(_Symbol,InpStructTF,1),iClose(_Symbol,InpStructTF,1),(long)g104RefBar,g104Ref,g104Extreme,SymbolInfoDouble(_Symbol,SYMBOL_BID),(int)s112.active,(int)s112.dead,(int)s112.obsolete,(long)s112.failedAt,(long)g104Touch,(long)g104OwnerCut);
   if(b112==NULL) return;
   //114 Keep each receipt short enough to avoid the tester's log line limit.
   CTsmcEngine *a114=(gChA==NULL?NULL:gChA.Maj());
   if(a114!=NULL && a114.cur>=0 && a114.cur<ArraySize(a114.T) && a114.cur<ArraySize(a114.C))
      PrintFormat("TrueSMC DIAG114_EFFECTIVE | now=%I64d source=%d layer=%d tf=%d bar=%I64d close=%.8f refBar=%I64d ref=%.8f extreme=%.8f",(long)TimeCurrent(),g104Source,g104Layer,(int)a114.tf,(long)a114.T[a114.cur],a114.C[a114.cur],(long)g104RefBar,g104Ref,g104Extreme);
   PrintFormat("TrueSMC DIAG114_BRANCH_B | now=%I64d dir=%d kind=%s lvl=%.8f ref=%.8f extreme=%.8f arm=%I64d refT=%I64d proof=%d touch=%I64d cut=%I64d ownerTF=%d",(long)TimeCurrent(),b112.trB.tDir,b112.trB.tKind,Ts112TraceNumber(b112.trB.tLvl),Ts112TraceNumber(b112.trB.tRef),Ts112TraceNumber(b112.trB.tX),(long)b112.trB.tArmT,(long)b112.trB.tRefT,(int)b112.trB.proof9,(long)b112.trB.touch9,(long)b112.trB.sourceCut9,b112.trB.ownerTF9);
   PrintFormat("TrueSMC DIAG114_BRANCH_C | now=%I64d dir=%d kind=%s lvl=%.8f ref=%.8f extreme=%.8f arm=%I64d refT=%I64d proof=%d touch=%I64d cut=%I64d ownerTF=%d",(long)TimeCurrent(),b112.trC.tDir,b112.trC.tKind,Ts112TraceNumber(b112.trC.tLvl),Ts112TraceNumber(b112.trC.tRef),Ts112TraceNumber(b112.trC.tX),(long)b112.trC.tArmT,(long)b112.trC.tRefT,(int)b112.trC.proof9,(long)b112.trC.touch9,(long)b112.trC.sourceCut9,b112.trC.ownerTF9);
   PrintFormat("TrueSMC DIAG112_TRIG | now=%I64d entryBar=%I64d majorTrend=%d currentDir=%d currentKind=%s currentLvl=%.8f currentRef=%.8f currentExtreme=%.8f currentArmT=%I64d currentRefT=%I64d currentProof=%d currentTouch=%I64d currentCut=%I64d currentOwnerLayer=%d branchBDir=%d branchBKind=%s branchBLvl=%.8f branchBRef=%.8f branchBExtreme=%.8f branchBArmT=%I64d branchBRefT=%I64d branchBProof=%d branchBTouch=%I64d branchBCut=%I64d branchCDir=%d branchCKind=%s branchCLvl=%.8f branchCRef=%.8f branchCExtreme=%.8f branchCArmT=%I64d branchCRefT=%I64d branchCProof=%d branchCTouch=%I64d branchCCut=%I64d",(long)TimeCurrent(),(long)b112.T[b112.cur],b112.mTrend,b112.tDir,b112.tKind,Ts112TraceNumber(b112.tLvl),Ts112TraceNumber(b112.tRef),Ts112TraceNumber(b112.tX),(long)b112.tArmT,(long)b112.tRefT,(int)b112.tProof9,(long)b112.tTouch9,(long)b112.tSourceCut9,Ts104Layer(b112.mtfOwner6),b112.trB.tDir,b112.trB.tKind,Ts112TraceNumber(b112.trB.tLvl),Ts112TraceNumber(b112.trB.tRef),Ts112TraceNumber(b112.trB.tX),(long)b112.trB.tArmT,(long)b112.trB.tRefT,(int)b112.trB.proof9,(long)b112.trB.touch9,(long)b112.trB.sourceCut9,b112.trC.tDir,b112.trC.tKind,Ts112TraceNumber(b112.trC.tLvl),Ts112TraceNumber(b112.trC.tRef),Ts112TraceNumber(b112.trC.tX),(long)b112.trC.tArmT,(long)b112.trC.tRefT,(int)b112.trC.proof9,(long)b112.trC.touch9,(long)b112.trC.sourceCut9);
  }

void Ts104Log(const string action,const string reason)
  {
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117 | action=%s reason=%s sourceID=%d key=%s layer=%d sourceDir=%d phase=%d expected=%d touch=%I64d price=%.8f ref=%.8f extreme=%.8f forwardOnly=1",
      action,reason,g104Source,g104Key,g104Layer,g104SourceDir,g104Phase,g104Dir,(long)g104Touch,SymbolInfoDouble(_Symbol,SYMBOL_BID),g104Ref,g104Extreme);
  }
//106 Overlap queue: a lower/equal-priority contact is remembered without
// replacing the unresolved higher-priority source. At most one per owner/slot.
struct Ts106Park
  {
   bool on,poi,sameTrend,confirmed,lostTrend;
   int id,layer,dir;
   string key,confirmEvent;
   datetime touch,cut,refBar,confirmedAt;
   double top,bot,level,ref,extreme;
  };
Ts106Park g106Park[3*SC47_SLOTS];
//109 No parked contact observed on the same server second as a winning
//higher/equal-priority contact is promoted during that same second.
datetime g109DeferSecond=0;
void Ts106ResetParks()
  {g109DeferSecond=0;for(int j=0;j<3*SC47_SLOTS;j++) g106Park[j].on=false;}
//108 Until every parked receipt is either validated, restored or dropped,
//no default/native route may bypass an unresolved contact.
bool Ts108HasPark()
  {for(int j=0;j<3*SC47_SLOTS;j++) if(g106Park[j].on) return true;return false;}
int Ts106ParkIndex(const int layer,const int id)
  {
   if(layer<0 || layer>2 || !TsScIndex47(id)) return -1;
   int slot=g_scSources47[id].slot;
   return slot>=0 && slot<SC47_SLOTS?layer*SC47_SLOTS+slot:-1;
  }
void Ts106ParkLog(const string action,const string why,const Ts106Park &p)
  {
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_PARK | action=%s reason=%s sourceID=%d key=%s layer=%d dir=%d touch=%I64d confirmed=%d activeSource=%d activeLayer=%d activePhase=%d",
      action,why,p.id,p.key,p.layer,p.dir,(long)p.touch,(int)p.confirmed,g104Source,g104Layer,g104Phase);
  }
void Ts106ParkActive()
  {
   int n=Ts106ParkIndex(g104Layer,g104Source);if(n<0) return;
   // The active source was observed earlier than a source which displaced it.
   // Preserve its entire frozen identity and wick, without inventing a new touch.
   Ts106Park p;p.on=true;p.poi=g104Poi;p.sameTrend=false;p.confirmed=false;p.lostTrend=false;
   p.id=g104Source;p.layer=g104Layer;p.dir=g104SourceDir;p.key=g104Key;p.confirmEvent="";
   p.touch=g104Touch;p.cut=g104OwnerCut;p.refBar=g104RefBar;p.confirmedAt=0;
   p.top=g104Top;p.bot=g104Bot;p.level=g104Level;p.ref=g104Ref;p.extreme=g104Extreme;
   g106Park[n]=p;Ts106ParkLog("STORE","PREEMPTED_BY_HIGHER_LAYER",p);
  }
void Ts106ParkNew(const int id,const int layer,CTsmcEngine *b,const double bid,const datetime now)
  {
   int n=Ts106ParkIndex(layer,id);if(n<0 || b==NULL || !TsScLive47(id)) return;
   TsScSource47 src=g_scSources47[id];
   if(src.context<0 || src.context>=ArraySize(g_scOwners47)) return;
   CTsmcEngine *owner=g_scOwners47[src.context].engine;
   if(owner==NULL || Ts104Layer(owner)!=layer || (src.poi && src.firstConfirmation!="")) return;
   if(g106Park[n].on && g106Park[n].id==id && g106Park[n].key==src.key) return;
   // A replaced identity in one native slot supersedes the older slot occupant.
   Ts106Park p;p.on=true;p.poi=src.poi;p.sameTrend=(b.mTrend==src.dir);p.confirmed=false;p.lostTrend=false;
   p.id=id;p.layer=layer;p.dir=src.dir;p.key=src.key;p.confirmEvent="";
   p.touch=now;p.cut=owner.tradeCut9;p.refBar=iTime(_Symbol,InpStructTF,1);p.confirmedAt=0;
   p.top=src.top;p.bot=src.bot;p.level=src.level;p.ref=src.level;
   p.extreme=src.poi?bid:(src.dir>0?MathMin(bid,src.level):MathMax(bid,src.level));
   g106Park[n]=p;Ts106ParkLog("STORE","WAIT_HIGHER_OR_EQUAL",p);
  }
//110 Gate-only recovery of the native receipt that registry rejects solely
// because original-level liquidity death is not the frozen-wick test.
// No POI, old touch, replacement, inferred historical replay or changed slot.
bool Ts110DeadChReceipt(const int id,const datetime touch,CTsmcEngine *b)
  {
   if(!TsScIndex47(id) || b==NULL || !b.trgAny || !b.trgProof9 || b.trgOwner6==NULL) return false;
   TsScSource47 src=g_scSources47[id];int c=src.context,bc=TsScOwnerIndex47(b);
   if(src.poi || !src.dead || !src.active || src.obsolete || src.failedAt<=0
      || c<0 || c>=ArraySize(g_scContexts47) || c>=ArraySize(g_scOwners47)
      || src.slot<0 || src.slot>=SC47_SLOTS || g_scContexts47[c].source[src.slot]!=id
      || g_scOwners47[c].engine!=b.trgOwner6 || src.observed>touch
      || touch<=0 || b.trgTouch9<touch || b.trgTouch9>src.failedAt) return false;
   if(bc<0 || bc>=ArraySize(g_scOwners47) || g_scOwners47[bc].chTime!=b.trgOwnerClose6
      || g_scOwners47[bc].chSource!=-1 || g_scOwners47[bc].chEvent=="") return false;
   return true;
  }
//111 Registry may reject a real liquidity CH while the H1 sweep has not
//yet closed. Gate-only inference: the current live slot, causal touch and
//native CH receipt must all agree. This does not change the registry or CH.
bool Ts111LiveChReceipt(const int id,const datetime touch,CTsmcEngine *b)
  {
   if(!TsScIndex47(id) || b==NULL || !b.trgAny || !b.trgProof9
      || b.evBullCH==b.evBearCH || b.trgOwner6==NULL) return false;
   TsScSource47 src=g_scSources47[id];int c=src.context,bc=TsScOwnerIndex47(b);
   int dir=b.evBullCH?1:-1;
   if(src.poi || !TsScLive47(id) || src.dir!=dir || c<0
      || c>=ArraySize(g_scContexts47) || c>=ArraySize(g_scOwners47)
      || src.slot<0 || src.slot>=SC47_SLOTS || g_scContexts47[c].source[src.slot]!=id
      || g_scOwners47[c].engine!=b.trgOwner6 || src.observed>touch || touch<=0
      || b.trgTouch9<touch || b.trgSourceCut9!=b.trgOwner6.tradeCut9
      || b.trgTouch9<=b.trgSourceCut9 || b.trgOwnerClose6<b.trgTouch9
      || b.trgOwnerClose6>TimeCurrent() || b.trgLevel9!=src.level
      || TsScFamily47(b.trgOwner6,b.trgKind9,dir)!=src.slot) return false;
   if(bc<0 || bc>=ArraySize(g_scOwners47) || g_scOwners47[bc].chTime!=b.trgOwnerClose6
      || g_scOwners47[bc].chSource!=-1 || g_scOwners47[bc].chEvent=="") return false;
   return true;
  }
bool Ts106ParkCh(const Ts106Park &p,CTsmcEngine *b)
  {
   if(b==NULL || !b.trgAny || !b.trgProof9 || b.evBullCH==b.evBearCH || b.trgOwner6==NULL
      || !TsScIndex47(p.id) || Ts104Layer(b.trgOwner6)!=p.layer || b.trgOwner6.tradeCut9!=p.cut
      || b.trgSourceCut9!=p.cut || b.trgTouch9<=p.cut || b.trgOwnerClose6<b.trgTouch9
      || b.trgOwnerClose6<p.touch || b.trgOwnerClose6>TimeCurrent()) return false;
   int d=b.evBullCH?1:-1;
   if(d!=p.dir || TsScFamily47(b.trgOwner6,b.trgKind9,d)!=g_scSources47[p.id].slot) return false;
   if(p.poi?(b.trgLevel9!=p.top && b.trgLevel9!=p.bot):(b.trgLevel9!=p.level)) return false;
   int bc=TsScOwnerIndex47(b);
   // Parked sources require an exact native source receipt; no geometry-only
   // inference from another source or a previously final A history is allowed.
   if(bc<0 || bc>=ArraySize(g_scOwners47) || g_scOwners47[bc].chTime!=b.trgOwnerClose6
      || g_scOwners47[bc].chEvent=="") return false;
   return g_scOwners47[bc].chSource==p.id || Ts110DeadChReceipt(p.id,p.touch,b)
          || Ts111LiveChReceipt(p.id,p.touch,b);
  }
void Ts106UpdateParks(CTsmcEngine *b,const bool quoteLive,const double bid,const datetime closed114,const double close114)
  {
   for(int j=0;j<3*SC47_SLOTS;j++)
     {
      if(!g106Park[j].on) continue;
      Ts106Park p=g106Park[j];
      if(!TsScIndex47(p.id) || g_scSources47[p.id].key!=p.key || g_scSources47[p.id].context<0
         || g_scSources47[p.id].context>=ArraySize(g_scOwners47))
        {Ts106ParkLog("DROP","IDENTITY_LOST",p);g106Park[j].on=false;continue;}
      TsScSource47 src=g_scSources47[p.id];CTsmcEngine *owner=g_scOwners47[src.context].engine;
      //108 Registry's liquidity dead uses the original level; TriggerCore's
      //wick threshold differs. Keep a still-current, non-obsolete liquidity
      //receipt pending instead of calling it a proven terminal failure.
      bool uncertainLq=!src.poi && src.dead && src.active && !src.obsolete;
      if(owner==NULL || Ts104Layer(owner)!=p.layer || owner.tradeCut9!=p.cut || (!TsScLive47(p.id) && !uncertainLq))
        {Ts106ParkLog("DROP","SOURCE_RETIRED_OR_FAILED",p);g106Park[j].on=false;continue;}
      //109 An intervening opposite entry trend permanently invalidates the
      //touch-time shortcut, even if the trend later returns before promotion.
      if(p.sameTrend && b!=NULL && b.mTrend!=p.dir)
        {p.sameTrend=false;p.lostTrend=true;Ts106ParkLog("HOLD","ENTRY_TREND_CHANGED",p);}
      if(uncertainLq) p.sameTrend=false; //110 do not erase an exact prior native CH
      if(!p.confirmed && Ts106ParkCh(p,b))
        {
         int bc=TsScOwnerIndex47(b);p.confirmed=true;p.confirmedAt=b.trgOwnerClose6;
         p.confirmEvent=g_scOwners47[bc].chEvent;Ts106ParkLog("CONFIRM","MATCHED_NATIVE_CH",p);
        }
      // One-use POI cannot be revived through a different confirmation.
      if(p.poi && src.firstConfirmation!="" && (!p.confirmed || src.firstConfirmation!=p.confirmEvent))
        {Ts106ParkLog("DROP","POI_CONSUMED_BY_OTHER_EVENT",p);g106Park[j].on=false;continue;}
      bool failed=false;
      if(quoteLive && p.poi) failed=p.dir>0?bid<p.bot:bid>p.top;
      else if(!p.poi)
        {
         //114 Closed effective owner bars are facts even when the NEW H1/M5
         //prefix is inside. No tick-driven extreme update outside quoteLive.
         if(closed114>p.refBar && TsScPrice47(close114))
           {
            if((src.slot==SC47_IDM || src.slot==SC47_ENG) && p.refBar>0)
               failed=p.dir>0?close114<p.ref:close114>p.ref;
            p.refBar=closed114;p.ref=p.extreme;
           }
         if(quoteLive) p.extreme=p.dir>0?MathMin(p.extreme,bid):MathMax(p.extreme,bid);
        }
      if(failed) {Ts106ParkLog("DROP","PARKED_SOURCE_FAILED",p);g106Park[j].on=false;continue;}
      g106Park[j]=p;
     }
  }
// Clear only the invalid active receipt, never delete independent parked sources.
void Ts106ReleaseActive(const string reason)
  {
   Ts104Log("RESET",reason);
   g104Phase=0;g104Dir=0;g104Source=-1;g104Layer=3;g104SourceDir=0;
   g104Touch=0;g104RefBar=0;g104OwnerCut=0;g104LastCh=0;g110NativeConfirmed=false;g104Key="";g104Reason=reason;
  }
bool Ts106RestorePark(CTsmcEngine *b)
  {
   if(b==NULL || (g109DeferSecond>0 && TimeCurrent()<=g109DeferSecond)) return false;
   int best=-1;
   for(int j=0;j<3*SC47_SLOTS;j++)
     {
      if(!g106Park[j].on) continue;
      if(best<0 || g106Park[j].layer<g106Park[best].layer
         || (g106Park[j].layer==g106Park[best].layer && g106Park[j].touch<g106Park[best].touch)) best=j;
     }
   if(best<0) return false;
   Ts106Park p=g106Park[best];g106Park[best].on=false;
   g104Source=p.id;g104Key=p.key;g104Layer=p.layer;g104SourceDir=p.dir;g104Touch=p.touch;g104OwnerCut=p.cut;
   g104Poi=p.poi;g104Top=p.top;g104Bot=p.bot;g104Level=p.level;g104Extreme=p.extreme;g104Ref=p.ref;g104RefBar=p.refBar;
   //109 Same-trend shortcut was observed at the original touch. It cannot
   //survive an opposite CURRENT M5 major trend without an exact matched CH.
   bool sameNow=p.sameTrend && b.mTrend==p.dir;
   g110NativeConfirmed=p.confirmed;
   g104Phase=(p.confirmed || sameNow)?3:2;g104Dir=(g104Phase==3)?p.dir:0;
   if(p.confirmed) g104LastCh=p.confirmedAt;
   g104Reason=p.confirmed?"PARKED_MATCHED_CH":(sameNow?"PARKED_SAME_ENTRY_TREND":
              (p.lostTrend || p.sameTrend?"PARKED_TREND_CHANGED_WAIT":"PARKED_WAIT_TRIGGER_OR_FAIL"));
   // Restoring a confirmed source is not itself a native H1 major CH/BOS.
   if(g104Layer==1 && p.confirmed) Ts117MinorMatch(p.id,p.confirmedAt);
   Ts106ParkLog("RESTORE",g104Reason,p);Ts104Log("RESTORE",g104Reason);return true;
  }

bool Ts104ChMatches(CTsmcEngine *b)
  {
   if(b==NULL || !b.trgAny || !b.trgProof9 || b.evBullCH==b.evBearCH || b.trgOwner6==NULL || g104Source<0 || !TsScIndex47(g104Source)) return false;
   if(Ts104Layer(b.trgOwner6)!=g104Layer || b.trgOwner6.tradeCut9!=g104OwnerCut || b.trgSourceCut9!=g104OwnerCut
      || b.trgTouch9<=g104OwnerCut || b.trgOwnerClose6<b.trgTouch9 || b.trgOwnerClose6<g104Touch
      || b.trgOwnerClose6>TimeCurrent() || b.trgOwnerClose6<=g104LastCh) return false;
   int d=b.evBullCH?1:-1;if(d!=g104SourceDir) return false;
   int slot=TsScFamily47(b.trgOwner6,b.trgKind9,d);
   if(slot!=g_scSources47[g104Source].slot) return false;
   bool samePrice=g104Poi?(b.trgLevel9==g104Top || b.trgLevel9==g104Bot):(b.trgLevel9==g104Level);
   if(!samePrice) return false;
   //105 The native engine may have armed on an EARLIER touch of this exact
   // source than the quote observer saw. Accept earlier touches only when the
   // native CH ledger positively identifies THIS source and this close time.
   // A different native source can never be laundered through matching prices.
   int bc=TsScOwnerIndex47(b),nativeSource=-1;
   if(bc>=0 && bc<ArraySize(g_scOwners47) && g_scOwners47[bc].chTime==b.trgOwnerClose6)
      nativeSource=g_scOwners47[bc].chSource;
   // A dead registry source may not be inferred from geometry alone.
   if(!TsScLive47(g104Source) && nativeSource!=g104Source
      && !Ts110DeadChReceipt(g104Source,g104Touch,b)) return false;
   if(nativeSource>=0 && nativeSource!=g104Source) return false;
   if(b.trgTouch9<g104Touch && nativeSource!=g104Source) return false;
   return true;
  }
void Ts104Update()
  {
   Ts117TargetWatch(); // quote boundary remains live during readiness loss
   if(!Ts104Ready()) {Ts112Trace(false);return;}
   Ts112Trace(true);
   CTsmcEngine *a=gChA.Maj(),*b=gChB.Maj();datetime now=TimeCurrent();
   // Full chain rebuild replaces event identities; do not keep a stale source.
   if(g104Epoch!=g_scRebuild47) {Ts104Clear();g104Epoch=g_scRebuild47;}
   Ts117Pump();
   if((g104Phase==0 || g104Phase==1) && Ts108HasPark())
     {g104Phase=0;g104Dir=0;g104Reason="PARKED_VALIDATION_PENDING";}
   if((g104Phase==0 || g104Phase==1) && !Ts108HasPark())
     {
      int c=TsScOwnerIndex47(a);int dir=0;
      if(c>=0 && !g_scContexts47[c].waiting && (g_scContexts47[c].expect==1 || g_scContexts47[c].expect==-1)) dir=g_scContexts47[c].expect;
      if(g104Phase==0 || dir!=g104Dir)
        {g104Phase=1;g104Dir=dir;g104Reason=dir==0?"STRUCTURE_ROUTE_WAIT":"NATIVE_STRUCTURE_ROUTE";Ts104Log("ROUTE",g104Reason);}
     }
   //105 Price-driven observations still obey both inside71 gates. A native CH
   // from an already accepted closed entry bar is a separate, proven event;
   // do not discard that closed-bar event merely because the new prefix is inside.
   bool quoteLive=Ts71Live((int)InpStructTF) && Ts71Live((int)InpEntryTF);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(!TsScPrice47(bid)) quoteLive=false;
   //114 Last normalized, closed H1 bar, never current/future prefix. Ts104Ready
   //already establishes owner history readiness. If unavailable, do not infer.
   datetime closed114=0;double close114=0;
   if(a.cur>=0 && a.cur<ArraySize(a.T) && a.cur<ArraySize(a.C))
     {
      datetime t114=a.T[a.cur];double c114=a.C[a.cur];
      int sec114=PeriodSeconds(a.tf);
      if(t114>0 && sec114>0 && t114+sec114<=now && TsScPrice47(c114))
        {closed114=t114;close114=c114;}
     }
   if(g104Source>=0)
     {
      if(!TsScIndex47(g104Source) || g_scSources47[g104Source].context<0 || g_scSources47[g104Source].context>=ArraySize(g_scOwners47) || g_scSources47[g104Source].key!=g104Key)
        {Ts106ReleaseActive("SOURCE_IDENTITY_LOST");}
      else
        {
         CTsmcEngine *owner=g_scOwners47[g_scSources47[g104Source].context].engine;
         if(owner==NULL || Ts104Layer(owner)!=g104Layer || owner.tradeCut9!=g104OwnerCut)
           {Ts106ReleaseActive("OWNER_LIFECYCLE_CHANGED");}
         else if(!g_scSources47[g104Source].active || g_scSources47[g104Source].obsolete)
           {Ts106ReleaseActive("SOURCE_REPLACED_OR_RETIRED");}
        }
      //109 Continue the normal parked validation and fresh source arbitration
      //in this same update; an early return could bypass a fresh major touch.
     }
   if(g104Source>=0)
     {
      bool fail=false;
      if(quoteLive && g104Poi) fail=(g104SourceDir>0?bid<g104Bot:bid>g104Top);
      else if(!g104Poi)
        {
         //114 Consume only the last effective closed owner bar, even if the
         //new prefix is inside. Preserve the prior frozen ref and strict test.
         if(closed114>g104RefBar && TsScPrice47(close114))
           {
            if((g_scSources47[g104Source].slot==SC47_IDM || g_scSources47[g104Source].slot==SC47_ENG)
               && g104RefBar>0) fail=(g104SourceDir>0?close114<g104Ref:close114>g104Ref);
            g104RefBar=closed114;g104Ref=g104Extreme;
           }
         if(quoteLive) {if(g104SourceDir>0) g104Extreme=MathMin(g104Extreme,bid);else g104Extreme=MathMax(g104Extreme,bid);}
        }
      if(fail)
        {if(g104Layer==0) Ts117Dominant(-g104SourceDir,now,"MAJOR_SOURCE_FAILED");g110NativeConfirmed=false;g104Phase=4;g104Dir=-g104SourceDir;g104Reason=g104Poi?"POI_DISTAL_FAIL":"LIQUIDITY_WICK_CLOSE_TEST";Ts104Log("FAIL",g104Reason);g104Source=-1;g104Key="";g104Touch=0;g104Layer=3;}
      //108 Original-level registry death is not the TriggerCore wick failure.
      //A current liquidity source with unproven status remains fail-closed.
      else if(!TsScLive47(g104Source))
        {
         if(!g104Poi && g_scSources47[g104Source].active && !g_scSources47[g104Source].obsolete)
           {
            if(!g110NativeConfirmed && g104Reason!="REGISTRY_DEAD_WAIT_PROOF")
              {g104Phase=2;g104Dir=0;g104Reason="REGISTRY_DEAD_WAIT_PROOF";Ts104Log("HOLD",g104Reason);}
           }
         else Ts106ReleaseActive("SOURCE_NOT_LIVE");
        }
     }
   // Only the actual entry-major native trigger linked to the frozen source may
   // finish a waiting reaction. An unrelated CH or SCOB cannot confirm it.
   if(g104Phase==2 && Ts104ChMatches(b))
     {int bc=TsScOwnerIndex47(b);g104LastCh=b.trgOwnerClose6;
     g110NativeConfirmed=(bc>=0 && bc<ArraySize(g_scOwners47) && g_scOwners47[bc].chTime==b.trgOwnerClose6
                          && g_scOwners47[bc].chSource==g104Source && g_scOwners47[bc].chEvent!="")
                         || Ts110DeadChReceipt(g104Source,g104Touch,b)
                         || Ts111LiveChReceipt(g104Source,g104Touch,b);
     g104Phase=3;g104Dir=g104SourceDir;g104Reason="MATCHED_ENTRY_TRIGGER_CH";
     // M5 confirmation of an H1 major source must not alone rewrite H1 dominant.
     if(g104Layer==1) Ts117MinorMatch(g104Source,b.trgOwnerClose6);Ts104Log("CONFIRM",g104Reason);}
   //106 Keep parked source lifecycles and native CH receipts causal. Promotion
   // waits for quote-live validation of still-valid parked sources.
   Ts106UpdateParks(b,quoteLive,bid,closed114,close114);
   if(!quoteLive) return; //105 never invent price contact/failure inside71
   bool restored=false;
   if(g104Phase!=2) restored=Ts106RestorePark(b);
   int n=ArraySize(g_scSources47),old=ArraySize(g104Was);
   if(n>old) {if(ArrayResize(g104Was,n)!=n) {g104Phase=0;g104Dir=0;return;}for(int j=old;j<n;j++) g104Was[j]=false;}
   int freshIds[3*SC47_SLOTS],freshLayers[3*SC47_SLOTS],freshN=0;
   // The native registry keeps tombstones indefinitely. Inspect only the 21
   // current H1 slots; never scan the accumulated historical ledger per tick.
   for(int layer=0;layer<3;layer++)
     {
      CTsmcEngine *owner=(layer==0?gChA.Maj():(layer==1?gChA.mi:gChA.si));
      int c=TsScOwnerIndex47(owner);
      if(c<0 || c>=ArraySize(g_scContexts47)) continue;
      for(int j=0;j<SC47_SLOTS;j++)
        {
         int k=g_scContexts47[c].source[j],prev=g104SlotId[layer][j];
         if(prev!=k && prev>=0 && prev<ArraySize(g104Was)) g104Was[prev]=false;
         g104SlotId[layer][j]=k;
         if(!TsScIndex47(k)) continue;
         TsScSource47 src=g_scSources47[k];
         if(src.context!=c || !TsScLive47(k) || src.observed>now || (src.poi && src.firstConfirmation!="")) {g104Was[k]=false;continue;}
         bool in=src.poi?(bid>=src.bot && bid<=src.top):(src.dir>0?bid<src.level:bid>src.level);
         bool fresh=in && !g104Was[k];g104Was[k]=in;
         if(fresh && k!=g104Source && freshN<3*SC47_SLOTS)
           {freshIds[freshN]=k;freshLayers[freshN]=layer;freshN++;}
        }
     }
   //106 A waiting source pins its direction until its own valid CH/failure.
   // Higher priority may preempt but parks the prior WAIT; equal/lower sources
   // are parked. When there is no WAIT only the best simultaneous source wins.
   bool selected=false;
   for(int r=0;r<freshN;r++)
     {
      int best=freshIds[r],bestLayer=freshLayers[r];
      if(g104Phase==2 && g104Source>=0)
        {
         if(bestLayer>=g104Layer) {Ts106ParkNew(best,bestLayer,b,bid,now);continue;}
         Ts106ParkActive();
        }
      else if((selected || restored) && bestLayer>=g104Layer)
        {
         //109 A new lower/equal contact concurrent with the winner is not
         //lost and cannot replace it on the same server second.
         Ts106ParkNew(best,bestLayer,b,bid,now);
         if(Ts108HasPark()) g109DeferSecond=now;
         continue;
        }
      TsScSource47 src=g_scSources47[best];CTsmcEngine *owner=g_scOwners47[src.context].engine;
      g110NativeConfirmed=false;
      g104Source=best;g104Key=src.key;g104Layer=bestLayer;g104SourceDir=src.dir;g104Touch=now;g104OwnerCut=owner.tradeCut9;
      g104Poi=src.poi;g104Top=src.top;g104Bot=src.bot;g104Level=src.level;g104Extreme=src.poi?bid:(src.dir>0?MathMin(bid,src.level):MathMax(bid,src.level));
      g104Ref=src.level;g104RefBar=iTime(_Symbol,InpStructTF,1);
      g104Phase=(b.mTrend==src.dir)?3:2;g104Dir=g104Phase==3?src.dir:0;
      g104Reason=g104Phase==3?"SAME_ENTRY_TREND":"WAIT_MATCHED_TRIGGER_OR_FAIL";
      Ts104Log("CONTACT",g104Reason);selected=true;
     }
  }
bool TsStructureScobPermit104(const int requested,const string stage)
  {
   Ts104Update();bool ready=Ts104Ready();
   bool pending=Ts108HasPark();
   bool legacy=ready && !pending && (requested==1 || requested==-1) && requested==g104Dir && (g104Phase==1 || g104Phase==3 || g104Phase==4);
   bool allow=Ts117Permit(requested,stage,legacy,ready,pending);
   static string last="";string sig=StringFormat("%s:%d:%d:%d:%d:%s",stage,requested,g104Phase,(int)allow,(int)pending,g104Reason);
   if(stage=="WIRE_SEND" || sig!=last) {last=sig;if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_LEGACY_GATE | stage=%s requested=%d ready=%d phase=%d expected=%d allow=%d pending=%d reason=%s source=%d",stage,requested,(int)ready,g104Phase,g104Dir,(int)allow,(int)pending,g104Reason,g104Source);}
   return allow;
  }

//119 CH source readiness must compare normalized closed mother with the
//scenario engine, not compare it with an ignored raw inside candle.
//Fail closed when raw-history acknowledgement, ownership, held-bar progress,
//effective mother, trend or temporal consistency cannot be established.
//This is readiness only; source, target, scenario and financial gates remain.
bool Ts119ChSourceReady(CTsmcEngine *e,const int c)
  {
   if(e==NULL || gChA==NULL || gChA.ci<0 || c<0 || c>=ArraySize(g_scOwners47)
      || c>=ArraySize(g_scContexts47) || g_scOwners47[c].engine!=e
      || e.tf!=InpStructTF || (e!=gChA.Maj() && e!=gChA.mi && e!=gChA.si)
      || e.cur<0 || e.cur>=ArraySize(e.T) || gChA.done[gChA.ci]!=e.cur) return false;
   int f=Ts71Index((int)e.tf);int secs=PeriodSeconds(e.tf);
   datetime raw=iTime(_Symbol,e.tf,1), now=TimeCurrent();
   if(f<0 || secs<=0 || raw<=0 || raw>now || raw+secs>now) return false;
   datetime effective=e.T[e.cur];
   return g_ts71Frames[f].checkedClosed==raw && effective>0 && effective<=raw
          && g_ts71Frames[f].motherTime==effective && Ts71Contains((int)e.tf,effective)
          && g_scContexts47[c].bar==effective+secs && g_scContexts47[c].bar<=now
          && g_scContexts47[c].trend==e.mTrend;
  }

bool TsDirPermit45(const int requested,const string stage)
  {
   // Keep source-price failure detection live even when a broker changes quote during fill retries.
   TsScTick47();
   if(!TsEntryPermit55(requested))
     {if(TsLogAllowed(1)) PrintFormat("TrueSMC ENTRY55_BLOCK | stage=%s dir=%d reason=NO_LIVE_NATIVE_CONFIRMATION_OR_TARGET_EXPIRED",stage,requested);return false;}
   if(TsEntryIndex55(g_entryScope55) && g_entry55[g_entryScope55].typ==6)
      return TsStructureScobPermit104(requested,stage); //104 only SCOB uses structure scenario
   int c=g_scScopeContext47,id=g_scScopeSource47;bool ready=false,allow=false;string why="NO_SCOPED_NATIVE_SOURCE";
   if(gReady && gRdA && gRdB && c>=0 && c<ArraySize(g_scOwners47) && TsScIndex47(id))
     {
      CTsmcEngine *e=g_scOwners47[c].engine;
      if(e!=NULL && e.cur>=0 && e.cur<ArraySize(e.T))
        {
         ready=Ts119ChSourceReady(e,c); //119 effective mother, raw bars acknowledged
         if(!ready && TsLogAllowed(1))
           {
            static string last119="";int f119=Ts71Index((int)e.tf);datetime raw119=iTime(_Symbol,e.tf,1);
            string sig119=StringFormat("%d:%I64d:%I64d:%I64d:%d",c,(long)raw119,(long)e.T[e.cur],(long)g_scContexts47[c].bar,e.cur);
            if(sig119!=last119) {last119=sig119;PrintFormat("TrueSMC CH119_NOT_READY | context=%d tf=%s raw=%I64d effective=%I64d sourceBar=%I64d checked=%I64d mother=%I64d current=%d done=%d now=%I64d trend=%d contextTrend=%d",c,TfName(e.tf),(long)raw119,(long)e.T[e.cur],(long)g_scContexts47[c].bar,f119>=0?(long)g_ts71Frames[f119].checkedClosed:0,f119>=0?(long)g_ts71Frames[f119].motherTime:0,e.cur,(gChA!=NULL && gChA.ci>=0)?gChA.done[gChA.ci]:-1,(long)TimeCurrent(),e.mTrend,g_scContexts47[c].trend);}
           }
         why=ready?g_scContexts47[c].reason:"STALE_OR_HELD_SOURCE_ENGINE";
         if(ready)
           {
            allow=TsScPermitCore47(c,id,g_scScopeEvent47,requested,SymbolInfoDouble(_Symbol,SYMBOL_BID));
            why=TsScLive47(id)?(TsScFlip54(id) && g_scSources47[id].flipHit54>0?"FLIP54_RETURN_TARGET_ALREADY_REACHED":g_scContexts47[c].reason):"SOURCE_FAILED_OR_RETIRED";
           }
        }
     }
   //DIAG117_BEGIN
   if(stage=="WIRE_SEND") TsDiag117Snapshot("OTHER_WIRE",requested,TimeCurrent(),id,why,allow);
   //DIAG117_END
   if(allow) g_scPermit47++;else g_scBlocked47++;
   string event=g_scScopeEvent47;string signature=StringFormat("%s:%d:%d:%d:%s",stage,id,requested,(int)allow,why);int side=requested>0?1:0;
   if(stage=="WIRE_SEND" || stage=="SERIALIZED_ENTRY" || signature!=g_scLastPermit47[side])
     {
      g_scLastPermit47[side]=signature;
      if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO47_GATE | stage=%s event=%s context=%d sourceID=%d requested=%d ready=%d allow=%d expected=%d wait=%d reason=%s votes9=OFF riskBoost=OFF",stage,event,c,id,requested,(int)ready,(int)allow,c>=0 && c<ArraySize(g_scContexts47)?g_scContexts47[c].expect:0,c>=0 && c<ArraySize(g_scContexts47)?(int)g_scContexts47[c].waiting:1,why);
     }
   return allow;
  }
#endif
