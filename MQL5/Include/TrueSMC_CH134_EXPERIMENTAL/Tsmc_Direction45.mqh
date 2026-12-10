//45 Read-only majority of LIVE engines, NEVER last-break/event/weighted direction.
#ifndef TSMC_DIRECTION45_MQH
#define TSMC_DIRECTION45_MQH
struct TsDirState45
  {
   int vote[9]; // big major/minor/sub, structure major/minor/sub, entry major/minor/sub
   datetime bar[3];
   int buys,sells,missing,direction;
   bool ready;
   string reason;
  };
long g_dirRead45=0,g_dirAllow45=0,g_dirBlock45=0;
string g_dirObserved45="",g_dirCandidate45[2],g_dirSerialized45[2],g_dirRetry45[2];
int TsDirWinner45(const int buys,const int sells)
  {return buys>sells?1:(sells>buys?-1:0);}
void TsDirEmpty45(TsDirState45 &s)
  {
   for(int i=0;i<9;i++) s.vote[i]=0;
   for(int k=0;k<3;k++) s.bar[k]=0;
   s.buys=0;s.sells=0;s.missing=9;s.direction=0;s.ready=false;s.reason="ENGINE_NOT_READY";
  }
bool TsDirLayer45(CTsmcEngine *e,const datetime bar,int &vote)
  {
   vote=0;
   if(e==NULL) return true; // missing layer = zero, no redistribution of its vote
   int n=ArraySize(e.T);
   if(n<=0 || e.cur<0 || e.cur>=n || e.T[e.cur]!=bar) return false;
   if(e.mTrend!=0 && e.mTrend!=1 && e.mTrend!=-1) return false;
   vote=e.mTrend; // Reset/Terminate =>0; Seed/reversal/continuation => actual CURRENT state
   return true;
  }
bool TsDirGroup45(CChain *chain,const int k,const int offset,TsDirState45 &s)
  {
   if(chain==NULL || k<0 || k>=chain.n || chain.e[k]==NULL) return false;
   CTsmcEngine *major=chain.e[k];
   int dn=chain.done[k],n=ArraySize(major.T);
   // A missing layer is not missing history. Stale/held/rebuilding major => wait,
   // including the first quote of a new bar BEFORE OnNewEntryBar has run.
   datetime closed=iTime(_Symbol,major.tf,1);
   if(closed<=0 || dn<0 || dn>=n || major.T[dn]!=closed) return false;
   s.bar[offset/3]=closed;
   CTsmcEngine *minor=(k==chain.ci)?chain.mi:chain.m[k];
   CTsmcEngine *sub=(k==chain.ci)?chain.si:chain.s[k];
   if(!TsDirLayer45(major,closed,s.vote[offset])) return false;
   if(!TsDirLayer45(minor,closed,s.vote[offset+1])) return false;
   if(!TsDirLayer45(sub,closed,s.vote[offset+2])) return false;
   return true;
  }
bool TsDirRead45(TsDirState45 &s)
  {
   TsDirEmpty45(s);g_dirRead45++;
   if(!gReady || !gRdA || !gRdB || gChA==NULL || gChB==NULL) return false;
   int big=gChA.FindE(InpBigTF);
   if(!TsDirGroup45(gChA,big,0,s) || !TsDirGroup45(gChA,gChA.ci,3,s)
      || !TsDirGroup45(gChB,gChB.ci,6,s))
     {s.reason="STALE_OR_HELD_ENGINE";return false;}
   s.missing=0;
   for(int i=0;i<9;i++)
     {if(s.vote[i]>0) s.buys++;else if(s.vote[i]<0) s.sells++;else s.missing++;}
   s.direction=TsDirWinner45(s.buys,s.sells);s.ready=true;
   s.reason=s.direction==0?"TIE_WAIT":"MAJORITY";return true;
  }
string TsDirSignature45(const TsDirState45 &s)
  {
   return StringFormat("%d:%s:%I64d:%I64d:%I64d:%d,%d,%d:%d,%d,%d:%d,%d,%d",(int)s.ready,s.reason,
      (long)s.bar[0],(long)s.bar[1],(long)s.bar[2],s.vote[0],s.vote[1],s.vote[2],s.vote[3],s.vote[4],s.vote[5],s.vote[6],s.vote[7],s.vote[8]);
  }
void TsDirLog45(const TsDirState45 &s,const int requested,const string stage,const bool allow)
  {
   if(!TsLogAllowed(1)) return;
   PrintFormat("TrueSMC DIR45 | stage=%s requested=%d allow=%d ready=%d reason=%s buy=%d sell=%d missing=%d winner=%d bigTF=%d structTF=%d entryTF=%d big=%d,%d,%d structure=%d,%d,%d entry=%d,%d,%d bigBar=%I64d structBar=%I64d entryBar=%I64d effectiveCycle=%d policy=EQUAL_ACTIVE_9_NEW_ENTRY_ONLY sym=%s",
      stage,requested,(int)allow,(int)s.ready,s.reason,s.buys,s.sells,s.missing,s.direction,
      (int)InpBigTF,(int)InpStructTF,(int)InpEntryTF,s.vote[0],s.vote[1],s.vote[2],s.vote[3],s.vote[4],s.vote[5],s.vote[6],s.vote[7],s.vote[8],
      (long)s.bar[0],(long)s.bar[1],(long)s.bar[2],(int)TsModeOn37(),_Symbol);
  }
void TsDirObserve45()
  {
   TsDirState45 s;TsDirRead45(s);string sig=TsDirSignature45(s);
   if(sig!=g_dirObserved45) {g_dirObserved45=sig;TsDirLog45(s,0,"OBSERVE",false);}
  }
bool TsDirLegacyPermit45(const int requested,const string stage)
  {
   TsDirState45 s;bool ready=TsDirRead45(s);
   bool allow=ready && (requested==1 || requested==-1) && s.direction!=0 && requested==s.direction;
   if(allow) g_dirAllow45++;else g_dirBlock45++;
   string sig=TsDirSignature45(s)+StringFormat(":%d:%d",requested,(int)allow);int side=requested>0?1:0;
   bool emit=true;
   if(stage=="CANDIDATE") {emit=sig!=g_dirCandidate45[side];g_dirCandidate45[side]=sig;}
   else if(stage=="SERIALIZED_ENTRY") {emit=sig!=g_dirSerialized45[side];g_dirSerialized45[side]=sig;}
   else if(stage=="PHYSICAL_RETRY") {emit=sig!=g_dirRetry45[side];g_dirRetry45[side]=sig;}
   // Every WIRE_SEND decision is retained even on repeated physical retries.
   if(emit) TsDirLog45(s,requested,stage,allow);
   return allow;
  }
bool TsDirInit45()
  {
   if(PeriodSeconds(InpEntryTF)<=0 || PeriodSeconds(InpStructTF)<=PeriodSeconds(InpEntryTF)
      || PeriodSeconds(InpBigTF)<=PeriodSeconds(InpStructTF))
     {Print("TrueSMC DIR45_CONFIG_ERROR | distinct ordered TFs required: BIG>STRUCTURE>ENTRY");return false;}
   Print("TrueSMC DIR45_CFG | enabled=0 authority=SCENARIO47 noAlignmentRiskBoost=1 riskAndExits=UNCHANGED");
   return true;
  }
#endif
