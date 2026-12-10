//60 Receipt ownership is per final native leg, not a global warmup frontier.
// Rebuild ONLY private FLIP pending/pools from this leg's origin on a context change.
// Never reset native IDM/CH pools, existing drawings, tombstones, entry queues or account state.
void CTsmcEngine::FlipSync60(const int i)
  {
   if(i<0 || i>cur || i>=ArraySize(T)) return;
   int direction=mTrend;
   int origin=direction==1?mLBar:(direction==-1?mHBar:NA_I);
   int epoch=idmBorn17;
   bool valid=(direction==1 || direction==-1) && origin>=0 && origin<=i;
   bool changed=(flipCtxDir60!=direction || flipCtxOrg60!=origin || flipCtxBreak60!=epoch || flipAt60>i);
   if(!valid)
     {
      // No own leg yet: do not accumulate an unbounded pre-structure frontier.
      flipCtxDir60=0;flipCtxOrg60=NA_I;flipCtxBreak60=NA_I;flipAt60=NA_I;
      return;
     }
   if(changed || flipAt60==NA_I)
     {
      if(TsLogAllowed(2)) PrintFormat("TrueSMC FLIP60_CONTEXT | tf=%s layer=%d dir=%d origin=%d breakBar=%d at=%d oldDir=%d oldOrigin=%d oldHighPending=%d oldLowPending=%d oldHighNeed=%.8f oldLowNeed=%.8f action=REBUILD_PRIVATE_RECEIPTS_FROM_OWN_ORIGIN nativeIDMCH=UNCHANGED drawingsAndAccount=UNCHANGED",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,direction,origin,epoch,i,flipCtxDir60,flipCtxOrg60,(int)flipPend58[0],(int)flipPend58[1],flipNeed58[0],flipNeed58[1]);
      for(int d=0;d<2;d++)
        {flipPend58[d]=false;flipPrice58[d]=NA_D;flipNeed58[d]=NA_D;flipOrig58[d]=NA_D;flipPB58[d]=NA_I;flipLast58[d]=origin;}
      flipH57.Clear();flipL57.Clear(); // receipt cache only; source-identity tombstones deliberately retained
      flipCtxDir60=direction;flipCtxOrg60=origin;flipCtxBreak60=epoch;
      //64 The origin has its OWN strict-close observer. Do not contaminate the
      //60 interior-swing frontier with the structural origin (regression fixture60).
      flipOriginPend64=false;
      flipRefHi60=H[0];flipRefLo60=L[0];
      for(int k=1;k<origin;k++)
         if(H[k]>flipRefHi60 || L[k]<flipRefLo60) {flipRefHi60=H[k];flipRefLo60=L[k];}
      if(origin>=1) FlipOrigin64(origin);
      if(H[origin]>flipRefHi60 || L[origin]<flipRefLo60) {flipRefHi60=H[origin];flipRefLo60=L[origin];}
      flipAt60=origin;
     }
   if(flipAt60>=i) return; // one causal observation per closed bar, including physical retry/refind
   double savedHi=rHi,savedLo=rLo;
   for(int k=flipAt60+1;k<=i;k++)
     {
      rHi=flipRefHi60;rLo=flipRefLo60;
      FlipOrigin64(k); //64 optional origin receipt, independent of interior pending/frontier
      FlipReceipts57(k); // strict CLOSE / wick frontier transfer, byte-identical price rules59
      if(H[k]>flipRefHi60 || L[k]<flipRefLo60) {flipRefHi60=H[k];flipRefLo60=L[k];}
     }
   rHi=savedHi;rLo=savedLo; // native reference restored BEFORE all source/drawing/entry consumers
   flipAt60=i;
  }

//58 FLIP-only FULL CLOSE receipts. The major IDM rolling-frontier/full-swing
// algorithm is mirrored for ALL three layers; no native IDM/CH/swing pool mutation.
void CTsmcEngine::FlipReceipts57(const int i)
  {
   if(i<1 || i>cur || IsNa(rHi) || IsNa(rLo)) return;
   for(int d=0;d<2;d++)
     {
      bool hi=d==0;
      double price=hi?H[i]:L[i],ref=hi?rLo:rHi;
      bool formed=hi?H[i]>rHi:L[i]<rLo;
      //26 Two candles are sufficient: a closed outside candle takes the reference
      // extreme then CLOSES strictly through its opposite edge. The directional body
      // orders the new swing before the completion; wick/equal close is NOT enough.
      bool twoBar26=formed && (hi?(C[i]<ref && C[i]<O[i]):(C[i]>ref && C[i]>O[i]));
      CPool *full=hi?GetPointer(flipH57):GetPointer(flipL57);
      // 14.377.22: a later opposite swing AFTER a new origin wick is independent,
      // even when its peak is lower (mirrored higher low). Prefer its formation,
      // but NEVER reset/relax the previous strict-close frontier or publish it early.
      double org=NA_D;int ob=NA_I;
      if(formed)
        {
         int a=flipLast58[d]==NA_I?i-1:flipLast58[d];
         //26 A two-candle outside reversal completes AFTER its peak/low: do not
         // count its completion-side wick as the origin BEFORE that same swing.
         //27 The same HIGH-before-LOW / LOW-before-HIGH body ordering also
         // applies when this outside candle has NOT closed the strict frontier yet.
         // Its later completion-side wick cannot erase the distinct earlier origin.
         // This changes pending identity only; the rolling CLOSE frontier below is
         // preserved/transferred and still must be crossed on a CLOSED bar.
         bool outsideOrdered27=hi?(C[i]<O[i] && L[i]<rLo):(C[i]>O[i] && H[i]>rHi);
         int end26=(twoBar26 || outsideOrdered27)?i-1:i;
         if(hi) LowRange(a,end26,org,ob);else HighRange(a,end26,org,ob);
        }
      bool nextIndependent22=formed && flipPend58[d] && i>flipPB58[d]
         && ob<i && !IsNa(org) && !IsNa(flipOrig58[d])
         //58 FLIP keeps exact comparisons: the three-trade-tick equality allowance is IDM-only.
         // Still require a distinct retest AFTER the previous formation. Never relax
         // strict CLOSE, transfer/reset the frontier, or reuse an old origin.
         && ((hi?org<flipOrig58[d]:org>flipOrig58[d])
             || (org==flipOrig58[d] && ob>flipPB58[d]));
      if(formed && (!flipPend58[d] || (hi?price>flipPrice58[d]:price<flipPrice58[d]) || nextIndependent22))
        {
         if(nextIndependent22 && TsLogAllowed(2,527)) PrintFormat("TrueSMC FLIP58_NEXT_SWING | tf=%s highSwing=%d oldFormation=%d newFormation=%d newLevel=%.8f priorFrontier=%.8f newOrigin=%.8f rule=LATEST_INDEPENDENT_AFTER_NEW_WICK_KEEP_STRICT_FRONTIER_UNTIL_CLOSE",tfNm,(int)hi,flipPB58[d],i,price,flipNeed58[d],org);
         if(flipPend58[d])
           {
            org=hi?MathMin(org,flipOrig58[d]):MathMax(org,flipOrig58[d]);
            flipNeed58[d]=hi?MathMin(flipNeed58[d],org):MathMax(flipNeed58[d],org);
           }
         else flipNeed58[d]=org;
         flipOrig58[d]=org;flipPend58[d]=true;flipPrice58[d]=price;flipPB58[d]=i;flipLast58[d]=i;
        }
      if(!flipPend58[d] || IsNa(flipNeed58[d])) continue;
      double prior=flipNeed58[d];
      if((i>flipPB58[d] || (i==flipPB58[d] && twoBar26)) && (hi?C[i]<prior:C[i]>prior))
        {
         if(!InOneCandle(flipPB58[d],flipPrice58[d],hi,i))
           {
            full.Push(flipPrice58[d],flipPB58[d],i);full.PushZ(prior);
            if(i==cur && TsLogAllowed(2,520)) PrintFormat("TrueSMC FLIP60_FULL_CLOSE | tf=%s highSwing=%d formation=%d completion=%d level=%.8f previousFrontier=%.8f close=%.8f",tfNm,(int)hi,flipPB58[d],i,flipPrice58[d],prior,C[i]);
           }
         flipPend58[d]=false;
        }
      else if(hi?L[i]<prior:H[i]>prior)
        {
         flipNeed58[d]=hi?L[i]:H[i];
         if(st.debug && TsLogAllowed(2,521)) PrintFormat("TrueSMC FLIP58_WICK_TRANSFER | tf=%s highSwing=%d formation=%d bar=%d oldFrontier=%.8f newFrontier=%.8f close=%.8f",tfNm,(int)hi,flipPB58[d],i,prior,flipNeed58[d],C[i]);
        }
     }
  }
bool CTsmcEngine::FlipClosePivot57(const int candle,const bool high,const int at)
  {
   CPool *pl=high?GetPointer(flipH57):GetPointer(flipL57);
   for(int k=pl.Size()-1;k>=0;k--)
      if(pl.b[k]==candle && pl.c[k]>=candle && pl.c[k]<=at) return true;
   return false;
  }
int CTsmcEngine::FlipSwing57(const int d,const int origin,const int at)
  {
   CPool *pl=d==0?GetPointer(flipH57):GetPointer(flipL57);
   int best=NA_I;
   for(int k=pl.Size()-1;k>=0;k--)
      if(pl.b[k]>=origin && pl.b[k]>best && pl.b[k]<=at && pl.c[k]>=pl.b[k] && pl.c[k]<=at) best=pl.b[k];
   return best;
  }
CTsmcEngine *CTsmcEngine::FlipRoot57(const int d,const int origin)
  {
   int direction=d==0?-1:1;
   if(d<0 || d>1 || mTrend!=direction || origin<0 || origin!=(d==0?mHBar:mLBar)) return NULL;
   CTsmcEngine *root=GetPointer(this);
   // Only the actual containing same-direction leg. Opposite/counter legs and other TFs are separate.
   for(int depth=0;depth<2;depth++)
     {
      CTsmcEngine *parent=root.srcP;
      if(parent==NULL || parent.tf!=tf || parent.mTrend!=direction) break;
      int po=d==0?parent.mHBar:parent.mLBar,ro=d==0?root.mHBar:root.mLBar;
      if(po<0 || po>ro) break;
      root=parent;
     }
   return root;
  }
bool CTsmcEngine::FlipSameLeg57(CTsmcEngine *other,const int d,const int otherOrigin)
  {
   if(other==NULL || other.tf!=tf || d<0 || d>1) return false;
   CTsmcEngine *root=FlipRoot57(d,d==0?mHBar:mLBar);
   return root!=NULL && root==other.FlipRoot57(d,otherOrigin);
  }
void CTsmcEngine::FlipMarkRetired57(const int candle,const int d)
  {
   if(d<0 || d>1 || candle<0 || candle>=ArraySize(T)) return;
   for(int k=0;k<ArraySize(flipRetired57);k++) if(flipRetired57[k]==candle*2+d) return;
   int n=ArraySize(flipRetired57);ArrayResize(flipRetired57,n+1);flipRetired57[n]=candle*2+d;
   if(TsLogAllowed(2)) PrintFormat("TrueSMC FLIP57_SOURCE_RETIRED | tf=%s layer=%d dir=%d born=%I64d closedBar=%I64d pending=CANCEL openPositions=UNCHANGED",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,d==0?-1:1,(long)T[candle],(long)T[cur]);
  }
bool CTsmcEngine::FlipIsRetired57(const datetime born,const int d)
  {
   for(int k=0;k<ArraySize(flipRetired57);k++)
      if(flipRetired57[k]>=0 && flipRetired57[k]%2==d && flipRetired57[k]/2<ArraySize(T) && T[flipRetired57[k]/2]==born) return true;
   return false;
  }
void CTsmcEngine::FlipLegResolve57()
  {
   CTsmcEngine *peers[3];bool any=false;
   for(int q=0;q<3;q++) {peers[q]=fPeer[q];if(peers[q]!=NULL) any=true;}
   if(!any) peers[0]=GetPointer(this);
   // Read winners first, mutate second. Latest source candle wins; equal identity keeps higher layer.
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *owner=peers[q];if(owner==NULL) continue;
      for(int d=0;d<2;d++)
        {
         CTsmcEngine *root=owner.FlipRoot57(d,d==0?owner.mHBar:owner.mLBar);
         if(root==NULL) continue;
         int best=NA_I,winner=-1;
         for(int r=0;r<3;r++)
           {
            CTsmcEngine *candidate=peers[r];if(candidate==NULL || candidate.tf!=owner.tf) continue;
            if(candidate.fSt[d]!=0 && !candidate.fPrv[d] && candidate.FlipRoot57(d,candidate.fOrg[d])==root
               && candidate.fK[d]>best) {best=candidate.fK[d];winner=r;}
            for(int x=0;x<ArraySize(candidate.fxR);x++)
               if(candidate.fxD[x]==d && candidate.FlipRoot57(d,candidate.fxOrg377[x])==root && candidate.fxK[x]>best)
                 {best=candidate.fxK[x];winner=r;}
           }
         if(best<0) continue; // no admitted replacement: retain previous untouched source
         if(owner.fSt[d]==1 && owner.FlipRoot57(d,owner.fOrg[d])==root
            && (owner.fK[d]<best || (owner.fK[d]==best && q>winner)))
           {
            if(TsLogAllowed(2)) PrintFormat("TrueSMC FLIP57_RETIRE | tf=%s layer=%d dir=%d born=%I64d replacement=%I64d rootOrigin=%d reason=NEWER_VALID_CLOSE_SWING_FLIP pending=CANCEL openPositions=UNCHANGED",owner.tfNm,q,d==0?-1:1,(long)owner.T[owner.fK[d]],(long)owner.T[best],d==0?root.mHBar:root.mLBar);
            owner.FlipMarkRetired57(owner.fK[d],d);owner.FlipDrop342(d);
           }
         for(int x=ArraySize(owner.fxR)-1;x>=0;x--)
            if(owner.fxU[x] && owner.fxD[x]==d && owner.FlipRoot57(d,owner.fxOrg377[x])==root
               && (owner.fxK[x]<best || (owner.fxK[x]==best && q>winner)))
              {owner.FlipMarkRetired57(owner.fxK[x],d);owner.Del(owner.fxR[x]);owner.Del(owner.fxT[x]);owner.FixDel(x);}
        }
     }
  }

//58 Formation and completion are separate facts; the current bar may only use a causal FULL receipt.
int CTsmcEngine::FlipCompleted58(const int d,const int candle,const int at)
  {
   CPool *pl=d==0?GetPointer(flipH57):GetPointer(flipL57);
   for(int k=pl.Size()-1;k>=0;k--)
      if(pl.b[k]==candle && pl.c[k]>=candle && pl.c[k]<=at) return pl.c[k];
   return NA_I;
  }

//64 Structural-origin fallback only. The existing60 interior observer stays exact.
// Same full-close/rolling-wick/mother exclusion, no IDM prerequisite or raw pivot.
void CTsmcEngine::FlipOrigin64(const int i)
  {
   int origin=flipCtxOrg60,d=flipCtxDir60==-1?0:1;
   if(origin<1 || i<origin || i>cur) return;
   bool hi=d==0;
   if(i==origin)
     {
      bool formed=hi?H[i]>flipRefHi60:L[i]<flipRefLo60;
      if(!formed) return;
      bool ordered=hi?(C[i]<O[i] && L[i]<flipRefLo60):(C[i]>O[i] && H[i]>flipRefHi60);
      double org;int ob;
      if(hi) LowRange(origin-1,ordered?origin-1:origin,org,ob);
      else HighRange(origin-1,ordered?origin-1:origin,org,ob);
      if(IsNa(org)) return;
      flipOriginNeed64=org;flipOriginPend64=true;
     }
   if(!flipOriginPend64) return;
   // A later higher HIGH/lower LOW supersedes this origin, never publish a stale pivot.
   if(i>origin && (hi?H[i]>H[origin]:L[i]<L[origin])) {flipOriginPend64=false;return;}
   double prior=flipOriginNeed64;
   bool two= i==origin && (hi?(C[i]<flipRefLo60 && C[i]<O[i]):(C[i]>flipRefHi60 && C[i]>O[i]));
   if((i>origin || two) && (hi?C[i]<prior:C[i]>prior))
     {
      if(!InOneCandle(origin,hi?H[origin]:L[origin],hi,i))
        {
         CPool *full=hi?GetPointer(flipH57):GetPointer(flipL57);
         full.Push(hi?H[origin]:L[origin],origin,i);full.PushZ(prior);
         if(i==cur && TsLogAllowed(2)) PrintFormat("TrueSMC FLIP64_ORIGIN_CLOSE | tf=%s origin=%d completed=%d dir=%d frontier=%.8f close=%.8f IDM=OPTIONAL",tfNm,origin,i,flipCtxDir60,prior,C[i]);
        }
      flipOriginPend64=false;
     }
   else if(hi?L[i]<prior:H[i]>prior) flipOriginNeed64=hi?L[i]:H[i];
  }
