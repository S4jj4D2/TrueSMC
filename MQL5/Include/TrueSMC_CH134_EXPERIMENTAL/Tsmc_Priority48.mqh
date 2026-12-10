//83 SAME-TF active structure arbitration: equal IDM or intersecting eligible POIs.
// Whole lower-priority structure retired. DP vs EX/MPL price overlap exempt.
//88 Geometric POI conflict requires SAME direction (user choice same_dir_only).
//89 The exact higher POI that triggered the lower reactive Ch.i/Ch.ii is its origin, not a duplicate.
#ifndef TSMC_PRIORITY48_MQH
#define TSMC_PRIORITY48_MQH
struct TsPriorityZone48 {datetime born,last;int dir,kind;double top,bot;};
bool TsPriorityPrice83(const double p)
  {return !IsNa(p) && MathIsValidNumber(p);}
bool TsPriorityBar83(CTsmcEngine *e,const int b)
  {return e!=NULL && b>=0 && b<=e.cur && e.cur<ArraySize(e.T) && e.T[b]>0 && e.T[e.cur]>=e.T[b];}
int TsPriorityZones48(CTsmcEngine *e,TsPriorityZone48 &zones[])
  {
   if(e==NULL || e.mTrend==0 || ArraySize(zones)<4) return 0;
   int bars[4],dirs[4];bool valid[4];double top[4],bot[4];
   bars[0]=e.zZB;dirs[0]=e.zDir;top[0]=e.zTop;bot[0]=e.zBot;valid[0]=e.zOn && !e.zSrch && !e.zProv;
   bars[1]=e.dX;dirs[1]=e.zDir;top[1]=e.dTop;bot[1]=e.dBot;valid[1]=e.dOn && !e.zSrch && !e.DpGapBlocked19(e.dTop,e.dBot);
   for(int f=0;f<2;f++) {bars[f+2]=e.fK[f];dirs[f+2]=f==0?-1:1;top[f+2]=e.fT[f];bot[f+2]=e.fB[f];valid[f+2]=e.fSt[f]!=0 && !e.fPrv[f];}
   int n=0;
   for(int j=0;j<4;j++)
     if(valid[j] && TsPriorityBar83(e,bars[j]) && TsPriorityPrice83(top[j]) && TsPriorityPrice83(bot[j]) && top[j]>=bot[j])
       {zones[n].born=e.T[bars[j]];zones[n].last=e.T[e.cur];zones[n].dir=dirs[j];zones[n].kind=j<2?j:2;zones[n].top=top[j];zones[n].bot=bot[j];n++;}
   return n;
  }
bool TsPriorityIdm83(CTsmcEngine *a,CTsmcEngine *b)
  {
   // Live selected IDM (or confirmed on this close), never extend a completed
   // historical line into the future merely because its price remains in a field.
   bool aliveA=(a.mTrend==1?!a.mHOn:!a.mLOn) || a.evIDM;
   bool aliveB=(b.mTrend==1?!b.mHOn:!b.mLOn) || b.evIDM;
   if(!aliveA || !aliveB) return false;
   if(TsPriorityBar83(a,a.idBar) && TsPriorityBar83(b,b.idBar) && TsPriorityPrice83(a.idLvl) && TsPriorityPrice83(b.idLvl)
      && MathAbs(a.idLvl-b.idLvl)<=_Point*0.5
      && MathMax(a.T[a.idBar],b.T[b.idBar])<=MathMin(a.T[a.cur],b.T[b.cur])) return true;
   return false;
  }
//89 Same owner engine, same POI family (0=EX/MPL, 1=DP) and identical edges as the trigger receipt.
// Valid only while the lower leg is still the triggered reaction (rxLeg); cleared by own CH/termination/reset.
bool TsPriorityReactionOrigin89(CTsmcEngine *higher,CTsmcEngine *lower,const TsPriorityZone48 &z)
  {
   return lower.rxLeg && lower.rxOwner89==higher && z.kind==lower.rxKind89 && z.kind!=2
          && z.top==lower.rxTop89 && z.bot==lower.rxBot89;
  }
bool TsPriorityDuplicate48(CTsmcEngine *higher,CTsmcEngine *lower)
  {
   if(higher==NULL || lower==NULL || higher==lower || higher.tf!=lower.tf || higher.mTrend==0 || lower.mTrend==0) return false;
   if(TsPriorityIdm83(higher,lower)) return true;
   TsPriorityZone48 a[4],b[4];int na=TsPriorityZones48(higher,a),nb=TsPriorityZones48(lower,b);
   for(int i=0;i<na;i++) for(int j=0;j<nb;j++)
     {
      // Standing70/72 exception: DP may overlap EX/MPL, including equal-born POIs.
      if((a[i].kind==1 && b[j].kind==0) || (a[i].kind==0 && b[j].kind==1)) continue;
      if(MathMax(a[i].born,b[j].born)>MathMin(a[i].last,b[j].last)) continue;
      if(TsPriorityReactionOrigin89(higher,lower,a[i])) continue; //89 reaction to this POI, not a duplicate
      bool shared=a[i].born==b[j].born && a[i].dir==b[j].dir;
      //88 Opposite-direction POIs (e.g. minor demand reaching major supply/DP) are NOT a
      // duplicate structure: the lower one continues and ends only by its own CH/invalidation.
      bool overlap=a[i].dir==b[j].dir && MathMax(a[i].bot,b[j].bot)<=MathMin(a[i].top,b[j].top);
      if(shared || overlap) return true;
     }
   return false;
  }
void TsPriorityRetire48(CTsmcEngine *e,CTsmcScob *sc,const int winner,const int loser,const int i)
  {
   if(e==NULL) return;long floor=e.priorityFloor48;
   //86 A later source conflict retires ACTIVE ownership, not earlier confirmed
   // structural history. Save current upgraded-grab handles before native reset.
   bool break86=e.evBullCH || e.evBearCH || e.evBullBOS || e.evBearBOS;
   string currentL86=break86?e.brkL:"",currentT86=break86?e.brkT:"";
   // Preserve source tombstones: a reseed/refind is NOT an unused POI.
   int c=TsScOwnerIndex47(e);
   if(c>=0)
     {
      for(int k=0;k<ArraySize(g_scSources47);k++) if(g_scSources47[k].context==c && !g_scSources47[k].obsolete)
        {g_scSources47[k].dead=true;g_scSources47[k].active=false;g_scSources47[k].failedAt=e.CloseTime(i);}
      TsScContextEmpty47(g_scContexts47[c]);g_scOwners47[c].chSource=-1;g_scOwners47[c].chEvent="";g_scOwners47[c].chTime=0;
      g_scMutation47++;
     }
   e.RetireDuplicate48(); //50 public bridge to protected native termination
   // Terminate's continuation exception must NOT retain a loser flip as a source.
   for(int f=0;f<2;f++) {e.fSt[f]=0;e.fPrv[f]=false;e.fLK[f]=NA_I;e.fLOrg[f]=NA_I;}
   while(ArraySize(e.fxR)>0) e.FixDel(ArraySize(e.fxR)-1);
   e.tDir=0;e.tProof9=false;e.tTouch9=0;e.trgAny=false;e.trgProof9=false;e.trgOwner6=NULL;
   e.trB.tDir=0;e.trB.proof9=false;e.trB.touch9=0;
   e.trC.tDir=0;e.trC.proof9=false;e.trC.touch9=0;
   //84 parked state cleared inside RetireDuplicate48; no external protected call
   e.trgCH=false;e.trgMaj=false;e.rst=false;e.evBullCH=false;e.evBearCH=false;e.evBullBOS=false;e.evBearBOS=false;e.evIDM=false;e.evIdmT=false;
   e.mH=NA_D;e.mL=NA_D;e.exLvl=NA_D;e.exBar=NA_I;
   e.priorityRetired48=e.CloseTime(i);
   e.tradeCut9=e.CloseTime(i); // revoke native pending receipts, never account state
   if(sc!=NULL) {sc.Clr();for(int d=0;d<2;d++) {sc.evOn[d]=false;sc.evSource47[d]=-1;sc.evEvent47[d]="";}}
   //86 Remove unfinished/active loser drawings and same-bar duplicate CH/BOS.
   // A CH/IDM/BOS confirmed BEFORE this Step remains DRAWING ONLY, even if it
   // belongs to the now-retired leg. Never keep its active source or pending order.
   if(e.draw)
     {
      int pl=StringLen(e.pfx);
      if(Reg98Ok())
        {
         //98 same filter over OUR name index instead of every chart object
         ulong t98=GetMicrosecondCount();
         for(int j98=g_reg98N-1;j98>=0;j98--)
           {string name=g_reg98[j98];if(StringFind(name,e.pfx)!=0) continue;
            long num=StringToInteger(StringSubstr(name,pl));
            if(num<=floor) continue;
            bool past86=num<=e.priorityStepFloor86 && e.HistoryKept24(name) && name!=currentL86 && name!=currentT86;
            if(!past86) {Reg98Drop(j98);ObjectDelete(0,name);}}
         g_ld98ScanUs+=GetMicrosecondCount()-t98;
        }
      else
      for(int k=ObjectsTotal(0,0,-1)-1;k>=0;k--)
        {string name=ObjectName(0,k,0,-1);if(StringFind(name,e.pfx)!=0) continue;
         long num=StringToInteger(StringSubstr(name,pl));
         if(num<=floor) continue;
         bool past86=num<=e.priorityStepFloor86 && e.HistoryKept24(name) && name!=currentL86 && name!=currentT86;
         if(!past86) ObjectDelete(0,name);}
     }
   e.PoiPublish342(i); // current close only; older snapshots immutable
   if(TsLogAllowed(1) && e.CloseTime(i)>=TimeCurrent()-2*PeriodSeconds(e.tf)) PrintFormat("TrueSMC PRIORITY48_RETIRE | tf=%s winner=%d loser=%d bar=%I64d rule=SAME_TF_IDM_OR_POI_CONFLICT83 winnerOrder=MAJOR_MINOR_SUB pending=CANCEL openPositions=UNCHANGED",e.tfNm,winner,loser,(long)e.CloseTime(i));
  }
void TsPriorityResolve48(CTsmcEngine *major,CTsmcEngine *minor,CTsmcEngine *sub,CTsmcScob *minorSc,CTsmcScob *subSc,const int i)
  {
   bool rm=TsPriorityDuplicate48(major,minor);
   if(rm)
     {
      TsPriorityRetire48(minor,minorSc,0,1,i);
      if(sub!=NULL && sub.mTrend!=0 && sub.tf==minor.tf && sub.srcP==minor)
         TsPriorityRetire48(sub,subSc,0,2,i);
     }
   if(sub==NULL || sub.mTrend==0) return;
   if(TsPriorityDuplicate48(major,sub)) TsPriorityRetire48(sub,subSc,0,2,i);
   else if(TsPriorityDuplicate48(minor,sub)) TsPriorityRetire48(sub,subSc,1,2,i);
  }
#endif
