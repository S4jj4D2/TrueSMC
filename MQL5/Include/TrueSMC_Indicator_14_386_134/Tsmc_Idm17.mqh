// I17 Initial IDM can be internal to a larger swing, replacement cannot.
// Full/initial MAJOR receipts require a strict CLOSE beyond the PREVIOUS frontier.
// Each unclosed wick transfers the frontier. These receipts do not alter native Layer1 pools.
void CTsmcEngine::IdmMajorReceipts17(const int i)
  {
   if(isMin || i<1 || i>cur || IsNa(rHi) || IsNa(rLo)) return;
   for(int d=0;d<2;d++)
     {
      bool hi=d==0;
      double price=hi?H[i]:L[i],ref=hi?rLo:rHi;
      bool formed=hi?H[i]>rHi:L[i]<rLo;
      //26 Two candles are sufficient: a closed outside candle takes the reference
      // extreme then CLOSES strictly through its opposite edge. The directional body
      // orders the new swing before the completion; wick/equal close is NOT enough.
      bool twoBar26=formed && (hi?(C[i]<ref && C[i]<O[i]):(C[i]>ref && C[i]>O[i]));
      CPool *raw=hi?GetPointer(idmRawH17):GetPointer(idmRawL17);
      CPool *full=hi?GetPointer(idmFullH17):GetPointer(idmFullL17);
      // Raw here means initial-inside-larger-swing is allowed, NOT wick completion.
      if(formed) {raw.Push(price,i,NA_I);raw.PushZ(ref);}
      for(int k=raw.Size()-1;k>=0;k--)
        {
         if(raw.c[k]!=NA_I) continue;
         if(i>raw.b[k] && (hi?H[i]>raw.p[k]:L[i]<raw.p[k])) {raw.c[k]=-2;continue;} // pending peak extended, no old phantom pivot
         double need=raw.z[k];
         if((i>raw.b[k] || (i==raw.b[k] && twoBar26)) && (hi?C[i]<need:C[i]>need))
           {
            raw.c[k]=InOneCandle(raw.b[k],raw.p[k],hi,i)?-2:i;
           }
         else if(hi?L[i]<need:H[i]>need) raw.z[k]=hi?L[i]:H[i];
        }
      // 14.377.22: a later opposite swing AFTER a new origin wick is independent,
      // even when its peak is lower (mirrored higher low). Prefer its formation,
      // but NEVER reset/relax the previous strict-close frontier or publish it early.
      double org=NA_D;int ob=NA_I;
      if(formed)
        {
         int a=idmLast17[d]==NA_I?i-1:idmLast17[d];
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
      bool nextIndependent22=formed && idmPend17[d] && i>idmPB17[d]
         && ob<i && !IsNa(org) && !IsNa(idmOrig17[d])
         //36 User: opposite extrema within THREE symbol trade ticks count as equal.
         // Still require a distinct retest AFTER the previous formation. Never relax
         // strict CLOSE, transfer/reset the frontier, or reuse an old origin.
         && ((hi?org<idmOrig17[d]:org>idmOrig17[d])
             || (IdmSame36(org,idmOrig17[d]) && ob>idmPB17[d]));
      if(formed && (!idmPend17[d] || (hi?price>idmPrice17[d]:price<idmPrice17[d]) || nextIndependent22))
        {
         if(nextIndependent22 && TsLogAllowed(2,527)) PrintFormat("TrueSMC 14.377.22_IDM_NEXT_SWING | tf=%s highSwing=%d oldFormation=%d newFormation=%d newLevel=%.8f priorFrontier=%.8f newOrigin=%.8f rule=LATEST_INDEPENDENT_AFTER_NEW_WICK_KEEP_STRICT_FRONTIER_UNTIL_CLOSE",tfNm,(int)hi,idmPB17[d],i,price,idmNeed17[d],org);
         if(idmPend17[d])
           {
            org=hi?MathMin(org,idmOrig17[d]):MathMax(org,idmOrig17[d]);
            idmNeed17[d]=hi?MathMin(idmNeed17[d],org):MathMax(idmNeed17[d],org);
           }
         else idmNeed17[d]=org;
         idmOrig17[d]=org;idmPend17[d]=true;idmPrice17[d]=price;idmPB17[d]=i;idmLast17[d]=i;
        }
      if(!idmPend17[d] || IsNa(idmNeed17[d])) continue;
      double prior=idmNeed17[d];
      if((i>idmPB17[d] || (i==idmPB17[d] && twoBar26)) && (hi?C[i]<prior:C[i]>prior))
        {
         if(!InOneCandle(idmPB17[d],idmPrice17[d],hi,i))
           {
            full.Push(idmPrice17[d],idmPB17[d],i);full.PushZ(prior);
            if(st.debug && TsLogAllowed(2,520)) PrintFormat("TrueSMC I17_FULL_CLOSE | tf=%s highSwing=%d formation=%d completion=%d level=%.8f previousFrontier=%.8f close=%.8f",tfNm,(int)hi,idmPB17[d],i,idmPrice17[d],prior,C[i]);
           }
         idmPend17[d]=false;
        }
      else if(hi?L[i]<prior:H[i]>prior)
        {
         idmNeed17[d]=hi?L[i]:H[i];
         if(st.debug && TsLogAllowed(2,521)) PrintFormat("TrueSMC I17_WICK_TRANSFER | tf=%s highSwing=%d formation=%d bar=%d oldFrontier=%.8f newFrontier=%.8f close=%.8f",tfNm,(int)hi,idmPB17[d],i,prior,idmNeed17[d],C[i]);
        }
     }
  }
void CTsmcEngine::IdmInitial17(const int i,double &p,int &b)
  {
   p=NA_D;b=NA_I;
   if(idmBorn17==NA_I || idmSeedCap17==NA_I) return;
   bool hi=idmDir17==-1;
   CPool *pl=isMin?(hi?GetPointer(rsh):GetPointer(rsl)):(hi?GetPointer(idmRawH17):GetPointer(idmRawL17));
   for(int k=pl.Size()-1;k>=0;k--)
     {
      int q=pl.b[k];
      if(q<=idmOrg17 || q>idmSeedCap17 || q>idmBorn17 || q<=b || pl.c[k]<q || pl.c[k]>i) continue;
      //28 Native minor/subminor outside receipts may finish on their formation bar:
      // directional body orders HIGH before LOW (bullish mirror LOW before HIGH).
      // This is a completed pool receipt, not a raw uncompleted candle promotion.
      // Major STILL requires strict CLOSE through the retained PREVIOUS frontier z.
      if(pl.c[k]==q && (isMin ? !(hi?C[q]<O[q]:C[q]>O[q])
         : !(hi?(C[q]<O[q] && C[q]<pl.z[k]):(C[q]>O[q] && C[q]>pl.z[k])))) continue;
      if(InOneCandle(q,pl.p[k],hi,i)) continue; // mother-candle exclusion retained, not larger-swing ancestry ban
      p=pl.p[k];b=q;
     }
  }
void CTsmcEngine::IdmBegin17(const int i)
  {
   idmBorn17=i;idmDir17=mTrend;idmOrg17=mTrend==1?mLBar:mHBar;
   idmSeedCap17=NA_I;
   double v;
   if(idmOrg17!=NA_I && idmOrg17>=0 && idmOrg17<=i)
     {if(mTrend==1) HighRange(idmOrg17,i,v,idmSeedCap17);else LowRange(idmOrg17,i,v,idmSeedCap17);}
   IdmInitial17(i,idLvl,idBar);idMode=0;prvIdL=NA_D;prvIdB=NA_I;
   // I18 A NEW structural leg cannot inherit the pending opposite-swing responsibility of an OLD leg.
   // Preserve raw initial/completed receipts and every native Layer1/CH state. Only the new leg's
   // prospective replacement side restarts from its actual structural origin, not from the break candle.
   if(!isMin && (mTrend==1 || mTrend==-1))
     {
      int d18=mTrend==1?1:0; // up-leg seeks LOW IDM swings; down-leg seeks HIGH IDM swings
      bool oldPending18=idmPend17[d18];int oldFormation18=idmPB17[d18];double oldNeed18=idmNeed17[d18];
      idmPend17[d18]=false;idmPrice17[d18]=NA_D;idmNeed17[d18]=NA_D;idmOrig17[d18]=NA_D;idmPB17[d18]=NA_I;
      idmLast17[d18]=(idmOrg17!=NA_I && idmOrg17>=0 && idmOrg17<=i)?idmOrg17:i;
      if(TsLogAllowed(2,524)) PrintFormat("TrueSMC I18_IDM_LEG_CONTEXT | tf=%s direction=%d breakBar=%d origin=%d replacementHighSwing=%d oldPending=%d oldFormation=%d oldBoundary=%.8f newInitial=%.8f initialBar=%d rule=NEW_LEG_REPLACEMENT_FRONTIER_FROM_OWN_ORIGIN_KEEP_INITIAL",tfNm,mTrend,i,idmOrg17,(int)(d18==0),(int)oldPending18,oldFormation18,oldNeed18,idLvl,idBar);
     }
   if(st.debug && TsLogAllowed(2,522)) PrintFormat("TrueSMC I17_IDM_INITIAL | tf=%s minor=%d subminor=%d direction=%d breakBar=%d origin=%d seedCap=%d level=%.8f formation=%d internalLargerSwing=ALLOWED",tfNm,(int)isMin,(int)(isMin && srcP!=NULL && srcP.isMin),mTrend,i,idmOrg17,idmSeedCap17,idLvl,idBar);
  }
void CTsmcEngine::IdmUpdate17(const int i)
  {
   int org=mTrend==1?mLBar:mHBar;
   if(idmBorn17==NA_I || idmDir17!=mTrend || idmOrg17!=org) IdmBegin17(i);
   // Missing initial receipt may arrive late, but its FORMATION must remain in frozen pre-break range.
   if(idMode==0 && (IsNa(idLvl) || idBar==NA_I)) IdmInitial17(i,idLvl,idBar);
   bool hi=mTrend==-1;
   double ex;int cap;
   if(hi) LowRange(org,i,ex,cap);else HighRange(org,i,ex,cap);
   int lo=MathMax(idmBorn17,idBar);
   double best=NA_D;int bb=NA_I;
   // Minor/subminor preserve native wick/pivot completion and existing eligibility rules.
   if(isMin)
     {
      for(int q=cap-1;q>lo && q>=1;q--)
        {
         double v=hi?H[q]:L[q];
         if(!(hi?PivH(q):PivL(q)) || !MinIdmFull355(q,v,hi,i)) continue;
         if(!(g_idmReact && rxLeg) && !IdmRuleOk(hi,q,org,i)) continue;
         best=v;bb=q;break;
        }
     }
   for(int pass=0;pass<(isMin?2:1);pass++)
     {
      CPool *pl=isMin?(hi?(pass==0?GetPointer(sh):GetPointer(rsh)):(pass==0?GetPointer(sl):GetPointer(rsl))):(hi?GetPointer(idmFullH17):GetPointer(idmFullL17));
      for(int k=pl.Size()-1;k>=0;k--)
        {
         int q=pl.b[k];double v=pl.p[k];
         if(q<=lo || q>cap || q<=bb || pl.c[k]<q || pl.c[k]>i) continue;
         //28 Same native ordered completion as initial; keep ALL full/noninternal,
         // own-leg, frozen-break, as-of and eligibility filters below.
         if(pl.c[k]==q && (isMin ? !(hi?C[q]<O[q]:C[q]>O[q])
            : !(hi?(C[q]<O[q] && C[q]<pl.z[k]):(C[q]>O[q] && C[q]>pl.z[k])))) continue;
         //25/26 A completed swing may share the extreme candle: directional body
         // orders HIGH before LOW (up-body mirrors). Normally receipt completes later;
         // major strict-close TWO-candle receipts may complete on their peak candle.
         // No uncompleted/raw same-bar promotion; previous rolling frontier retained.
         if(q==cap && !(hi?C[q]<O[q]:C[q]>O[q])) continue;
         if(q<1 || v!=(hi?H[q]:L[q]) || MinIdmInternal356(q,v,hi,org)) continue;
         if(isMin && (!MinIdmFull355(q,v,hi,i) || (!(g_idmReact && rxLeg) && !IdmRuleOk(hi,q,org,i)))) continue;
         best=v;bb=q;
        }
     }
   if(bb==NA_I) return; // KEEP exact initial/last-valid IDM, never raw post-break substitution or clear
   double old=idLvl;int oldB=idBar;
   prvIdL=idLvl;prvIdB=idBar;idLvl=best;idBar=bb;idMode=1;
   if(hi) LowRange(bb,i,aLvl,aBar);else HighRange(bb,i,aLvl,aBar);
   if(TsLogAllowed(2,523)) PrintFormat("TrueSMC I17_IDM_REPLACE | tf=%s minor=%d subminor=%d bar=%d breakBar=%d old=%.8f oldBar=%d new=%.8f newBar=%d completion=%s rule=POST_BREAK_FULL_NONINTERNAL_ONLY",tfNm,(int)isMin,(int)(isMin && srcP!=NULL && srcP.isMin),i,idmBorn17,old,oldB,idLvl,idBar,isMin?"NATIVE_WICK_OR_PIVOT":"ROLLING_FULL_CLOSE");
  }
