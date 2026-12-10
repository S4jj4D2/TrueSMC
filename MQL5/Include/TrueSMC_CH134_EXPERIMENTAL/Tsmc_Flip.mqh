//342 publish only the current resolvedbar; olderclosedhistory is immutable.
void CTsmcEngine::PoiPublish342(const int i)
  {
   if(i==cur && i>=0 && i<ArraySize(T)) SnapOut(i);
  }
//14.342: structure > touching/nested/overlapping flip; outer same-side flip wins across all chart layers.
//+------------------------------------------------------------------+
//| [11] 2.89 ماژول ۸ — فلیپ زون                                       |
//|      D2S = عرضه‌ای که از تقاضا برگشت (لگ نزولی) — باکس قرمز          |
//|      S2D = تقاضایی که از عرضه برگشت (لگ صعودی) — باکس آبی           |
//+------------------------------------------------------------------+
void CTsmcEngine::FlipClr(const bool keepHistory32)
  {
   if(keepHistory32) HistoryCapture32();
   //31 Explicit analysis/object cleanup owns historical handles too; no account state involved.
   for(int x31=0;x31<ArraySize(fHistR31);x31++)
     {
      if(!keepHistory32 || !HistoryKept24(fHistR31[x31])) ObjectDelete(0,fHistR31[x31]);
      if(!keepHistory32 || !HistoryKept24(fHistT31[x31])) ObjectDelete(0,fHistT31[x31]);
     }
   ArrayResize(fHistR31,0);ArrayResize(fHistT31,0);
   //342 never abandon drawn flip objects when discarding their only tracked identities.
   for(int d=0;d<2;d++)
     {
      if(!keepHistory32 || !HistoryKept24(fBx[d].r)) ObjectDelete(0,fBx[d].r);
      if(!keepHistory32 || !HistoryKept24(fBx[d].t)) ObjectDelete(0,fBx[d].t);
     }
   for(int x=0;x<ArraySize(fxR);x++)
     {
      if(!keepHistory32 || !HistoryKept24(fxR[x])) ObjectDelete(0,fxR[x]);
      if(!keepHistory32 || !HistoryKept24(fxT[x])) ObjectDelete(0,fxT[x]);
     }
   for(int d=0; d<2; d++)
     {
      fBx[d].r=""; fBx[d].t=""; fSt[d]=0; fK[d]=NA_I; fBrk[d]=NA_I; fOrg[d]=NA_I; fTB[d]=NA_I;
      fT[d]=NA_D; fB[d]=NA_D; fExL[d]=NA_D; fPrv[d]=false; fSB[d]=false;
      fLK[d]=NA_I; fLOrg[d]=NA_I; fLT[d]=NA_D; fLB[d]=NA_D;   // 2.96
     }
   ArrayResize(fxR,0); ArrayResize(fxT,0); ArrayResize(fxK,0); ArrayResize(fxE,0); ArrayResize(fxTp,0); ArrayResize(fxBt,0);   // 3.16
   ArrayResize(fxOrg377,0);
   ArrayResize(fxBk,0); ArrayResize(fxD,0); ArrayResize(fxU,0); ArrayResize(fxM,0);   // 3.17
  }
//--- 11.1b (3.16) فلیپی که روی نمودار ثابت می‌ماند → ثبت در فهرست فلیپ‌های ثابت (بررسی با نواحی ساختار در FlipChk)
void CTsmcEngine::FixAdd(const int d,const bool un,CTsmcEngine *M)
  {
   if(fBx[d].r!="" && fK[d]!=NA_I)
     {
      if(ArraySize(fxR)>=30) { Del(fxR[0]);Del(fxT[0]);FixDel(0); }
      int n=ArraySize(fxR);
      ArrayResize(fxR,n+1); ArrayResize(fxT,n+1); ArrayResize(fxK,n+1); ArrayResize(fxE,n+1); ArrayResize(fxTp,n+1); ArrayResize(fxBt,n+1);
      ArrayResize(fxBk,n+1); ArrayResize(fxD,n+1); ArrayResize(fxU,n+1); ArrayResize(fxM,n+1);
      fxR[n]=fBx[d].r; fxT[n]=fBx[d].t; fxK[n]=fK[d]; fxE[n]=fBx[d].b2; fxTp[n]=fT[d]; fxBt[n]=fB[d];
      ArrayResize(fxOrg377,n+1);fxOrg377[n]=fOrg[d];
      fxBk[n]=fBrk[d]; fxD[n]=d; fxU[n]=un; fxM[n]=M;
     }
   fBx[d].r=""; fBx[d].t="";
  }
//--- 3.17 حذف مورد x از فهرست فلیپ‌های ثابت (فقط فهرست؛ شیء نمودار جدا پاک می‌شود)
void CTsmcEngine::FixDel(const int x)
  {
   int n=ArraySize(fxR);
   if(x<0 || x>=n) return;
   for(int k=x; k<n-1; k++)
     {
      fxOrg377[k]=fxOrg377[k+1];
      fxR[k]=fxR[k+1]; fxT[k]=fxT[k+1]; fxK[k]=fxK[k+1]; fxE[k]=fxE[k+1]; fxTp[k]=fxTp[k+1]; fxBt[k]=fxBt[k+1];
      fxBk[k]=fxBk[k+1]; fxD[k]=fxD[k+1]; fxU[k]=fxU[k+1]; fxM[k]=fxM[k+1];
     }
   ArrayResize(fxR,n-1); ArrayResize(fxT,n-1); ArrayResize(fxK,n-1); ArrayResize(fxE,n-1); ArrayResize(fxTp,n-1); ArrayResize(fxBt,n-1);
   ArrayResize(fxOrg377,n-1);
   ArrayResize(fxBk,n-1); ArrayResize(fxD,n-1); ArrayResize(fxU,n-1); ArrayResize(fxM,n-1);
  }
//--- 11.1 لگ سازنده فلیپ d هنوز باز است (همان مبدأ و IDM آن تاچ نشده)
bool CTsmcEngine::FlipOpen(const int d)
  {
   if(d==0) return mTrend==-1 && !mLOn && mHBar==fOrg[d];
   return mTrend==1 && !mHOn && mLBar==fOrg[d];
  }
//31 Retired touched flip history is NOT fxR: fxR participates in admission/source arbitration.
// Keep the already frozen first-touch endpoint; never extend to retirement or republish as tradable.
void CTsmcEngine::FlipArchive31(const int d)
  {
   if(d<0 || d>1) return;
   if(fBx[d].r!="" && fBx[d].r!="~v")
     {
      int n31=ArraySize(fHistR31);
      ArrayResize(fHistR31,n31+1);ArrayResize(fHistT31,n31+1);
      fHistR31[n31]=fBx[d].r;fHistT31[n31]=fBx[d].t;
     }
   fBx[d].r="";fBx[d].t="";
  }
//--- 11.2 Touched: retain DRAWING ONLY; untouched: existing keepDel/delete rule.
void CTsmcEngine::FlipEnd(const int d,const string why)
  {
   if(fSt[d]==0) return;
   bool keepTouched31=(fSt[d]==2);
   if(st.debug) /*P294*/{if(TsLogAllowed(2,152)) PrintFormat("%s[%s] %s کندل %s [%s–%s] %s ← %s",st.tag,Tm(cur),d==0?"D2S":"S2D",fK[d]==NA_I?"-":Tm(fK[d]),
                            DoubleToString(fB[d],_Digits),DoubleToString(fT[d],_Digits),keepTouched31?"پایان اعتبار؛ تاریخچه حفظ شد":"پایان فلیپ",why);}
   if(keepTouched31) FlipArchive31(d);
   else ZoneEnd(fBx[d],d==0?"D2S":"S2D",why);
   fBx[d].r=""; fBx[d].t=""; fSt[d]=0; fPrv[d]=false;
   fLK[d]=NA_I; fLOrg[d]=NA_I;           // 2.96 فلیپ حذف‌شده مبدأ حرکت نیست
  }
//14.342 hard deletion: never keep a faded/tradable loser even with keepDel enabled.
void CTsmcEngine::FlipDrop342(const int d)
  {
   if(d<0 || d>1) return;
   BoxDel(fBx[d]);fSt[d]=0;fPrv[d]=false;fSB[d]=false;
   fK[d]=NA_I;fBrk[d]=NA_I;fOrg[d]=NA_I;fTB[d]=NA_I;
   fT[d]=NA_D;fB[d]=NA_D;fExL[d]=NA_D;
   fLK[d]=NA_I;fLOrg[d]=NA_I;fLT[d]=NA_D;fLB[d]=NA_D;
  }
//14.342 any simultaneous price contact with EX/MPL/DP wins, INCLUDING same-bar discovery.
bool CTsmcEngine::ZoneOver(CTsmcEngine *M,const double t,const double b,const int k,const int at)
  {
   if(M==NULL) return false;
   double eps=_Point*0.5;
   double zt132=NA_D,zb132=NA_D; //132 flip arbitration keeps the v131 contact-inclusive MPL edge (unchanged behavior)
   if(M.ZoneLegacy132(zt132,zb132) && TsPoiMeet342(t,b,k,at,zt132,zb132,M.zBox.b1,M.zBox.b2,eps)) return true;
   if(M.dOn && TsPoiMeet342(t,b,k,at,M.dTop,M.dBot,M.dBox.b1,M.dBox.b2,eps)) return true;
   return false;
  }
//Admission is read-only. Reject against any existing OUTER winner, regardlessofbirthbar/layer.
//Do not delete other sources before BoxNew succeeds. Final all-layer reconciliation follows all Steps.
//57 Keep the first valid OB of the latest CLOSE-completed pullback, not the first of the whole leg.
// An unsuccessful replacement never consumes the newer swing or removes the old source.
bool CTsmcEngine::FlipOneReject377(const int d,const int origin,const int candle,const int swing)
  {
   if(d<0 || d>1 || origin<0 || candle<0 || swing<origin) return true;
   return flipOneOrg377[d]==origin && (candle<=flipOneK377[d] || swing<=flipOneSwing57[d]);
  }
void CTsmcEngine::FlipOneCommit377(const int d,const int origin,const int candle,const int swing)
  {
   if(FlipOneReject377(d,origin,candle,swing)) return;
   if(fSt[d]==1 && fOrg[d]==origin && fK[d]<candle)
     {FlipMarkRetired57(fK[d],d);FlipDrop342(d);}
   // Touched history is never removed by replacement.
   for(int x=ArraySize(fxR)-1;x>=0;x--)
      if(fxU[x] && fxD[x]==d && fxOrg377[x]==origin && fxK[x]<candle)
        {FlipMarkRetired57(fxK[x],d);Del(fxR[x]);Del(fxT[x]);FixDel(x);}
   flipOneOrg377[d]=origin;flipOneK377[d]=candle;flipOneSwing57[d]=swing;
  }
bool CTsmcEngine::FlipDup(const double t,const double b,const int k,const int direction)
  {
   CTsmcEngine *peers[3];bool any=false;int me=0;
   for(int q=0;q<3;q++) { peers[q]=fPeer[q];if(peers[q]!=NULL) any=true;if(peers[q]==GetPointer(this)) me=q; }
   if(!any) peers[0]=GetPointer(this);
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *M=peers[q];if(M==NULL) continue;
      if(ZoneOver(M,t,b,k,cur)) return true;
      for(int d=0;d<2;d++)
        {
         if(M.fSt[d]!=1 || !TsPoiMeet342(t,b,k,cur,M.fT[d],M.fB[d],M.fBx[d].b1,M.fBx[d].b2,_Point*0.5)) continue;
         if(direction==d && M.fSt[d]==1 && k>M.fK[d] && FlipSameLeg57(M,d,M.fOrg[d])) continue; //57 candidate replaces older untouched same-leg source
         if(!TsFlipWins342(direction,t,b,k,me,d,M.fT[d],M.fB[d],M.fK[d],q,C[cur],_Point*0.5)) return true;
        }
      for(int x=0;x<ArraySize(M.fxR);x++)
        {
         if(!M.fxU[x] || !TsPoiMeet342(t,b,k,cur,M.fxTp[x],M.fxBt[x],M.fxK[x],M.fxE[x],_Point*0.5)) continue;
         if(direction==M.fxD[x] && M.fxU[x] && k>M.fxK[x] && FlipSameLeg57(M,direction,M.fxOrg377[x])) continue;
         if(!TsFlipWins342(direction,t,b,k,me,M.fxD[x],M.fxTp[x],M.fxBt[x],M.fxK[x],q,C[cur],_Point*0.5)) return true;
        }
     }
   return false;
  }
//14.342 chart-wide: maintain fixed lifecycle, structurefirst, then greedyouterflip arbitration.
//Handles active-active,active-fixed,fixed-fixed across major/minor/subminor, not onlysamecandles.
void CTsmcEngine::FlipChk()
  {
   if(cur<0 || cur>=ArraySize(C)) return;
   CTsmcEngine *peers[3];bool any=false;
   for(int q=0;q<3;q++) { peers[q]=fPeer[q];if(peers[q]!=NULL) any=true; }
   if(!any) peers[0]=GetPointer(this);
   //Preserve the existing fixed-source lifecycle; conflict deletion itself is always hard.
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *M=peers[q];if(M==NULL) continue;
      for(int x=ArraySize(M.fxR)-1;x>=0;x--)
        {
         bool gone=M.draw && ObjectFind(0,M.fxR[x])<0,hit=false;
         if(!gone && M.fxU[x])
           {
            bool bear=M.fxD[x]==0;
            bool touch=bear?H[cur]>=M.fxBt[x]:L[cur]<=M.fxTp[x];
            CTsmcEngine *P=M.fxM[x];
            if(!touch && P!=NULL && P.mTrend==(bear?-1:1) && (bear?!P.mLOn:!P.mHOn) && P.idBar!=NA_I && P.idBar>M.fxBk[x]) hit=true;
            if(!hit && cur>M.fxE[x])
              {
               if(M.draw) { ObjectMove(0,M.fxR[x],1,T[cur],M.fxBt[x]);ObjectMove(0,M.fxT[x],0,T[(int)MathRound((M.fxK[x]+cur)/2.0)],(M.fxTp[x]+M.fxBt[x])/2.0); }
               M.fxE[x]=cur;
              }
            if(touch) M.fxU[x]=false;
           }
         for(int r=0;r<3 && M.fxU[x] && !gone && !hit;r++) if(ZoneOver(peers[r],M.fxTp[x],M.fxBt[x],M.fxK[x],M.fxE[x])) hit=true;
         if(hit) { M.Del(M.fxR[x]);M.Del(M.fxT[x]); }
         if(hit || gone) M.FixDel(x);
        }
      for(int d=0;d<2;d++)
        {
         if(M.fSt[d]!=1) continue;
         for(int r=0;r<3;r++)
            if(ZoneOver(peers[r],M.fT[d],M.fB[d],M.fBx[d].b1,M.fBx[d].b2)) { M.FlipDrop342(d);break; }
        }
     }
   //At most 3*(2active+30fixed)=96 candidates. Never depend on chart object enumeration order.
   int owner[96],slot[96],dir[96],left[96],right[96],key[96];double top[96],bot[96];bool fixed[96],keep[96],seen[96];int n=0;
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *M=peers[q];if(M==NULL) continue;
      for(int d=0;d<2;d++) if(M.fSt[d]==1)
        {
         owner[n]=q;slot[n]=d;dir[n]=d;left[n]=M.fBx[d].b1;right[n]=M.fBx[d].b2;key[n]=M.fK[d];top[n]=M.fT[d];bot[n]=M.fB[d];fixed[n]=false;keep[n]=true;seen[n]=false;n++;
        }
      for(int x=0;x<ArraySize(M.fxR) && n<96;x++)
        {
         if(!M.fxU[x]) continue; //59 touched history is not price-arbitration inventory
         owner[n]=q;slot[n]=x;dir[n]=M.fxD[x];left[n]=M.fxK[x];right[n]=M.fxE[x];key[n]=M.fxK[x];top[n]=M.fxTp[x];bot[n]=M.fxBt[x];fixed[n]=true;keep[n]=true;seen[n]=false;n++;
        }
     }
   for(int pass=0;pass<n;pass++)
     {
      int best=-1;
      for(int x=0;x<n;x++) if(keep[x] && !seen[x])
         if(best<0 || TsFlipWins342(dir[x],top[x],bot[x],key[x],owner[x],dir[best],top[best],bot[best],key[best],owner[best],C[cur],_Point*0.5)) best=x;
      if(best<0) break;
      seen[best]=true;
      for(int x=0;x<n;x++) if(keep[x] && !seen[x] && TsPoiMeet342(top[best],bot[best],left[best],right[best],top[x],bot[x],left[x],right[x],_Point*0.5))
        {
         //57 An older untouched same-leg box cannot veto its newer candidate.
         // Do not delete either yet: an unrelated final winner may still reject the candidate.
         CTsmcEngine *old=peers[owner[best]],*next=peers[owner[x]];
         bool untouched=fixed[best]?old.fxU[slot[best]]:old.fSt[slot[best]]==1;
         int oldOrigin=fixed[best]?old.fxOrg377[slot[best]]:old.fOrg[slot[best]];
         if(untouched && dir[best]==dir[x] && key[x]>key[best] && next.FlipSameLeg57(old,dir[x],oldOrigin)) continue;
         keep[x]=false;
        }
     }
   //57 Tombstone exact untouched same-leg losers BEFORE any fixed-list index shifts.
   for(int x=0;x<n;x++) if(!keep[x])
     {
      CTsmcEngine *loser=peers[owner[x]];
      bool untouched=fixed[x]?loser.fxU[slot[x]]:loser.fSt[slot[x]]==1;
      int origin=fixed[x]?loser.fxOrg377[slot[x]]:loser.fOrg[slot[x]];
      if(!untouched) continue;
      for(int r=0;r<n;r++) if(keep[r] && dir[r]==dir[x] && key[r]>key[x])
        {
         CTsmcEngine *replacement=peers[owner[r]];
         if(replacement.FlipSameLeg57(loser,dir[x],origin)) {loser.FlipMarkRetired57(key[x],dir[x]);break;}
        }
     }
   //Delete backwards so fixed-listindices stayvalid. Active losers disappear from state and drawing.
   for(int x=n-1;x>=0;x--) if(!keep[x])
     {
      CTsmcEngine *M=peers[owner[x]];
      if(fixed[x]) { M.Del(M.fxR[slot[x]]);M.Del(M.fxT[slot[x]]);M.FixDel(slot[x]); }
      else M.FlipDrop342(slot[x]);
     }
   FlipLegResolve57(); //57 final surviving replacements only, BEFORE snapshots/receipts
  }

//--- 11.0 هر کندل (بعد از Layer2 و Layer3 همین کندل)
void CTsmcEngine::Flip(const int i)
  {
   if((!draw && !g_FlipTrig) || !st.showFlip || i<1) return; //59 two-candle/ordered completion is valid without a 3-bar-break requirement
   //--- 11.3 فلیپ‌های فعال: بازبینی موقت (FVG) | تاچ | واکنش | پایان لگ
   for(int d=0; d<2; d++)
     {
      if(fSt[d]==0 || i<=fBrk[d]) continue;
      bool bear=(d==0);
      if(fPrv[d])
        {
         fPrv[d]=false;
         double sf[]; BuildSuf(fK[d],i,bear,sf);
         if(ObJ(fK[d],i,bear,sf,fK[d])==NA_I)
           {
            if(st.debug) /*P294*/{if(TsLogAllowed(2,160)) PrintFormat("%s[%s] %s کندل %s اوردربلاک نشد ← %s",st.tag,Tm(i),bear?"D2S":"S2D",Tm(fK[d]),ObWhy(fK[d],i,bear,NA_D,NA_I));}
            BoxDel(fBx[d]); fSt[d]=0;
            continue;
           }
        }
      bool open=FlipOpen(d);
      //64 A later native IDM replacement must not leave an untouched IDM-first FLIP live.
      if(fSt[d]==1 && open && !IsNa(idLvl) && !(bear?fB[d]<idLvl:fT[d]>idLvl))
        {FlipMarkRetired57(fK[d],d);FlipDrop342(d);continue;}
      if(fSt[d]==1)
        {
         bool tch=bear?H[i]>=fB[d]:L[i]<=fT[d];
         if(tch) BoxSetRight(fBx[d],i);
         if(tch)
           {
            fSt[d]=2; fTB[d]=i; fExL[d]=exLvl;
            if(st.debug) /*P294*/{if(TsLogAllowed(2,161)) PrintFormat("%s[%s] %s [%s–%s] تاچ شد → باکس ثابت | منتظر واکنش (اکستریم لگ %s)",st.tag,Tm(i),bear?"D2S":"S2D",
                                     DoubleToString(fB[d],_Digits),DoubleToString(fT[d],_Digits),DoubleToString(exLvl,_Digits));}
           }
         else BoxSetRight(fBx[d],i);
         if(!open)
           {
            if(fSt[d]==1) {FlipMarkRetired57(fK[d],d);FlipDrop342(d);}
            else FlipEnd(d,"59 پایان لگ؛ تاریخچه اولین تاچ محفوظ");
            continue;
           }
        }
      else
        {
         //--- ⑤ تاچ‌شده: قبل از اکستریم تازه لگ، لگ تمام شد (قیمت بی‌واکنش به IDM رسید) → حذف
         if(!open) { FlipEnd(d,"بدون واکنش تا IDM"); continue; }
         if(bear?L[i]<fExL[d]:H[i]>fExL[d])
           {
            if(st.debug) /*P294*/{if(TsLogAllowed(2,162)) PrintFormat("%s[%s] %s [%s–%s] واکنش داد (اکستریم تازه لگ) → ثابت می‌ماند",st.tag,Tm(i),bear?"D2S":"S2D",
                                     DoubleToString(fB[d],_Digits),DoubleToString(fT[d],_Digits));}
            FlipArchive31(d); fSt[d]=0; //59 touched drawing-only history, never an overlap loser
           }
        }
     }
   //59 Completion IS the formation event: no later BOS/CH/second swing-break prerequisite.
   int fd=-1,org=NA_I;
   if(mTrend==-1 && !mLOn && mHBar!=NA_I) {fd=0;org=mHBar;}
   else if(mTrend==1 && !mHOn && mLBar!=NA_I) {fd=1;org=mLBar;}
   if(fd<0 || org<0 || i-1<org) return;
   bool nb=fd==0;
   int s0=FlipSwing57(fd,org,i);
   int completed59=FlipCompleted58(fd,s0,i);
   if(s0==NA_I || completed59!=i)
     {
      //60 Bounded heartbeat distinguishes a missing receipt from later admission/drawing rejection.
      if(i%256==0 && TsLogAllowed(2)) PrintFormat("TrueSMC FLIP60_WAIT | tf=%s layer=%d dir=%d at=%d origin=%d lastSwing=%d completed=%d pending=%d frontier=%.8f close=%.8f reason=NO_CURRENT_FULL_CLOSE_RECEIPT",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,fd==0?-1:1,i,org,s0,completed59,(int)flipPend58[fd],flipNeed58[fd],C[i]);
      return; // only THIS closed-bar completion; no future/old-receipt borrowing
     }
   int m=ObLeftMother354(i),j=i; //71 effective preceding mother; never an internal source
   if(m==NA_I || m<org || m>=i) return; // mother must belong to THIS native leg
   //71 ObJ below validates mother's OWN body exit; all later source/IDM guards remain.
   double sf[];BuildSuf(m,i,nb,sf);
   if(ObJ(m,i,nb,sf,m,false,false)!=i)
     {
      if(TsLogAllowed(2)) PrintFormat("TrueSMC FLIP60_REJECT | tf=%s layer=%d dir=%d swing=%I64d completion=%I64d candidate=%I64d reason=PRE_COMPLETION_CANDLE_NO_BODY_EXIT",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,fd==0?-1:1,(long)T[s0],(long)T[i],(long)T[m]);
      return;
     }
   bool sBrk=(nb?(evBearBOS || evBearCH):(evBullBOS || evBullCH)) && !IsNa(brkLv) && (nb?C[i]<brkLv:C[i]>brkLv);
   double zt,zb;ObZone(m,j,nb,zt,zb); // existing IFC wick geometry; never changes candidate identity
   //64 IDM is optional. When present, the near FLIP edge must be reached FIRST.
   if(!IsNa(idLvl) && !(nb?zb<idLvl:zt>idLvl))
     {
      if(TsLogAllowed(2)) PrintFormat("TrueSMC FLIP64_REJECT | tf=%s dir=%d candidate=%I64d reason=IDM_REACHED_BEFORE_FLIP",tfNm,nb?-1:1,(long)T[m]);
      return;
     }
   if(FlipIsRetired57(T[m],fd) || FlipOneReject377(fd,org,m,s0))
     {
      if(TsLogAllowed(2)) PrintFormat("TrueSMC FLIP60_REJECT | tf=%s layer=%d dir=%d candidate=%I64d completion=%I64d reason=RETIRED_OR_SAME_SWING_IDENTITY",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,fd==0?-1:1,(long)T[m],(long)T[i]);
      return;
     }
   if(FlipDup(zt,zb,m,fd))
     {
      if(TsLogAllowed(2,167)) PrintFormat("TrueSMC FLIP60_REJECT | tf=%s layer=%d dir=%d candidate=%I64d completion=%I64d reason=EXISTING_STRUCTURE_OR_INDEPENDENT_SOURCE_CONFLICT",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,fd==0?-1:1,(long)T[m],(long)T[i]);
      return;
     }
   TBox nextFlip377;
   BoxNew(nextFlip377,m,zt,i,zb,nb?st.fD2S:st.fS2D,nb?"D2S":"S2D");
   if(nextFlip377.r=="" && !draw && g_FlipTrig) nextFlip377.r="~v";
   if(nextFlip377.r=="")
     {
      if(TsLogAllowed(1)) PrintFormat("TrueSMC FLIP60_REJECT | tf=%s layer=%d dir=%d candidate=%I64d completion=%I64d reason=BOX_CREATION_FAILED",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,fd==0?-1:1,(long)T[m],(long)T[i]);
      return; // failed admission must not consume the leg or delete its old flip
     }
   FlipOneCommit377(fd,org,m,s0);
   // Different native legs retain baseline377 replacement/history lifecycle.
   if(fSt[fd]==1) FlipEnd(fd,"فلیپ تازه");
   else if(fSt[fd]==2) { FlipArchive31(fd); fSt[fd]=0; } //59 preserve touched even without confirmation
   fBx[fd]=nextFlip377;
   fSB[fd]=sBrk; fSt[fd]=1; fK[fd]=m; fBrk[fd]=i; fOrg[fd]=org; fT[fd]=zt; fB[fd]=zb; fTB[fd]=NA_I; fExL[fd]=NA_D; fPrv[fd]=false;   // 2.95 قطعی
   fLK[fd]=m; fLOrg[fd]=org; fLT[fd]=zt; fLB[fd]=zb;   // 2.96
   if(TsLogAllowed(2)) PrintFormat("TrueSMC FLIP60_ADMIT | tf=%s layer=%d dir=%d born=%I64d closedBar=%I64d nativeOrigin=%I64d swing=%I64d swingCompleted=%I64d top=%.8f bot=%.8f confirmation=SWING_CLOSE_COMPLETION candidate=EFFECTIVE_PREVIOUS_MOTHER71",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,fd==0?-1:1,(long)T[m],(long)T[i],(long)T[org],(long)T[s0],(long)T[completed59],zt,zb);

  }
//--- 11.6 (2.90) سوینگ همان لگ (2.97: کندل سوینگ > org) که Close کندل e شکست و قبلاً با Close شکسته نشده بود
int CTsmcEngine::FlipBrk(const int e,const bool bear,const int org)
  {
   if(e<3) return NA_I;
   CPool *pl=bear?GetPointer(flipL57):GetPointer(flipH57);
   int best=NA_I;
   for(int k=pl.Size()-1;k>=0;k--)
     {
      int b=pl.b[k];
      if(b<=org || b>=e || e-1-b>500 || k>=ArraySize(pl.c) || pl.c[k]<b || pl.c[k]>e-1) continue;
      double p=pl.p[k];if(bear?C[e]>=p:C[e]<=p) continue;
      bool previouslyBroken=false;
      for(int j=b+1;j<e;j++) if(bear?C[j]<p:C[j]>p) {previouslyBroken=true;break;}
      if(!previouslyBroken && b>best) best=b;
     }
   return best;
  }
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| [12] 2.93 عیب‌یابی بازه زمانی — یک خط برای هر کندل و هر موتور نمودار |
//+------------------------------------------------------------------+
void CTsmcEngine::Diag(const int i)
  {
   // S11_DBG1 read-only diagnostics; NO swing/IDM/CH/trade-state assignments.
   if(TsLogAllowed(2,170))
     {
      PrintFormat("TrueSMC S11DBG_STATE | tf=%s minor=%d subminor=%d bar=%d openTime=%I64d O=%.8f H=%.8f L=%.8f C=%.8f trend=%d originH=%d originL=%d idMode=%d IDM=%.8f idBar=%d ex=%.8f exBar=%d anchor=%.8f anchorBar=%d",tfNm,(int)isMin,(int)(isMin && srcP!=NULL && srcP.isMin),i,(long)T[i],O[i],H[i],L[i],C[i],mTrend,mHBar,mLBar,idMode,idLvl,idBar,exLvl,exBar,aLvl,aBar);
      PrintFormat("TrueSMC S11DBG_PENDING | tf=%s minor=%d subminor=%d bar=%d SH=%d top=%.8f topBar=%d localBaseLow=%.8f originLow=%.8f SL=%d bottom=%.8f bottomBar=%d localBaseHigh=%.8f originHigh=%.8f",tfNm,(int)isMin,(int)(isMin && srcP!=NULL && srcP.isMin),i,(int)pSH,pSHtop,pSHbar,pSHbase,pSHorig,(int)pSL,pSLbot,pSLbar,pSLbase,pSLorig);
      for(int dDbg1=0;dDbg1<4;dDbg1++)
        {
         CPool *pDbg1=(dDbg1==0)?GetPointer(sh):((dDbg1==1)?GetPointer(sl):((dDbg1==2)?GetPointer(rsh):GetPointer(rsl)));
         int kDbg1=pDbg1.Size()-1;
         if(kDbg1>=0) PrintFormat("TrueSMC S11DBG_POOL_TAIL | tf=%s minor=%d subminor=%d bar=%d pool=%s lastIndex=%d price=%.8f formationBar=%d completionBar=%d",tfNm,(int)isMin,(int)(isMin && srcP!=NULL && srcP.isMin),i,dDbg1==0?"SH":(dDbg1==1?"SL":(dDbg1==2?"RAW_SH":"RAW_SL")),kDbg1,pDbg1.p[kDbg1],pDbg1.b[kDbg1],pDbg1.c[kDbg1]);
        }
     }
   string nm=!isMin?"ماژور":((srcP!=NULL && srcP.isMin)?"ساب‌مینور":"مینور");
   string sIdm=IsNa(idLvl)?"-":DoubleToString(idLvl,_Digits)+(idBar==NA_I?"":"@"+Tm(idBar));
   string sEx=IsNa(exLvl)?"-":DoubleToString(exLvl,_Digits)+(exBar==NA_I?"":"@"+Tm(exBar));
   string sZ=zOn?StringFormat("%s [%s–%s]%s%s%s",zTyp==1?"EX":"MPL",DoubleToString(zBot,_Digits),DoubleToString(zTop,_Digits),
                              zTch?" تاچ":"",zFix?" ثابت":"",zProv?" موقت":""):"ندارد";
   string why=(zDir!=0 && zXB!=NA_I && zXB<i)?ObWhy(zXB,i,zDir==-1,idLvl,idBar):"-";
   string sF="";
   for(int d=0; d<2; d++)
      sF+=StringFormat(" %s=%s",d==0?"D2S":"S2D",fSt[d]==0?"-":StringFormat("%d[%s–%s]@%s",fSt[d],DoubleToString(fB[d],_Digits),DoubleToString(fT[d],_Digits),Tm(fK[d])));
   sF+=StringFormat(" ثابت=%d",ArraySize(fxR));   // 3.19
   int bd=FlipBrk(i,true,(mTrend==-1)?mHBar:-1), bu=FlipBrk(i,false,(mTrend==1)?mLBar:-1);
   /*P294*/{if(TsLogAllowed(2,169)) PrintFormat("[DIAG %s][%s] روند=%d سقف‌تأیید=%d کف‌تأیید=%d | IDM=%s | اکستریم=%s | ناحیه=%s جستجو=%d (کندل %s: %s) | DP=%s |%s | شکست Close: کف=%s سقف=%s | BOS/CH=%d%d%d%d brkLv=%s",
               nm,Tm(i),mTrend,mHOn,mLOn,sIdm,sEx,sZ,zSrch,zXB==NA_I?"-":Tm(zXB),why,
               dOn?DoubleToString(dBot,_Digits)+"–"+DoubleToString(dTop,_Digits):"-",sF,
               bd==NA_I?"-":DoubleToString(L[bd],_Digits)+"@"+Tm(bd),bu==NA_I?"-":DoubleToString(H[bu],_Digits)+"@"+Tm(bu),
               evBullBOS,evBullCH,evBearBOS,evBearCH,IsNa(brkLv)?"-":DoubleToString(brkLv,_Digits));}
  }
//+------------------------------------------------------------------+

//--- 11.9 (2.98) پیوت فلیپ مینور/ساب‌مینور: پیوت کامل (2.45/2.52) یا سوینگ سه‌کندلی با کندل راست بیرونی
bool CTsmcEngine::FlipPiv(const int b,const bool hi)
  {
   if(Piv(b,hi)) return true;
   int n=ArraySize(H);
   if(b<1 || b>=n || b+1>cur || !PivLeft(b,hi)) return false;
   int r=b+1;
   while(r<=cur && r<n && H[r]<=H[b] && L[r]>=L[b]) r++;
   if(r>cur || r>=n) return false;
   if(hi) return L[r]<L[b] && H[r]>H[b] && C[r]>=O[r] && C[r]<=H[b];
   return H[r]>H[b] && L[r]<L[b] && C[r]<=O[r] && C[r]>=L[b];
  }
//+------------------------------------------------------------------+

//365 public bridge for confirmed independent SCOB; geometry/causality checked by caller.
void CTsmcEngine::ScobRetireFlip365(const int d) { FlipDrop342(d); }
