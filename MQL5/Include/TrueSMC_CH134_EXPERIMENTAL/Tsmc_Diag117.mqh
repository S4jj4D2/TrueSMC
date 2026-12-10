// DIAG117: TESTER-ONLY OBSERVER. Reads existing state; no decision/order mutation.
// Snapshot is the state at the call site, not proof of prior intrabar history.
#ifndef TSMC_DIAG117_MQH
#define TSMC_DIAG117_MQH
long g_diag117Sequence=0;
void TsDiag117Snapshot(const string where,const int direction,const datetime evaluationAt,
                       const int selected,const string decision,const bool allowed)
  {
   if(!MQLInfoInteger(MQL_TESTER) || !TsLogAllowed(1)) return;
   long audit=++g_diag117Sequence;
   datetime now=TimeCurrent();double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   int typ=TsEntryIndex55(g_entryScope55)?g_entry55[g_entryScope55].typ:-1;
   PrintFormat("TrueSMC DIAG117_HEAD | audit=%I64d point=%s now=%I64d evalAt=%I64d entry=%d type=%d requested=%d allowed=%d event=%s scopedSource=%d scopedContext=%d bid=%.8f ask=%.8f",audit,where,(long)now,(long)evaluationAt,g_entryScope55,typ,direction,(int)allowed,g_scScopeEvent47,g_scScopeSource47,g_scScopeContext47,bid,ask);
   PrintFormat("TrueSMC DIAG117_ROUTE | audit=%I64d dom=%d domAt=%I64d domReason=%s temp=%d tempAt=%I64d m5=%d sub=%d target=%d targetLevel=%.8f revision=%I64d selected=%d decision=%s armed=%d needsFresh=%d overflow=%d",audit,g117Dom,(long)g117DomAt,g117DomReason,g117Temp,(long)g117TempAt,g117M5,g117Sub,g117Target,g117TargetLevel,g117Revision,selected,decision,(int)g117Armed,(int)g117NeedsFresh,(int)g117Overflow);
   PrintFormat("TrueSMC DIAG117_GATE | audit=%I64d phase=%d dir=%d source=%d sourceLayer=%d sourceKey=%s sourceDir=%d touch=%I64d lastCH=%I64d ref=%.8f refBar=%I64d extreme=%.8f reason=%s ticketEntry=%d ticketRev=%I64d ticketDir=%d",audit,g104Phase,g104Dir,g104Source,g104Layer,g104Key,g104SourceDir,(long)g104Touch,(long)g104LastCh,g104Ref,(long)g104RefBar,g104Extreme,g104Reason,g117Ticket,g117TicketRevision,g117TicketDir);
   for(int c=0;c<ArraySize(g_scContexts47) && c<ArraySize(g_scOwners47);c++)
     {
      CTsmcEngine *e=g_scOwners47[c].engine;if(e==NULL) continue;
      TsScContext47 x=g_scContexts47[c];
      datetime currentBar=(e.cur>=0 && e.cur<ArraySize(e.T))?e.T[e.cur]:0;
      datetime idBorn=TsScBorn47(e,e.idBar),idDoneBorn=TsScBorn47(e,e.idDoneBar);
      PrintFormat("TrueSMC DIAG117_CTX | audit=%I64d context=%d tf=%d layer=%d engineBar=%I64d contextBar=%I64d trend=%d engineTrend=%d expected=%d correction=%d wait=%d target=%d reacted=%d stage=%d reason=%s",audit,c,(int)e.tf,g_scOwners47[c].layer,(long)currentBar,(long)x.bar,x.trend,e.mTrend,x.expect,(int)x.correction,(int)x.waiting,x.target,x.reacted,x.stage,x.reason);
      PrintFormat("TrueSMC DIAG117_NATIVE | audit=%I64d context=%d idLevel=%.8f idBorn=%I64d idDoneLevel=%.8f idDoneBorn=%I64d high=%.8f highOn=%d low=%.8f lowOn=%d zoneDir=%d dpOn=%d dpTop=%.8f dpBot=%.8f engOn=%d engLevel=%.8f exOn=%d exType=%d provisional=%d searching=%d",audit,c,e.idLvl,(long)idBorn,e.idDoneLvl,(long)idDoneBorn,e.mH,(int)e.mHOn,e.mL,(int)e.mLOn,e.zDir,(int)e.dOn,e.dTop,e.dBot,(int)e.eOn,e.eLvl,(int)e.zOn,e.zTyp,(int)e.zProv,(int)e.zSrch);
      for(int j=0;j<SC47_SLOTS;j++)
        {
         int id=x.source[j];if(!TsScIndex47(id)) continue;
         TsScSource47 s=g_scSources47[id];
         // Native target compatibility is only evaluated for H1 structure slots.
         int native=-1;
         if(e.tf==InpStructTF && j<=SC47_BOUNDARY) native=(int)Ts117NativeCurrent(id);
         double edge=s.poi?(direction>0?s.bot:s.top):s.level;
         double dist=(direction==1 || direction==-1)?(edge-bid)*direction:0.0;
         bool inside=s.poi?(TsScPrice47(s.top) && TsScPrice47(s.bot) && s.top>s.bot && bid>=s.bot && bid<=s.top):(TsScPrice47(s.level) && bid==s.level);
         PrintFormat("TrueSMC DIAG117_SRC | audit=%I64d context=%d slot=%d id=%d kind=%s key=%s dir=%d poi=%d active=%d dead=%d obsolete=%d nativeTarget=%d level=%.8f top=%.8f bot=%.8f",audit,c,j,id,s.kind,s.key,s.dir,(int)s.poi,(int)s.active,(int)s.dead,(int)s.obsolete,native,s.level,s.top,s.bot);
         PrintFormat("TrueSMC DIAG117_LIFE | audit=%I64d context=%d slot=%d id=%d born=%I64d observed=%I64d touch=%I64d lastTouch=%I64d sweep=%I64d failedAt=%I64d firstAt=%I64d first=%s confirmations=%I64d edge=%.8f signedDist=%.8f inside=%d",audit,c,j,id,(long)s.born,(long)s.observed,(long)s.touch,(long)s.lastTouch,(long)s.sweep,(long)s.failedAt,(long)s.firstConfirmedAt,s.firstConfirmation,s.confirmations,edge,dist,(int)inside);
        }
     }
   PrintFormat("TrueSMC DIAG117_END | audit=%I64d point=%s",audit,where);
  }
#endif
