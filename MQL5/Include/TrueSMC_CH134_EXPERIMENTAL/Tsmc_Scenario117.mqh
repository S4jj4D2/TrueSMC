//117 Experimental scenario shadow+permission. Forward-only event receipts.
//This module NEVER modifies the native structures, CH, POI, RR or open trades.
#ifndef TSMC_SCENARIO117_MQH
#define TSMC_SCENARIO117_MQH
struct Ts117Event {datetime at;int kind,dir;};
Ts117Event g117Events[512];int g117N=0;bool g117Overflow=false,g117Armed=false,g117NeedsFresh=false;
long g117Epoch=-1,g117Revision=0;int g117Dom=0,g117Temp=0,g117M5=0,g117Sub=0,g117Target=-1;
datetime g117DomAt=0,g117TempAt=0,g117EndAt=0,g117MinorProofAt=0;double g117TargetLevel=0;int g117MinorProofSource=-1;string g117TargetKey="",g117DomReason="NO_STATE";
int g117Ticket=-1,g117TicketDir=0;long g117TicketRevision=-1;string g117TicketSource="",g117TicketSignature="";double g117TicketFactor=0;
//DIAG117_BEGIN
void TsDiag117Snapshot(const string where,const int direction,const datetime evaluationAt,const int selected,const string decision,const bool allowed);
//DIAG117_END
void Ts117Reset()
  {g117N=0;g117Overflow=false;g117Armed=false;g117NeedsFresh=false;g117Dom=0;g117Temp=0;g117M5=0;g117Sub=0;g117Target=-1;g117TargetKey="";g117TargetLevel=0;g117DomAt=0;g117TempAt=0;g117EndAt=0;g117MinorProofAt=0;g117MinorProofSource=-1;g117Revision++;g117Ticket=-1;}
void Ts117Queue(const datetime at,const int kind,const int dir)
  {
   if(!g117Armed || at<=0 || (dir!=1 && dir!=-1) || at<=g117DomAt) return;
   if(g117N>=512) {g117Overflow=true;Print("TrueSMC SCENARIO117_OVERFLOW | action=BLOCK_NEW_SCOB reason=EVENT_QUEUE_FULL");return;}
   g117Events[g117N].at=at;g117Events[g117N].kind=kind;g117Events[g117N].dir=dir;g117N++;
  }
// Called only immediately after native Step, once per closed effective bar.
//Kinds 1=structure major CH,2=structure major BOS,3=entry major CH,
//4=entry major BOS,5=structure sub CH. A/B warmup is NEVER replayed.
void Ts117ObserveClosed(CTsmcEngine *e,CTsmcEngine *sub,const ENUM_TIMEFRAMES tf,const int i)
  {
   if(!g117Armed || e==NULL || i<0 || i>=ArraySize(e.T) || g117Epoch!=g_scRebuild47) return;
   datetime at=e.T[i]+PeriodSeconds(tf);if(at>TimeCurrent()) return;
   if(tf==InpStructTF)
     {
      if(e.evBullCH!=e.evBearCH) Ts117Queue(at,1,e.evBullCH?1:-1);
      else if(e.evBullBOS!=e.evBearBOS) Ts117Queue(at,2,e.evBullBOS?1:-1);
      if(sub!=NULL && sub.evBullCH!=sub.evBearCH) Ts117Queue(at,5,sub.evBullCH?1:-1);
     }
   else if(tf==InpEntryTF)
     {
      if(e.evBullCH!=e.evBearCH) Ts117Queue(at,3,e.evBullCH?1:-1);
      else if(e.evBullBOS!=e.evBearBOS) Ts117Queue(at,4,e.evBullBOS?1:-1);
     }
  }
void Ts117Dominant(const int dir,const datetime at,const string why)
  {
   if((dir!=1 && dir!=-1) || at<=0 || at<g117DomAt) return;
   //DIAG117_BEGIN
   TsDiag117Snapshot("DOM_BEFORE",dir,at,-1,why,true);
   //DIAG117_END
   g117NeedsFresh=false;g117Dom=dir;g117DomAt=at;g117Temp=0;g117M5=0;g117Sub=0;g117Target=-1;g117TargetKey="";g117TargetLevel=0;g117TempAt=0;g117EndAt=at;g117MinorProofAt=0;g117MinorProofSource=-1;g117DomReason=why;g117Revision++;
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_DOM | dir=%d at=%I64d reason=%s epoch=%I64d revision=%I64d temp=RESET",dir,(long)at,why,g117Epoch,g117Revision);
  }
// Bind a post-epoch minor CH receipt to the exact active source; never reuse
// the legacy global last-CH timestamp across unrelated source lifecycles.
void Ts117MinorMatch(const int source,const datetime at)
  {
   if(source<0 || at<=g117DomAt || !TsScIndex47(source)) return;
   g117MinorProofSource=source;g117MinorProofAt=at;g117Revision++;
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_MINOR_PROOF | source=%d at=%I64d revision=%I64d",source,(long)at,g117Revision);
  }
void Ts117End(const datetime at,const string why)
  {
   if(g117Temp==0) return;
   //DIAG117_BEGIN
   TsDiag117Snapshot("TEMP_END_BEFORE",g117Temp,at,g117Target,why,true);
   //DIAG117_END
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_TEMP_END | at=%I64d dir=%d cause=%s target=%d revision=%I64d",(long)at,g117Temp,why,g117Target,g117Revision);
   g117Temp=0;g117M5=0;g117Sub=0;g117Target=-1;g117TargetKey="";g117TargetLevel=0;g117TempAt=0;g117EndAt=at;g117Revision++;
  }
// The slot must still be current in the actual native structure, not merely
// a registry row left active when the corresponding native flag disappeared.
bool Ts117NativeCurrent(const int id)
  {
   if(!TsScLive47(id)) return false;
   TsScSource47 s=g_scSources47[id];int c=s.context,j=s.slot;
   if(c<0 || c>=ArraySize(g_scOwners47) || c>=ArraySize(g_scContexts47) || j<0 || j>=SC47_SLOTS || g_scContexts47[c].source[j]!=id) return false;
   CTsmcEngine *e=g_scOwners47[c].engine;if(e==NULL || e.mTrend==0) return false;
   if(j==SC47_IDM)
     {
      bool leg=(e.mTrend>0?!e.mHOn:!e.mLOn);
      return !s.poi && s.kind=="IDM" && s.dir==e.mTrend && (leg?e.idLvl:e.idDoneLvl)==s.level
             && TsScBorn47(e,leg?e.idBar:e.idDoneBar)==s.born;
     }
   if(j==SC47_DP)
      return s.poi && s.kind=="DP" && e.dOn && !e.zSrch && !e.DpGapBlocked19(e.dTop,e.dBot)
             && s.dir==e.zDir && TsScBorn47(e,e.dX)==s.born;
   if(j==SC47_ENG)
      return !s.poi && s.kind=="ENG" && e.eOn && !e.zSrch && s.dir==e.zDir && e.eLvl==s.level && TsScBorn47(e,e.eBar)==s.born;
   if(j==SC47_EXTREME)
      return s.poi && s.kind=="EX" && e.zTyp!=2 && e.zOn && !e.zSrch && !e.zProv
             && s.dir==e.zDir && TsScBorn47(e,e.zZB)==s.born;
   if(j==SC47_BOUNDARY)
     {
      if(s.poi || e.mTrend!=s.dir) return false;
      if(s.kind=="H") return s.dir==-1 && e.mHOn && e.mH==s.level && TsScBorn47(e,e.mHBar)==s.born;
      if(s.kind=="L") return s.dir==1 && e.mLOn && e.mL==s.level && TsScBorn47(e,e.mLBar)==s.born;
      return false;
     }
   return false;
  }
double Ts117TargetEdge(const TsScSource47 &s,const int dir)
  {return s.poi?(dir>0?s.bot:s.top):s.level;}
//132 STRUCTURE HIGH/LOW CAP (protective only). A temporary route runs AGAINST the structure-TF major trend;
// a close beyond that structure's CH threshold is a CH, i.e. a new dominant, not a destination of the old one.
// Threshold = grabbed wick (mhLvl/mlLvl) while a grab is pending, else the confirmed structure high/low.
// While the major's own BOUNDARY source still shows the pre-grab level, v131 could bind a farther source
// BEYOND the real CH threshold. Returns false (no cap) when the major is not counter to the route.
bool Ts117Cap132(const int dir,double &cap)
  {
   cap=NA_D;
   CTsmcEngine *m=(gChA!=NULL)?gChA.Maj():NULL;
   if(m==NULL || (dir!=1 && dir!=-1) || m.mTrend!=-dir) return false;
   if(dir>0) cap=m.mhPend?m.mhLvl:(m.mHOn?m.mH:NA_D);
   else      cap=m.mlPend?m.mlLvl:(m.mLOn?m.mL:NA_D);
   return TsScPrice47(cap);
  }
// Among ALL current native H1 owners/slots, choose first reachable in the
// requested direction. Geometric distance beats type or layer. Equal prices
// are deterministic: major/minor/sub, then slot order; only an identity tie.
// A quote already inside a live zone (or exactly at a live level) is an
// immediate boundary: never skip through it to reach a farther candidate.
int Ts117FindTarget(const int dir,const datetime at,const double bid,const int kind,string &why)
  {
   why="NO_CURRENT_DESTINATION";
   if(gChA==NULL || (dir!=1 && dir!=-1) || !TsScPrice47(bid)) {why="INVALID_OWNER_DIRECTION_OR_QUOTE";return -1;}
   int best=-1;double distance=0;
   double cap132=NA_D;bool capOn132=Ts117Cap132(dir,cap132),capped132=false; //132
   for(int layer=0;layer<3;layer++)
     {
      CTsmcEngine *owner=(layer==0?gChA.Maj():(layer==1?gChA.mi:gChA.si));
      int c=TsScOwnerIndex47(owner);if(c<0 || c>=ArraySize(g_scContexts47) || g_scContexts47[c].bar>at) continue;
      for(int slot=0;slot<SC47_SLOTS;slot++)
        {
         int id=g_scContexts47[c].source[slot];if(!Ts117NativeCurrent(id)) continue;
         TsScSource47 s=g_scSources47[id];if(s.context!=c || s.slot!=slot || s.observed>at || (s.poi && s.firstConfirmation!="")) continue;
         if(s.poi && (!TsScPrice47(s.top) || !TsScPrice47(s.bot) || s.top<=s.bot)) continue;
         if((s.poi && bid>=s.bot && bid<=s.top) || (!s.poi && bid==s.level))
           {why="ALREADY_AT_DESTINATION";return -1;}
         double edge=Ts117TargetEdge(s,dir);if(!TsScPrice47(edge)) continue;
         double dist=(edge-bid)*dir;if(dist<=0) continue;
         if(capOn132 && (edge-cap132)*dir>_Point*1.0e-7) {capped132=true;continue;} //132 never a target beyond the CH threshold
         if(best<0 || dist<distance) {best=id;distance=dist;}
        }
     }
   if(best>=0) why="NEAREST_LIVE_NATIVE_ALL_H1_LAYERS";
   else if(capped132) why="CAPPED_BY_STRUCTURE_BOUNDARY";
   return best;
  }
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_Diag117.mqh> //DIAG117_INCLUDE
void Ts117BindTarget(const int id,const int dir,const string action,const string why)
  {
   if(!TsScIndex47(id)) return;
   //DIAG117_BEGIN
   TsDiag117Snapshot("TARGET_BIND_BEFORE",dir,TimeCurrent(),id,action,true);
   //DIAG117_END
   g117Target=id;g117TargetKey=g_scSources47[id].key;g117TargetLevel=Ts117TargetEdge(g_scSources47[id],dir);g117Revision++;
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_DEST | action=%s id=%d key=%s kind=%s context=%d slot=%d level=%.8f top=%.8f bot=%.8f observed=%I64d firstConfirmation=%s reason=%s revision=%I64d",action,id,g117TargetKey,g_scSources47[id].kind,g_scSources47[id].context,g_scSources47[id].slot,g117TargetLevel,g_scSources47[id].top,g_scSources47[id].bot,(long)g_scSources47[id].observed,g_scSources47[id].firstConfirmation,why,g117Revision);
  }
// Called on EVERY Ts104Update before its readiness early-return. A frozen
// executable BID crossing the chosen boundary ends the route even when the
// structure engine is temporarily unavailable or inside a mother candle.
void Ts117TargetWatch()
  {
   if(!g117Armed || g117Temp==0 || g117Target<0) return;
   if(g117Epoch!=g_scRebuild47) {Ts117End(TimeCurrent(),"EPOCH_CHANGED");return;}
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(TsScPrice47(bid) && TsScPrice47(g117TargetLevel) && (g117Temp>0?bid>=g117TargetLevel:bid<=g117TargetLevel))
      Ts117End(TimeCurrent(),"DESTINATION_REACHED");
  }
void Ts117TryStart(const int dir,const datetime at,const int kind)
  {
   if(g117Dom==0 || dir!=-g117Dom || at<=g117DomAt || at<=g117EndAt || (g117Temp!=0 && at<g117TempAt)) return;
   string targetWhy="";int target=Ts117FindTarget(dir,at,SymbolInfoDouble(_Symbol,SYMBOL_BID),kind,targetWhy);
   //DIAG117_BEGIN
   TsDiag117Snapshot("TARGET_EVAL",dir,at,target,targetWhy,target>=0);
   //DIAG117_END
   // A CH.ii path may wait for a destination; M5-only needs one.
   if(target<0 && (kind!=5 || targetWhy=="ALREADY_AT_DESTINATION")) {if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_START_BLOCK | at=%I64d kind=%d dir=%d reason=%s",(long)at,kind,dir,targetWhy);return;}
   if(g117Temp!=0 && g117Temp!=dir) return;
   bool first=g117Temp==0;
   if(first) {g117Temp=dir;g117TempAt=at;g117Target=-1;g117TargetKey="";g117TargetLevel=0;}
   if(kind==5) g117Sub=1;else g117M5=1;
   g117Revision++;
   if(first && target>=0) Ts117BindTarget(target,dir,"START",targetWhy);
   if(TsLogAllowed(1))
     {
      PrintFormat("TrueSMC SCENARIO117_TEMP | at=%I64d dir=%d kind=%d m5=%d sub=%d target=%d revision=%I64d",(long)at,dir,kind,g117M5,g117Sub,g117Target,g117Revision);
      if(g117Target<0) PrintFormat("TrueSMC SCENARIO117_DEST_WAIT | at=%I64d reason=%s subPath=ACTIVE",(long)at,targetWhy);
     }
  }

void Ts117Pump()
  {
   if(!Ts104Ready()) return;
   if(g117Epoch!=g_scRebuild47 || !g117Armed)
     {
      Ts117Reset();g117Epoch=g_scRebuild47;g117Armed=true;
      int c=TsScOwnerIndex47(gChA.Maj());int d=(c>=0 && c<ArraySize(g_scContexts47) && !g_scContexts47[c].waiting)?g_scContexts47[c].expect:0;
      if(d==1 || d==-1) Ts117Dominant(d,TimeCurrent(),"FORWARD_SEED_CONTEXT");
      else if(TsLogAllowed(1)) Print("TrueSMC SCENARIO117_DOM_WAIT | reason=NO_CURRENT_STRUCTURE_ROUTE");
     }
   if(g117Overflow) return;
   // Sort by close time; structure major first on a simultaneous close.
   for(int i=1;i<g117N;i++) {Ts117Event e=g117Events[i];int j=i-1;while(j>=0 && (g117Events[j].at>e.at || (g117Events[j].at==e.at && g117Events[j].kind>e.kind))) {g117Events[j+1]=g117Events[j];j--;}g117Events[j+1]=e;}
   for(int i=0;i<g117N;i++)
     {
      Ts117Event e=g117Events[i];if(e.at>TimeCurrent()) {g117Overflow=true;break;}
      if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_EVENT | at=%I64d observed=%I64d kind=%d dir=%d dom=%d domAt=%I64d temp=%d",(long)e.at,(long)TimeCurrent(),e.kind,e.dir,g117Dom,(long)g117DomAt,g117Temp);
      if(e.at<=g117DomAt) {if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_EVENT_SKIP | at=%I64d domAt=%I64d reason=PRE_DOMINANT",(long)e.at,(long)g117DomAt);continue;}
      if(TimeCurrent()-e.at>=PeriodSeconds(InpEntryTF))
        {
         if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_STALE_EVENT | at=%I64d now=%I64d kind=%d dir=%d policy=NO_RETROACTIVE_START",(long)e.at,(long)TimeCurrent(),e.kind,e.dir);
         if(e.kind==1 || e.kind==2)
           {
            //118 A delayed H1 event must never retrospectively start a route.
            // A narrowly revalidated SAME direction is not a historical replay:
            // only when no temporary route exists, retain the previously known
            // dominant if the CURRENT, closed H1 owner and its CURRENT native
            // route independently agree, without a wait/correction conflict.
            // Rebase the receipt to NOW, invalidating old tickets and events.
            // Missing, opposite, waiting, stale, or active-route state stays
            // fail-closed exactly as before. All native entry gates still apply.
            CTsmcEngine *a118=(gChA!=NULL)?gChA.Maj():NULL;
            int c118=(a118!=NULL)?TsScOwnerIndex47(a118):-1;
            bool same118=g117Temp==0 && g117Dom!=0 && e.dir==g117Dom
               && a118!=NULL && a118.mTrend==g117Dom
               && c118>=0 && c118<ArraySize(g_scContexts47)
               && g_scContexts47[c118].trend==g117Dom
               && !g_scContexts47[c118].waiting && g_scContexts47[c118].expect==g117Dom
               && g_scContexts47[c118].bar>=e.at && g_scContexts47[c118].bar<=TimeCurrent();
            if(same118)
              {
               Ts117Dominant(g117Dom,TimeCurrent(),"STALE_SAME_DIR_CURRENT_NATIVE_REVALIDATED");
               if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO118_REVALIDATE | staleAt=%I64d observed=%I64d direction=%d route=NONE action=CURRENT_STATE_ONLY_NO_REPLAY",(long)e.at,(long)TimeCurrent(),e.dir);
              }
            else
              {
               Ts117End(TimeCurrent(),"STALE_MAJOR_NO_REPLAY");
               g117Dom=0;g117DomAt=TimeCurrent();g117NeedsFresh=true;g117Revision++;
               if(TsLogAllowed(1)) Print("TrueSMC SCENARIO117_DOM_WAIT | reason=STALE_MAJOR_NEEDS_FRESH_NATIVE_EVENT");
              }
           }
         else if(e.kind==3 && g117Temp!=0 && e.dir==-g117Temp && e.at>=g117TempAt)
            Ts117End(TimeCurrent(),"STALE_OPPOSITE_CH_SAFETY");
         continue;
        }
      if(e.kind==1 || e.kind==2) Ts117Dominant(e.dir,e.at,e.kind==1?"STRUCT_MAJOR_CH":"STRUCT_MAJOR_BOS");
      else if(e.kind==3 && g117Temp!=0 && e.dir==-g117Temp && e.at>=g117TempAt) Ts117End(e.at,"ENTRY_MAJOR_OPPOSITE_CH");
      else if(e.kind==3 || e.kind==4 || e.kind==5) Ts117TryStart(e.dir,e.at,e.kind);
     }
   g117N=0;
   if(g117Dom==0 && !g117NeedsFresh)
     {
      int c=TsScOwnerIndex47(gChA.Maj());
      int d=(c>=0 && c<ArraySize(g_scContexts47) && !g_scContexts47[c].waiting)?g_scContexts47[c].expect:0;
      if(d==1 || d==-1) Ts117Dominant(d,TimeCurrent(),"FORWARD_ROUTE_BECAME_READY");
     }
   // Recheck identity before considering a nearer newly live destination.
   Ts117TargetWatch();
   //132 a bound destination that now lies beyond the structure CH threshold (e.g. a later wick grab moved it)
   if(g117Temp!=0 && g117Target>=0)
     {
      double cap132=NA_D;
      if(Ts117Cap132(g117Temp,cap132) && TsScPrice47(g117TargetLevel) && (g117TargetLevel-cap132)*g117Temp>_Point*1.0e-7)
         Ts117End(TimeCurrent(),"DESTINATION_BEYOND_STRUCTURE_BOUNDARY");
     }
   if(g117Temp!=0 && g117Target>=0)
     {
      if(!TsScIndex47(g117Target) || g_scSources47[g117Target].key!=g117TargetKey || !Ts117NativeCurrent(g117Target) || (g_scSources47[g117Target].poi && g_scSources47[g117Target].firstConfirmation!=""))
         Ts117End(TimeCurrent(),"DESTINATION_RETIRED_FAILED_OR_REPLACED");
     }
   if(g117Temp!=0)
     {
      string why="";double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      int id=Ts117FindTarget(g117Temp,TimeCurrent(),bid,0,why);
      if(id<0 && why=="ALREADY_AT_DESTINATION") Ts117End(TimeCurrent(),"ALREADY_AT_DESTINATION");
      else if(id>=0 && g117Target<0) Ts117BindTarget(id,g117Temp,"LATE",why);
      else if(id>=0 && g117Target>=0 && id!=g117Target)
        {
         double candidate=Ts117TargetEdge(g_scSources47[id],g117Temp);
         double oldDistance=(g117TargetLevel-bid)*g117Temp,newDistance=(candidate-bid)*g117Temp;
         if(newDistance>0 && newDistance<oldDistance) Ts117BindTarget(id,g117Temp,"NEARER",why);
        }
     }
  }
// Uniform percentage: same configured current-balance budget for all AUTO
// entries. Permission receipts remain mandatory; no layer risk multipliers.
double Ts117Factor(const int requested) {return 1.0;}
string Ts117Signature(const int req,const double factor)
  {return StringFormat("%I64d:%d:%d:%d:%d:%d:%d:%d:%d:%.1f:%d",g117Revision,g117Dom,g117Temp,g117M5,g117Sub,g117Target,g104Phase,g104Dir,g104Source,factor,req);}
bool Ts117Permit(const int req,const string stage,const bool legacy,const bool ready,const bool pending)
  {
   bool subAllowed=g117Temp!=0 && g117Sub!=0 && g104Layer==2 && g104Phase==3 && g104Source>=0 && g104Dir==g117Temp;
   bool tempAllowed=g117Temp!=0 && req==g117Temp && (g117M5!=0 || subAllowed) && g104Phase!=2;
   // A causally fresh, independently confirmed H1 minor can oppose the major;
   // its parent-relative risk is handled separately. Old pre-epoch contacts
   // must not silently restore the temporary counter-direction.
   bool minorAllowed=legacy && g104Layer==1 && g104Phase==3 && g104Source>=0
                     && (g104Touch>g117DomAt || (g117MinorProofSource==g104Source && g117MinorProofAt>g117DomAt));
   // A counter-path does not erase an independently confirmed dominant-side
   // entry. Legacy source/phase and native SCOB checks remain mandatory.
   bool dominantAllowed=legacy && req==g117Dom;
   bool allow=ready && !pending && !g117Overflow && g117Dom!=0 && (tempAllowed || dominantAllowed || minorAllowed);
   string reason=!ready?"NOT_READY":(pending?"PARKED_PENDING":(g117Overflow?"EVENT_OVERFLOW":(g117Dom==0?"NO_DOMINANT":(!allow?"DIRECTION_OR_SOURCE_WAIT":"PASS"))));
   double factor=allow?Ts117Factor(req):0.0;if(allow && factor<=0) {allow=false;reason="PARENT_HISTORY_OR_DIRECTION_MISSING";}
   string sig=Ts117Signature(req,factor);
   if(stage=="CANDIDATE") {g117Ticket=-1;g117TicketFactor=0;if(allow) {g117Ticket=g_entryScope55;g117TicketDir=req;g117TicketRevision=g117Revision;g117TicketSource=g_scScopeEvent47;g117TicketSignature=sig;g117TicketFactor=factor;}}
   else if(allow && (g117Ticket!=g_entryScope55 || g117TicketDir!=req || g117TicketSource!=g_scScopeEvent47 || g117TicketRevision!=g117Revision || g117TicketSignature!=sig || g117TicketFactor!=factor)) {allow=false;reason="STALE_SIZE_TICKET";}
   static string lastCandidate="",lastOther="";
   string stamp=StringFormat("%s:%d:%d:%s:%d:%s:%s",stage,req,(int)allow,sig,g_entryScope55,g_scScopeEvent47,reason);
   bool emit=(stage=="WIRE_SEND" || (stage=="CANDIDATE"?stamp!=lastCandidate:stamp!=lastOther));
   if(stage=="CANDIDATE") lastCandidate=stamp;else lastOther=stamp;
   if(emit) {if(TsLogAllowed(1)) {PrintFormat("TrueSMC SCENARIO117_GATE | stage=%s allow=%d req=%d dom=%d temp=%d m5=%d sub=%d target=%d",stage,(int)allow,req,g117Dom,g117Temp,g117M5,g117Sub,g117Target);PrintFormat("TrueSMC SCENARIO117_RISK | stage=%s reason=%s factor=%.2f activeLayer=%d phase=%d source=%d entry=%d revision=%I64d ticketRev=%I64d",stage,reason,factor,g104Layer,g104Phase,g104Source,g_entryScope55,g117Revision,g117TicketRevision);PrintFormat("TrueSMC SCENARIO117_SCOPE | entry=%d event=%s source=%d activeKey=%s riskPolicy=UNIFORM_CONFIGURED_PERCENT",g_entryScope55,g_scScopeEvent47,g_scScopeSource47,g104Key);}}
   //DIAG117_BEGIN
   if(stage=="WIRE_SEND") TsDiag117Snapshot("TYPE6_WIRE",req,TimeCurrent(),g117Target,reason,allow);
   //DIAG117_END
   return allow;
  }
double Ts117SizeFactor()
  {
   if(!TsEntryIndex55(g_entryScope55) || g_entry55[g_entryScope55].typ!=6) return 1.0;
   if(g117Ticket!=g_entryScope55 || g117TicketSource!=g_scScopeEvent47 || g117TicketRevision!=g117Revision || g117TicketFactor<=0) return 0.0;
   return g117TicketFactor;
  }
#endif
