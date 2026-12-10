//+------------------------------------------------------------------+
//| Tsmc_Mtf.mqh — بخشی از TrueSMC_Engine.mqh (v3.18)
//| Copyright © S4jj4D_Finance
//| ارتباط تایم‌فریم‌ها: Snap، ماشه HTF، نقدینگی مصرف‌شده، سوینگ داخلی
//| مستقل کامپایل نمی‌شود: فقط از طریق TrueSMC_Engine.mqh (#include)
//| 3.18: برچسب ماشه HTF = تایم‌فریم + نام کامل سطح/ناحیه + منبع (.i/.ii) + قیمت دقیق
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| [9] ماژول ۴ — ارتباط تایم‌فریم‌ها (ماشه HTF → CH در این تایم‌فریم) |
//+------------------------------------------------------------------+
//--- [9.0] خروجی این کندل برای تایم‌فریم پایین‌تر
void CTsmcEngine::SnapOut(const int i)
  {
   if(ArraySize(snap)<i+1) ArrayResize(snap,i+1,1000);
   bool rLeg=(mTrend==1)?!mHOn:(mTrend==-1)?!mLOn:false;
   //--- ۴.۸ IDM تاچ‌شده فقط تا اولین Close آن‌سوی سطح معتبر است
   if(IsNa(idDoneLvl) || IsNa(idDP) || idDoneLvl!=idDP) { idDP=idDoneLvl; idDead=false; }
   if(!IsNa(idDoneLvl) && ((mTrend==1)?C[i]<idDoneLvl:(mTrend==-1)?C[i]>idDoneLvl:true)) idDead=true;
   snap[i].cut9=tradeCut9;
   snap[i].trend=mTrend;
   snap[i].hH=mH;  snap[i].hHOn=mHOn && mTrend==-1;
   snap[i].hL=mL;  snap[i].hLOn=mLOn && mTrend==1;
   snap[i].idm =rLeg?idLvl:NA_D;
   snap[i].idmD=idDead?NA_D:idDoneLvl;
   //--- 2.19 ناحیه‌ای که همین کندل تاچ شد هم دیده می‌شود (مینور همان کندل بعد از ماژور اجرا می‌شود)
   snap[i].eOn=eOn && (!eTch || eTB==i) && !zSrch;  snap[i].e=eLvl;
   snap[i].zOn=zOn && (!zTch || zTB==i) && !zSrch;  snap[i].zT=zTop; snap[i].zB=zBot; snap[i].zTy=zTyp;
   snap[i].dOn=dOn && (!dTch || dTB==i) && !zSrch;  snap[i].dT=dTop; snap[i].dB=dBot;
   //358 Preserve independent POI validity, WITHOUT changing legacy HTF freshness.
   snap[i].zLive358=zOn && !zSrch; snap[i].dLive358=dOn && !zSrch;
   snap[i].zBorn358=zBorn; snap[i].dBorn358=dBorn;
   snap[i].c=C[i]; snap[i].tm=T[i]; snap[i].tClose=CloseTime(i);
   //--- 14.22 فلیپ (D2S/S2D): فعال تاچ‌نشده، یا همین کندل تاچ شده
   snap[i].fOn0=((fSt[0]==1) || (fSt[0]==2 && fTB[0]==i)) && !noFlipTrade && (!g_FlipNeedBrk || fSB[0]);  snap[i].fT0=fT[0]; snap[i].fB0=fB[0];
   snap[i].fOn1=((fSt[1]==1) || (fSt[1]==2 && fTB[1]==i)) && !noFlipTrade && (!g_FlipNeedBrk || fSB[1]);  snap[i].fT1=fT[1]; snap[i].fB1=fB[1];
   snap[i].arm=isMin && tDir!=0;         // 2.74
   snap[i].zA=zOn && zSrch && IsNa(idLvl) && (!zTch || zTB==i);   // 2.99
  }
//--- آخرین کندل بسته‌شده منبع تا زمان بسته شدن کندل i (بدون نگاه به آینده)
bool CTsmcEngine::SrcSnap(CTsmcEngine *src,int &k,const int i,TSnap &o)
  {
   if(src==NULL) return false;
   int n=ArraySize(src.snap);
   datetime tc=CloseTime(i);
   while(k+1<n && src.snap[k+1].tClose<=tc) k++;
   if(k<0) return false;
   o=src.snap[k];
   return true;
  }
bool CTsmcEngine::XCross(double lv,bool isB)
  {
   if(IsNa(lv) || cur<1) return false;
   return isB?(H[cur]>=lv && H[cur-1]<lv):(L[cur]<=lv && L[cur-1]>lv);
  }
// ۴.۱۰ گرب: قیمت آن‌سوی سطح | سطحی که CH داده فقط با اکستریم تازه | Failed (usedX=na) هرگز
bool CTsmcEngine::GrabLq(double lv,bool isBear,double uL,double uX)
  {
   if(IsNa(lv)) return false;
   bool beyond=isBear?H[cur]>=lv:L[cur]<=lv;
   bool used=!IsNa(uL) && uL==lv;
   if(!isMin) return isBear?H[cur]>lv:L[cur]<lv; //47 repeated strict sweeps for trade-trigger major; structural child rule unchanged
   return beyond && (!used || (!IsNa(uX) && (isBear?H[cur]>uX:L[cur]<uX)));
  }
//81 Observe monthly ZONES across major/minor/subminor before ANY alternate trigger branch.
// The latch belongs to the target engine, not SaveT/LoadT branch state. Only closed snapshots.
void CTsmcEngine::ObserveMonthly81(const int i)
  {
   if(isMin || tf!=PERIOD_D1 || monthlySeen81 || i<0 || i>cur) return;
   CTsmcEngine *sources81[3];sources81[0]=srcP;sources81[1]=srcPm;sources81[2]=srcPs;
   datetime at81=CloseTime(i);
   for(int a81=0;a81<3;a81++)
     {
      CTsmcEngine *s81=sources81[a81];
      if(s81==NULL || s81.tf!=PERIOD_MN1) continue;
      int lo81=0,hi81=ArraySize(s81.snap)-1,k81=-1;
      while(lo81<=hi81)
        {
         int mid81=lo81+(hi81-lo81)/2;
         if(s81.snap[mid81].tClose<=at81) {k81=mid81;lo81=mid81+1;}
         else hi81=mid81-1;
        }
      if(k81<0) continue;
      TSnap z81=s81.snap[k81];
      bool touch81=(z81.zOn && H[i]>=z81.zB && L[i]<=z81.zT)
                  || (z81.dOn && H[i]>=z81.dB && L[i]<=z81.dT)
                  || (z81.fOn0 && H[i]>=z81.fB0 && L[i]<=z81.fT0)
                  || (z81.fOn1 && H[i]>=z81.fB1 && L[i]<=z81.fT1);
      if(touch81) {monthlySeen81=true;return;}
     }
  }
//81 Major bearish triggered CH: the LAST two confirmed, non-internal highs, not an
// older convenient pair. The armed extreme must be the latest high; strict HH only.
// The CH floor is a non-internal low pivot STRICTLY between those two highs.
// No change to ordinary structural CH, bullish triggers, Ch.i or Ch.ii.
//82 Strict mirror rule: last TWO causal non-internal highs (bear) or lows (bull).
//83 Strict HH/LL pair belongs to the CURRENT ARMED EXTREME, not the latest
// small pullback pivot at the eventual break. New actual extremes update tXB in
// native TriggerCore; later higher lows/lower highs must not erase this receipt.
//85 Major triggered CH: strict HH/LL at armed extreme, but CH level is the
// NEAREST chronological completed native RAW swing before that extreme.
// Raw receipts include two-candle/outside and multi-candle completions and may
// lie inside a larger SWING. Never confuse that with an active mother CANDLE.
// Native receipt completion/inside71 and original close/wick CH gates remain.
bool CTsmcEngine::MajorPivot82(const int i,int &bar82,double &price82)
  {
   bar82=NA_I;price82=NA_D;
   if(isMin || (tDir!=-1 && tDir!=1) || tXB<1 || tXB>=i || i>cur) return false;
   bool bear82=tDir==-1;
   CPool *same85=bear82?GetPointer(idmRawH17):GetPointer(idmRawL17);
   int first85=NA_I;double prior85=NA_D,armed85=NA_D;
   for(int k85=same85.Size()-1;k85>=0;k85--)
     {
      int b85=same85.b[k85],c85=same85.c[k85];double p85=same85.p[k85];
      if(b85<1 || b85>tXB || c85<b85 || c85>i || IsNa(p85) || !MathIsValidNumber(p85)) continue;
      if(InOneCandle(b85,p85,bear82,b85)) continue;
      if(b85==tXB) armed85=p85;
      else if(first85==NA_I || b85>first85) {first85=b85;prior85=p85;}
     }
   if(IsNa(armed85) || first85==NA_I) return false;
   if(bear82?!(armed85>prior85):!(armed85<prior85)) return false;
   CPool *opposite85=bear82?GetPointer(idmRawL17):GetPointer(idmRawH17);
   for(int k85=opposite85.Size()-1;k85>=0;k85--)
     {
      int b85=opposite85.b[k85],c85=opposite85.c[k85];double p85=opposite85.p[k85];
      if(b85<=first85 || b85>=tXB || IsNa(p85) || !MathIsValidNumber(p85)) continue;
      //91 The opposite swing between the prior and the armed extreme is confirmed by the armed
      // extreme itself (strict HH/LL above). It needs NO separate strict-close completion; it only must
      // still be the unexceeded peak/trough up to the armed extreme (an extension AFTER it is the
      // break attempt, handled by the wick/close gate). Gold D1 2026-11-25..12-03: high 3689.55.
      bool held91=c85>=b85 && c85<=i;
      for(int q91=b85+1;!held91 && q91<=tXB;q91++)
        {
         if(bear82?L[q91]<p85:H[q91]>p85) break;
         if(q91==tXB) held91=true;
        }
      if(!held91) continue;
      if(InOneCandle(b85,p85,!bear82,b85)) continue;
      // tFull does NOT ban a valid swing merely because it is within a larger
      // swing. Select by formation TIME, never by highest/lowest price ranking.
      if(bar82==NA_I || b85>bar82) {bar82=b85;price82=p85;}
     }
   return bar82!=NA_I;
  }
//82 One projected active arm per native major/.i/.ii branch, as before. Park ONLY
// resolved/unarmed source state when switching TF, preserving POI one-use memory.
// The public three TTrg views remain the ones all existing TC2/entry consumers read.
void CTsmcEngine::ProjectSource82(const bool secondary)
  {
   int route82=trgSfx==".i"?1:(trgSfx==".ii"?2:0);
   if(secondary82[route82]==secondary) return;
   TTrg old82;SaveT(old82);LoadT(parked82[route82]);parked82[route82]=old82;
   secondary82[route82]=secondary;
  }
void CTsmcEngine::ClearSourceArms82()
  {
   for(int r82=0;r82<3;r82++) {parked82[r82].tDir=0;parked82[r82].proof9=false;bk101On[r82]=false;} //101 a triggered CH ends every parked fallback
  }
//101 POI (EX/MPL/DP/FLIP) contact of a source that is NOT the owner of the armed trigger. Same tests and order as the
// native zone arming in TriggerCore / MajorContact82 (against this major trend, unused in that source projection).
bool CTsmcEngine::ZoneContact101(const int i,TSnap &h,const bool secondary,string &kind,double &top,double &bot)
  {
   kind="";top=NA_D;bot=NA_D;
   if((h.trend!=1 && h.trend!=-1) || mTrend==h.trend) return false;
   int r=trgSfx==".i"?1:(trgSfx==".ii"?2:0);
   bool pj=secondary82[r]==secondary;
   double uz=pj?usedZ:parked82[r].usedZ,ud=pj?usedD:parked82[r].usedD,uf=pj?usedF:parked82[r].usedF;
   if(h.zOn && (IsNa(uz) || uz!=h.zT+h.zB) && H[i]>=h.zB && L[i]<=h.zT) {kind=(h.zTy==2)?"MPL":"EX";top=h.zT;bot=h.zB;return true;}
   if(h.dOn && (IsNa(ud) || ud!=h.dT+h.dB) && H[i]>=h.dB && L[i]<=h.dT) {kind="DP";top=h.dT;bot=h.dB;return true;}
   if(g_FlipTrig && (trgSfx=="" || g_FlipTrigMin))
     {
      if(h.trend==-1 && h.fOn0 && !IsNa(h.fT0) && (IsNa(uf) || uf!=h.fT0+h.fB0) && H[i]>=h.fB0 && L[i]<=h.fT0) {kind="FLIP";top=h.fT0;bot=h.fB0;return true;}
      if(h.trend==1 && h.fOn1 && !IsNa(h.fT1) && (IsNa(uf) || uf!=h.fT1+h.fB1) && H[i]>=h.fB1 && L[i]<=h.fT1) {kind="FLIP";top=h.fT1;bot=h.fB1;return true;}
     }
   return false;
  }
//101 Arm the parked POI after the priority trigger is gone. Valid only if: same source lifecycle (cut9) and trend,
// this major is still against it, <=400 bars old, and no candle after the touch went beyond its far edge.
// The extreme (tX) is the real extreme since the touch; tFull follows the native 2.01 second-touch rule.
void CTsmcEngine::Fallback101(const int i,TSnap &h,const bool secondary,const int r)
  {
   bk101On[r]=false;
   int d=bk101Dir[r],tb=bk101Bar[r];
   bool bear=d==-1;
   double f101=bear?bk101Top[r]:bk101Bot[r],n101=bear?bk101Bot[r]:bk101Top[r];
   string why="";
   if(h.cut9!=bk101Cut[r] || h.trend!=d) why="SOURCE_CHANGED";
   else if(mTrend==d) why="STRUCTURE_ALREADY_SAME_DIR";
   else if(tb==NA_I || tb<1 || tb>=i || i-tb>400) why="AGE";
   double x=NA_D; int xb=NA_I; bool full=false;
   if(why=="")
     {
      x=bear?H[tb]:L[tb]; xb=tb;
      CPool *p1=bear?GetPointer(rsl):GetPointer(rsh);
      for(int q=tb+1;q<i;q++)
        {
         if(bear?H[q]>f101:L[q]<f101) {why="FAR_EDGE_FAILED";break;}
         if(bear?H[q]>x:L[q]<x)
           {
            if(!full) for(int k=p1.Size()-1;k>=0;k--) {if(p1.b[k]<=tb) break; if(p1.b[k]<q) {full=true;break;}}
            x=bear?H[q]:L[q]; xb=q;
           }
        }
     }
   if(why!="")
     {
      if(TsLogAllowed(1)) PrintFormat("TrueSMC FALLBACK101_DROP | tf=%s route=%s source=%d kind=%s zone=%s-%s touch=%s reason=%s",tfNm,trgSfx==""?"major":trgSfx,bk101Tf[r],bk101Kind[r],
                                      DoubleToString(bk101Bot[r],_Digits),DoubleToString(bk101Top[r],_Digits),(tb>=0 && tb<ArraySize(T))?Tm(tb):"-",why);
      return;
     }
   ProjectSource82(secondary); // the parked POI belongs to the other source projection (its one-use markers live there)
   tProof9=true;tOwnerTF9=bk101Tf[r];tSourceCut9=bk101Cut[r];tTouch9=CloseTime(tb);
   tDir=d; tB=tb; tLvl=n101; tNear=n101; tFar=f101; tKind=bk101Kind[r];
   tArmT=bk101Tm[r]; tX=x; tXB=xb; tX0B=tb; tFull=full;
   if(tKind=="DP") usedD=bk101Top[r]+bk101Bot[r]; else if(tKind=="FLIP") usedF=bk101Top[r]+bk101Bot[r]; else usedZ=bk101Top[r]+bk101Bot[r];
   if(TsLogAllowed(1)) PrintFormat("TrueSMC FALLBACK101_ARM | tf=%s route=%s source=%s kind=%s%s zone=%s-%s touch=%s extreme=%s@%s full=%d",tfNm,trgSfx==""?"major":trgSfx,
                                   secondary?srcS.tfNm:srcP.tfNm,tKind,trgSfx,DoubleToString(bk101Bot[r],_Digits),DoubleToString(bk101Top[r],_Digits),Tm(tb),DoubleToString(tX,_Digits),Tm(tXB),full?1:0);
  }
bool CTsmcEngine::MajorContact82(const int i,TSnap &h,const bool secondary)
  {
   if((h.trend!=1 && h.trend!=-1) || mTrend==h.trend) return false;
   int r82=trgSfx==".i"?1:(trgSfx==".ii"?2:0);
   bool projected82=secondary82[r82]==secondary;
   double uz82=projected82?usedZ:parked82[r82].usedZ,ud82=projected82?usedD:parked82[r82].usedD,uf82=projected82?usedF:parked82[r82].usedF;
   if(h.zOn && (IsNa(uz82) || uz82!=h.zT+h.zB) && H[i]>=h.zB && L[i]<=h.zT) return true;
   if(h.dOn && (IsNa(ud82) || ud82!=h.dT+h.dB) && H[i]>=h.dB && L[i]<=h.dT) return true;
   if(g_FlipTrig && (trgSfx=="" || g_FlipTrigMin))
     {
      if(h.trend==-1 && h.fOn0 && !IsNa(h.fT0) && (IsNa(uf82) || uf82!=h.fT0+h.fB0) && H[i]>=h.fB0 && L[i]<=h.fT0) return true;
      if(h.trend==1 && h.fOn1 && !IsNa(h.fT1) && (IsNa(uf82) || uf82!=h.fT1+h.fB1) && H[i]>=h.fB1 && L[i]<=h.fT1) return true;
     }
   if(h.trend==-1)
      return (h.hHOn && !IsNa(h.hH) && Fresh(h.hH) && H[i]>h.hH) || (!IsNa(h.idm) && Fresh(h.idm) && H[i]>h.idm) || (!IsNa(h.idmD) && Fresh(h.idmD) && H[i]>h.idmD) || (h.eOn && !IsNa(h.e) && Fresh(h.e) && H[i]>h.e);
   return (h.hLOn && !IsNa(h.hL) && Fresh(h.hL) && L[i]<h.hL) || (!IsNa(h.idm) && Fresh(h.idm) && L[i]<h.idm) || (!IsNa(h.idmD) && Fresh(h.idmD) && L[i]<h.idmD) || (h.eOn && !IsNa(h.e) && Fresh(h.e) && L[i]<h.e);
  }
bool CTsmcEngine::MajorRead82(CTsmcEngine *source,const int i,int &cursor,TSnap &h)
  {
   if(source==NULL || !TsMajorAllowed82(tf,source.tf,monthlySeen81) || !SrcSnap(source,cursor,i,h)) return false;
   double level82=NA_D;
   if(TsScLiquidityLevel47(source,2,level82,CloseTime(i))) {h.eOn=true;h.e=level82;}
   if(TsScLiquidityLevel47(source,4,level82,CloseTime(i))) {if(h.trend<0) {h.hHOn=true;h.hH=level82;}else if(h.trend>0) {h.hLOn=true;h.hL=level82;}}
   return true;
  }
void CTsmcEngine::MajorMtf82(const int i,TSnap &h,bool &ok,string &nm)
  {
   ok=false;nm="";justSw=false;mtfOwner6=NULL;
   TSnap p82,q82;
   int kp82=kP,ks82=kS;
   bool pk82=MajorRead82(srcP,i,kp82,p82),qk82=MajorRead82(srcS,i,ks82,q82);
   bool chosen82=false,found82=false;
   int r101=trgSfx==".i"?1:(trgSfx==".ii"?2:0);
   //101 the priority trigger is gone (cancelled/failed): arm the parked POI touch of the other HTF source, if still valid
   if(tDir==0 && bk101On[r101])
     {
      bool bs101=bk101Sec[r101];
      if(bs101?(qk82 && srcS!=NULL && (int)srcS.tf==bk101Tf[r101]):(pk82 && srcP!=NULL && (int)srcP.tf==bk101Tf[r101]))
        {
         if(bs101) Fallback101(i,q82,true,r101); else Fallback101(i,p82,false,r101);
        }
      else bk101On[r101]=false;
     }
   // Pin an active receipt to its actual TF. A different source cannot confirm it.
   if(tDir!=0)
     {
      if(pk82 && srcP.tf==tOwnerTF9) {chosen82=false;found82=true;}
      else if(qk82 && srcS.tf==tOwnerTF9) {chosen82=true;found82=true;}
      else {tDir=0;tProof9=false;}
     }
   //101 armed trigger pinned to one source: a POI touch of the OTHER source is parked (priority source keeps the arm)
   if(tDir!=0 && found82 && !bk101On[r101])
     {
      bool os101=!chosen82;
      string k101=""; double t101=NA_D,b101=NA_D; bool c101=false;
      if(os101) {if(qk82 && srcS!=NULL) c101=ZoneContact101(i,q82,true,k101,t101,b101);}
      else      {if(pk82 && srcP!=NULL) c101=ZoneContact101(i,p82,false,k101,t101,b101);}
      if(c101)
        {
         bk101On[r101]=true; bk101Sec[r101]=os101; bk101Tf[r101]=os101?(int)srcS.tf:(int)srcP.tf; bk101Dir[r101]=os101?q82.trend:p82.trend;
         bk101Bar[r101]=i; bk101Top[r101]=t101; bk101Bot[r101]=b101; bk101Kind[r101]=k101; bk101Cut[r101]=os101?q82.cut9:p82.cut9; bk101Tm[r101]=os101?q82.tm:p82.tm;
         if(TsLogAllowed(1)) PrintFormat("TrueSMC FALLBACK101_PARK | tf=%s route=%s armedSource=%d armedKind=%s parkedSource=%s kind=%s%s zone=%s-%s touch=%s",tfNm,trgSfx==""?"major":trgSfx,
                                         tOwnerTF9,tKind,os101?srcS.tfNm:srcP.tfNm,k101,trgSfx,DoubleToString(b101,_Digits),DoubleToString(t101,_Digits),Tm(i));
        }
     }
   if(!found82)
     {
      //90 D1: before the first monthly ZONE touch W1 is forced (81, unchanged). After it W1 is still read
      // and wins only via the contact rule below (W1 against the D1 major trend, MN1 not in contact).
      if(tf==PERIOD_D1 && !monthlySeen81 && qk82 && srcS.tf==PERIOD_W1) chosen82=true;
      else if(qk82 && MajorContact82(i,q82,true) && !(pk82 && MajorContact82(i,p82,false))) chosen82=true;
      else chosen82=!pk82 && qk82;
      found82=chosen82?qk82:pk82;
     }
   if(!found82) {kP=kp82;kS=ks82;return;}
   ProjectSource82(chosen82);
   kP=kp82;kS=ks82;
   if(chosen82) {h=q82;nm=srcS.tfNm;mtfOwner6=srcS;}
   else {h=p82;nm=srcP.tfNm;mtfOwner6=srcP;}
   ok=true;
  }


//--- [9.1] انتخاب مرجع: دو پله بالاتر، یا تا اولین رویدادش درون نمودار، یک پله بالاتر
void CTsmcEngine::MtfPre(const int i,TSnap &h,bool &ok,string &nm)
  {
   if(!isMin) {MajorMtf82(i,h,ok,nm);return;}
   ok=false; nm=""; justSw=false;mtfOwner6=NULL;
   if(srcP==NULL) return;
   TSnap p,q;
   bool pk=SrcSnap(srcP,kP,i,p);
   bool qk=(srcS!=NULL) && SrcSnap(srcS,kS,i,q);
   if(isMin && !primSeen && pk && srcS!=NULL) //81 old child policy retained; major daily uses shared zone latch
     {
      bool pB=p.trend==-1;
      bool ev=(pB && p.hHOn && XCross(p.hH,true)) || (!pB && p.hLOn && XCross(p.hL,false)) || XCross(p.idm,pB) || XCross(p.idmD,pB)
              || (p.eOn && XCross(p.e,pB)) || (p.zOn && XCross(pB?p.zB:p.zT,pB)) || (p.dOn && XCross(pB?p.dB:p.dT,pB));
      if(ev)
        {
         primSeen=true; justSw=true;
         if(st.debug) /*P294*/{if(TsLogAllowed(2,231)) PrintFormat("[%s] تایم‌فریم اصلی %s از اینجا مرجع ماشه است (قبل از این: %s)",Tm(i),srcP.tfNm,srcS.tfNm);}
        }
     }
   bool useSec=(srcS!=NULL) && qk && !primSeen;
   if(useSec) { h=q; nm=srcS.tfNm; ok=true;mtfOwner6=srcS; }
   else if(pk) { h=p; nm=srcP.tfNm; ok=true;mtfOwner6=srcP; }
   //358 Parent/child SAME tf share a closed candle. A touched POI remains a
   // reaction source until its far edge fails. HTF/main-engine routes unchanged.
   if(ok && !useSec && isMin && srcP.tf==tf)
     { h.zOn=h.zLive358; h.dOn=h.dLive358; }
  }
//--- [9.2] ماشه و CH
void CTsmcEngine::Trigger(const int i,TSnap &h,const string nm)
  {
   int d0=tDir; string k0=tKind; double l0=tLvl;
   TriggerCore(i,h,nm);
   if(g_TrgLog && nearSw && !isMin && (d0!=tDir || (tDir!=0 && (k0!=tKind || l0!=tLvl))))
      /*P294*/{if(TsLogAllowed(2,232)) PrintFormat("TrueSMC TRG | %s %s ماشه %d(%s %s) ← %d(%s %s) | far=%s ext=%s@%s | H=%s L=%s C=%s",st.tag,Tm(i),d0,k0,DoubleToString(l0,_Digits),tDir,tKind,DoubleToString(tLvl,_Digits),
                  IsNa(tFar)?"-":DoubleToString(tFar,_Digits),IsNa(tX)?"-":DoubleToString(tX,_Digits),(tXB>=0&&tXB<ArraySize(T))?Tm(tXB):"-",
                  DoubleToString(H[i],_Digits),DoubleToString(L[i],_Digits),DoubleToString(C[i],_Digits));}
  }
void CTsmcEngine::TriggerCore(const int i,TSnap &h,const string nm)
  {
   double high=H[i],low=L[i],close=C[i];
   int hT=h.trend;
   if(tDir!=0 && (!tProof9 || mtfOwner6==NULL || tOwnerTF9!=(int)mtfOwner6.tf || tSourceCut9!=h.cut9))
     { tDir=0;tProof9=false; } // L9 reference transfer/reset cannot carry an old price-touch receipt
   //--- 9.2.1 تغییر روند HTF یا تغییر مرجع → ماشه باطل
   if(tDir!=0 && (hT!=tDir || justSw))
     {
      tDir=0;
      if(st.debug) /*P294*/{if(TsLogAllowed(2,233)) PrintFormat("%s[%s] لغو ماشه %s: روند HTF عوض شد یا مرجع تغییر کرد",st.tag,Tm(i),tKind);}
     }
   //--- 9.2.2 لغو: نقدینگی با Close کندل HTF آن‌سوی عمیق‌ترین سایه | ناحیه از لبه دور رد شد
   if(tDir!=0)
     {
      bool bearW=tDir==-1;
      if(IsNa(tFar))
        {
         bool newH=h.tm!=tRefT;
         double refC=IsNa(tRef)?tLvl:tRef;
         if(newH) tRefT=h.tm;
         if((isMin || tKind=="IDM" || tKind=="ENG") && newH && h.tm>tArmT && (bearW?h.c>refC:h.c<refC))
           {
            tDir=0; usedL=tLvl; usedX=NA_D;   // ۴.۲۵ Failed
            if(st.debug) /*P294*/{if(TsLogAllowed(2,235)) PrintFormat("%s[%s] لغو ماشه %s: Close کندل HTF %s آن‌سوی عمیق‌ترین سایه گرب %s",st.tag,Tm(i),tKind,DoubleToString(h.c,_Digits),DoubleToString(refC,_Digits));}
           }
        }
      else if(bearW?high>tFar:low<tFar)
        {
         tDir=0;
         if(st.debug) /*P294*/{if(TsLogAllowed(2,236)) PrintFormat("%s[%s] لغو ماشه %s: ناحیه از لبه دور رد شد",st.tag,Tm(i),tKind);}
        }
     }
   //--- 9.2.3 ماشه جدید — مجاز: ساختار خلاف HTF، یا هم‌جهت در فاز پولبک
   bool pbNow=(hT==1)?(mTrend==1 && mHOn):(hT==-1)?(mTrend==-1 && mLOn):false;
   //--- 2.15 مینور: ماشه نقدینگی/ناحیه ماژور برای NONE یا COUNTER (→ PRO، COUNTER حذف)؛ مینور PRO ماشه ندارد
   if(isMin && mTrend==hT && tDir!=0)
     {
      if(st.debug) /*P294*/{if(TsLogAllowed(2,237)) PrintFormat("%s[%s] لغو ماشه %s: مینور خودش هم‌جهت ماژور شد",st.tag,Tm(i),tKind);}
      tDir=0;
     }
   //--- 2.32 لاگ: وضعیت ماشه و آنچه از ماژور دیده می‌شود (فقط کندل‌هایی که چیزی تاچ شده)
   if(isMin && st.debug)
     {
      bool zx=h.zOn && (hT==-1?(high>=h.zB):(low<=h.zT));
      bool dx=h.dOn && (hT==-1?(high>=h.dB):(low<=h.dT));
      bool ex=h.eOn && (hT==-1?(high>=h.e):(low<=h.e));
      if(zx || dx || ex)
         /*P294*/{if(TsLogAllowed(2,238)) PrintFormat("%s[%s] دید ماشه: مینور=%d ماژور=%d tDir=%d | ناحیه %s%s | DP %s | ENG %s%s",st.tag,Tm(i),mTrend,hT,tDir,
                     zx?"تاچ":"-",(zx && !(hT==-1?H[i-1]<h.zB:L[i-1]>h.zT))?"(کندل قبل هم داخل بود)":"",dx?"تاچ":"-",ex?"تاچ":"-",
                     (ex && !IsNa(usedL) && usedL==h.e)?"(قبلاً مصرف شده)":"");}
     }
   //--- 2.29 گرب سقف/کف هدف BOS ماژور (نه سطح ChoCh) → Ch.i تازه نیست؛ ساختار مینور قبلی ادامه دارد
   if(isMin && srcP!=NULL && ((hT==1 && srcP.mHOn && high>srcP.mH) || (hT==-1 && srcP.mLOn && low<srcP.mL)))
     {
      if(tDir!=0 && st.debug) /*P294*/{if(TsLogAllowed(2,239)) PrintFormat("%s[%s] گرب هدف BOS ماژور → ماشه %s لغو",st.tag,Tm(i),tKind);}
      tDir=0; bosG=true;
     }
   //--- 2.16 از NONE فقط وقتی IDM ماژور تاچ شده (سقف/کف ساختار معلوم) و IDM کامل است
   bool minOk=false;
   if(isMin && srcP!=NULL)
     {
      bool mConf=(hT==1)?srcP.mHOn:(hT==-1)?srcP.mLOn:false;
      //--- 2.99 لگ مرجع بدون IDM (ریزش/رشد یکسره): سقف/کف آن با IDM تأیید نمی‌شود → برخورد به اکستریمش هم ماشه است
      bool noId=(hT==1)?(srcP.mTrend==1 && !srcP.mHOn && IsNa(srcP.idLvl)):(hT==-1)?(srcP.mTrend==-1 && !srcP.mLOn && IsNa(srcP.idLvl)):false;
      minOk=(mTrend==-hT) || (mTrend==0 && (mConf || noId));   // 2.18
     }
   //--- 14.22 چاک = تغییر جهت، نه ادامه: ساختار ماژور هم‌جهت HTF است → ماشه تازه (و چاک دوباره) ندارد؛ ساختار قبلی ادامه می‌یابد (قبلاً در فاز پولبک pbNow هم مجاز بود)
   bool elig=(hT==-1 || hT==1) && (isMin?minOk:(mTrend!=hT));
   //--- 14.241 کندل چاک ماژور (چه از ماشه HTF چه از ساختار خودش) کندل ایمپالس است، نه پولبک: هم‌پوشانی آن با ناحیه‌ی مبدأ خودش
   //    (یا ماشهٔ همان کندل) ماشه‌ی مینور نیست. ماشه فقط از کندل‌های بعد از آن مجاز است.
   if(elig && isMin && srcP!=NULL && (srcP.trgMaj || srcP.evBullCH || srcP.evBearCH))
     {
      elig=false;
      if(st.debug) /*P294*/{if(TsLogAllowed(2,240)) PrintFormat("%s[%s] 14.241 ماشه رد شد: همین کندل چاک ساختار مرجع (کندل ایمپالس) است، پولبک نیست",st.tag,Tm(i));}
     }
   //--- 2.72 (ماژور) قیمت نقدینگی HTF را گرفت ولی شرایط ماشه نبود → آن نقدینگی مصرف شد
   if(!isMin && !elig && (hT==1 || hT==-1))
     {
      bool isB0=hT==-1;
      double lq5[5]; lq5[0]=(isB0 && h.hHOn)?h.hH:NA_D; lq5[1]=(!isB0 && h.hLOn)?h.hL:NA_D;
      lq5[2]=h.idm; lq5[3]=h.idmD; lq5[4]=h.eOn?h.e:NA_D;
      for(int k=0; k<5; k++)
         if(!IsNa(lq5[k]) && (isB0?H[i]>=lq5[k]:L[i]<=lq5[k]) && !SpentHas(lq5[k]))
           {
            SpentAdd(lq5[k]);
            if(st.debug) /*P294*/{if(TsLogAllowed(2,241)) PrintFormat("[%s] 2.72 نقدینگی %s%s %s بدون ماشه گرفته شد → مصرف‌شده",Tm(i),nm,trgSfx,DoubleToString(lq5[k],_Digits));}
           }
     }
   if(elig)
     {
      bool isB=hT==-1;
      double lq=NA_D; string kd="";
      if(tDir==0)
        {
         if(isB && h.hHOn && GrabLq(h.hH,true,usedL,usedX) && Fresh(h.hH))        { lq=h.hH; kd="H"; }
         else if(!isB && h.hLOn && GrabLq(h.hL,false,usedL,usedX) && Fresh(h.hL)) { lq=h.hL; kd="L"; }
         else if(GrabLq(h.idm,isB,usedL,usedX) && Fresh(h.idm))                    { lq=h.idm; kd="IDM"; }
         else if(GrabLq(h.idmD,isB,usedL,usedX) && Fresh(h.idmD))                  { lq=h.idmD; kd="IDM"; }
         else if(h.eOn && GrabLq(h.e,isB,usedL,usedX) && Fresh(h.e))               { lq=h.e; kd="ENG"; }

        }
      if(!IsNa(lq))
        {
         if(st.debug) /*P294*/{if(TsLogAllowed(2,242)) PrintFormat("%s[%s] ماشه %s %s%s ← سطح %s (روند HTF: %s)",st.tag,Tm(i),nm,kd,trgSfx,DoubleToString(lq,_Digits),hT==1?"صعودی":"نزولی");}
         if(!isMin) SpentAdd(lq);          // 2.73 این نقدینگی از حالا مصرف‌شده (ماشه دوباره نمی‌دهد)
         tProof9=(mtfOwner6!=NULL);tOwnerTF9=(mtfOwner6!=NULL)?(int)mtfOwner6.tf:0;tSourceCut9=h.cut9;tTouch9=CloseTime(i);
         tDir=hT; tB=i; tLvl=lq; tFar=NA_D; tNear=lq; tKind=kd; tArmT=h.tm; tRef=tLvl; tRefT=h.tm;
         tX=isB?high:low; tXB=i;
         //--- 2.01 گرب دوباره همان نقدینگی (برخورد دوم) → CH فقط با سوینگ کامل
         tFull=!IsNa(usedL) && usedL==lq;
         for(int k=1; k<=300; k++)
           {
            if(i-k<1) break;
            if(isB?H[i-k]<lq:L[i-k]>lq) break;
            if(isB?H[i-k]>tX:L[i-k]<tX) { tX=isB?H[i-k]:L[i-k]; tXB=i-k; }
           }
         tX0B=tXB;
         //--- 2.20 مینور: کندل گرب خودش پشت نقدینگی Close داد → گرب نیست (Failed)
         if(isMin && (isB?close>lq:close<lq))
           {
            if(st.debug) /*P294*/{if(TsLogAllowed(2,243)) PrintFormat("%s[%s] لغو ماشه %s: کندل گرب خودش پشت سطح %s Close داد (Failed)",st.tag,Tm(i),kd,DoubleToString(lq,_Digits));}
            tDir=0; usedL=lq; usedX=NA_D;
           }
        }
      //--- ۴.۲۵ بدون ماشه، یا ماشه نقدینگی فعال و رسیدن به ناحیه → ماشه ناحیه
      //    2.33 مینور: حتی اگر همین کندل نقدینگی گرفت (یا نقدینگی Failed شد)، ناحیه هم بررسی می‌شود
      if((isMin || IsNa(lq)) && (tDir==0 || IsNa(tFar)))
        {
         bool fromLiq=(tDir!=0);   // 2.01 ماشه نقدینگی فعال بود و حالا به ناحیه رسید = برخورد دوم
         bool zVis=h.zOn || (isMin && h.zA);   // 2.99 اکستریم لگ مرجع بدون IDM
         //--- 3.22 اگر DP همین کندل Failed شود، EX/ناحیه مجاور که قبلاً واردش شده‌ایم
         //     نباید به‌خاطر شرط عبور از لبه در کندل قبل از دست برود. برخورد = هم‌پوشانی دامنه کندل و ناحیه.
         bool zOverlap=zVis && high>=h.zB && low<=h.zT;
         bool dOverlap=h.dOn && high>=h.dB && low<=h.dT;
         bool local358=isMin && srcP!=NULL && srcP.tf==tf;
         bool zSame358=rxBorn358[0]==h.zBorn358 && rxDir358[0]==hT && rxTop358[0]==h.zT && rxBot358[0]==h.zB;
         bool dSame358=rxBorn358[1]==h.dBorn358 && rxDir358[1]==hT && rxTop358[1]==h.dT && rxBot358[1]==h.dB;
         //359 A valid POI is one reaction source per child lifecycle. A later
         // price extreme is NOT a new POI; do not inject a second reactive CH
         // and Purge the genuine counter/continuation born after the first CH.
         bool zFresh358=!zSame358;
         bool dFresh358=!dSame358;
         if(zOverlap && (local358?zFresh358:(IsNa(usedZ) || usedZ!=h.zT+h.zB)))
           {
            tProof9=(mtfOwner6!=NULL);tOwnerTF9=(mtfOwner6!=NULL)?(int)mtfOwner6.tf:0;tSourceCut9=h.cut9;tTouch9=CloseTime(i);
            tDir=hT; tB=i; tLvl=isB?h.zB:h.zT; tNear=tLvl; tFar=isB?h.zT:h.zB; tKind=(h.zTy==2)?"MPL":"EX";
            tArmT=h.tm; tX=isB?high:low; tXB=i; tX0B=i; tFull=fromLiq; usedZ=h.zT+h.zB;
            if(local358) { rxTop358[0]=h.zT; rxBot358[0]=h.zB; rxBorn358[0]=h.zBorn358; rxDir358[0]=hT; rxExt358[0]=tX; }
            if(st.debug) /*P294*/{if(TsLogAllowed(2,244)) PrintFormat("%s[%s] ماشه %s %s ← ناحیه %s تا %s (برخورد/هم‌پوشانی؛ مستقل از عبور کندل قبل)",st.tag,Tm(i),nm,tKind,DoubleToString(h.zB,_Digits),DoubleToString(h.zT,_Digits));}
           }
         else if(dOverlap && (local358?dFresh358:(IsNa(usedD) || usedD!=h.dT+h.dB)))
           {
            tProof9=(mtfOwner6!=NULL);tOwnerTF9=(mtfOwner6!=NULL)?(int)mtfOwner6.tf:0;tSourceCut9=h.cut9;tTouch9=CloseTime(i);
            tDir=hT; tB=i; tLvl=isB?h.dB:h.dT; tNear=tLvl; tFar=isB?h.dT:h.dB; tKind="DP";
            tArmT=h.tm; tX=isB?high:low; tXB=i; tX0B=i; tFull=fromLiq; usedD=h.dT+h.dB;
            if(local358) { rxTop358[1]=h.dT; rxBot358[1]=h.dB; rxBorn358[1]=h.dBorn358; rxDir358[1]=hT; rxExt358[1]=tX; }
            if(st.debug) /*P294*/{if(TsLogAllowed(2,245)) PrintFormat("%s[%s] ماشه %s DP ← ناحیه %s تا %s (برخورد/هم‌پوشانی)",st.tag,Tm(i),nm,DoubleToString(h.dB,_Digits),DoubleToString(h.dT,_Digits));}
           }
         //--- 14.22 لمس فلیپ زون HTF هم‌جهت ماشه: فروش ← D2S (عرضه) | خرید ← S2D (تقاضا)
         else if(g_FlipTrig && !isMin && (trgSfx=="" || g_FlipTrigMin) && (isB ? (h.fOn0 && !IsNa(h.fT0) && high>=h.fB0 && low<=h.fT0 && (IsNa(usedF) || usedF!=h.fT0+h.fB0))
                                    : (h.fOn1 && !IsNa(h.fT1) && high>=h.fB1 && low<=h.fT1 && (IsNa(usedF) || usedF!=h.fT1+h.fB1))))
           {
            double fzT=isB?h.fT0:h.fT1, fzB=isB?h.fB0:h.fB1;
            tProof9=(mtfOwner6!=NULL);tOwnerTF9=(mtfOwner6!=NULL)?(int)mtfOwner6.tf:0;tSourceCut9=h.cut9;tTouch9=CloseTime(i);
            tDir=hT; tB=i; tLvl=isB?fzB:fzT; tNear=tLvl; tFar=isB?fzT:fzB; tKind="FLIP";
            tArmT=h.tm; tX=isB?high:low; tXB=i; tX0B=i; tFull=fromLiq; usedF=fzT+fzB;
            if(st.debug) /*P294*/{if(TsLogAllowed(2,246)) PrintFormat("%s[%s] ماشه %s FLIP ← فلیپ %s تا %s (برخورد/هم‌پوشانی)",st.tag,Tm(i),nm,DoubleToString(fzB,_Digits),DoubleToString(fzT,_Digits));}
           }
        }
     }
   //--- ۴.۲۳ شروع کندل HTF تازه: عمیق‌ترین سایه تا اینجا مرجع Close بعدی
   if(tDir!=0 && IsNa(tFar) && h.tm==tRefT && h.tm!=prevHTm)
      tRef=(tDir==-1)?MathMax(tRef,tX):MathMin(tRef,tX);
   prevHTm=h.tm;

   //--- 9.2.4 منتظر CH: سطح = نزدیک‌ترین سوینگ مقابل قبل از اکستریم گرب
   if(tDir==0) return;
   if(!tProof9 || tTouch9<=tSourceCut9 || tTouch9>CloseTime(i)) {tDir=0;return;} // no source-free context entry
   bool bear3=tDir==-1;
   CPool *p1=bear3?GetPointer(rsl):GetPointer(rsh);
   CPool *p2=bear3?GetPointer(sl):GetPointer(sh);
   if(bear3?high>tX:low<tX)
     {
      //--- 2.01 اکستریم تازه بعد از اینکه سوینگ مقابل بعد از برخورد اول شکل گرفته = برخورد دوم → سوینگ کامل لازم
      if(!tFull && tX0B!=NA_I)
         for(int k=p1.Size()-1; k>=0; k--)
           {
            if(p1.b[k]<=tX0B) break;
            if(p1.b[k]<i) { tFull=true; break; }
           }
      tX=bear3?high:low; tXB=i;
     }
   if(isMin && srcP!=NULL && srcP.tf==tf && !IsNa(tFar))
     {
      int r358=(tKind=="DP")?1:0;
      if(tKind=="DP" || tKind=="EX" || tKind=="MPL")
         if(rxDir358[r358]==tDir && !IsNa(rxExt358[r358]))
            rxExt358[r358]=bear3?MathMax(rxExt358[r358],tX):MathMin(rxExt358[r358],tX);
     }
   int pvB=NA_I; double pvP=NA_D;
   //--- برخورد اول: نزدیک‌ترین سوینگ (داخلی هم مجاز) | برخورد دوم: فقط سوینگ کامل (لایه ۱.۵)
   //--- 2.20/2.31 مینور و ساب‌مینور: سطح Ch.i/Ch.ii = آخرین سوینگ مقابل؛
   //     سوینگ داخلی فقط پس از خروج قبلی قیمت از Mother Range قابل انتخاب است.
   //--- 14.80 ماژور تایم‌فریم ورود (nearSw): فقط سوینگ استاندارد، بدون استثنای مینور.
   //    چاک نزولی: سقف دوم (اکستریم گرب) بالاتر از سقف اول، سطح = کف مابین این دو سقف (نزدیک‌ترین به اکستریم)
   //    چاک صعودی: کف دوم پایین‌تر از کف اول، سطح = سقف مابین این دو کف
   if(!isMin)
     {if(!MajorPivot82(i,pvB,pvP)) return;}
   if(isMin)
     {
      //--- 2.34 سوینگ اصلی بعد از اکستریم گرب: پایین‌ترین کف پیوت (صعودی: بالاترین سقف) بین tXB و i-2
      for(int b=tXB+1; b<=i-2; b++)
        {
         if(b<2) continue;
         bool pv=PivS(b,!bear3);   // 2.60
         double p=bear3?L[b]:H[b];
         // 3.21: پیوت داخل Mother Range رد می‌شود، مگر خروج از رنج قبل از تشکیل همین پیوت رخ داده باشد.
         if(pv && !InOneCandle(b,p,!bear3,b) && (pvB==NA_I || (bear3?L[b]<pvP:H[b]>pvP))) { pvB=b; pvP=p; }
        }
      //--- 2.42 بعد از اکستریم سوینگی نیست → بازپخش لگ از کندل ماشه تا اکستریم
      if(pvB==NA_I && tX0B!=NA_I && tX0B<tXB && rpA==tX0B && rpX==tXB && rpB!=NA_I && !InOneCandle(rpB,rpP,!bear3,rpB)) { pvB=rpB; pvP=rpP; }   // 2.47 کش؛ 3.17 اعتبارسنجی مجدد داخلی نبودن
      else if(pvB==NA_I && tX0B!=NA_I && tX0B<tXB)
        {
         double rx=bear3?H[tX0B]:L[tX0B]; int rb=tX0B;
         for(int b=tX0B+1; b<=tXB; b++)
           {
            if(bear3?H[b]<=rx:L[b]>=rx) continue;
            int cB=NA_I; double cP=NA_D;
            for(int q=rb+1; q<=b-1; q++)
              {
               if(q<2) continue;
               bool pv=PivS(q,!bear3);   // 2.60
               double qp=bear3?L[q]:H[q];
               if(pv && !InOneCandle(q,qp,!bear3,q) && (cB==NA_I || (bear3?L[q]<cP:H[q]>cP))) { cB=q; cP=qp; }
              }
            //--- 2.28/2.39 کندل سقف تازه صعودی: اول کف بعد سقف | 2.38 کندل سقف قبلی نزولی: کفش بعد از سقف
            if(bear3)
              {
               if(C[b]>=O[b] && L[b]<L[b-1] && !InOneCandle(b,L[b],false,b) && (cB==NA_I || L[b]<cP)) { cB=b; cP=L[b]; }
               if(rb>tX0B && C[rb]<O[rb] && PivS(rb,false) && !InOneCandle(rb,L[rb],false,rb) && (cB==NA_I || L[rb]<cP)) { cB=rb; cP=L[rb]; }
              }
            else
              {
               if(C[b]<=O[b] && H[b]>H[b-1] && !InOneCandle(b,H[b],true,b) && (cB==NA_I || H[b]>cP)) { cB=b; cP=H[b]; }
               if(rb>tX0B && C[rb]>O[rb] && PivS(rb,true) && !InOneCandle(rb,H[rb],true,rb) && (cB==NA_I || H[rb]>cP)) { cB=rb; cP=H[rb]; }
              }
            if(cB!=NA_I) { pvB=cB; pvP=cP; }
            rx=bear3?H[b]:L[b]; rb=b;
           }
         rpA=tX0B; rpX=tXB; rpB=pvB; rpP=pvP;
        }
      //--- بدون نتیجه → نزدیک‌ترین پیوت قبل از اکستریم
      if(pvB==NA_I)
         for(int b=MathMin(tXB,i-2); b>=MathMax(2,tB-300); b--)
           {
            if(b==tXB && (bear3?C[b]<O[b]:C[b]>O[b])) continue;   // 14.241 سوینگ مقابل در خود کندل اکستریم، بعد از اکستریم است
            bool pv=PivS(b,!bear3);   // 2.60
            double p=bear3?L[b]:H[b];
            if(pv && !InOneCandle(b,p,!bear3,b)) { pvB=b; pvP=p; break; }
           }
     }
   //82 no older-pool fallback for either major trigger direction.
   if(pvB==NA_I || i<=tXB) return;
   if(!isMin && !nearSw && pvB>=tXB) return;
   double cl=pvP; int cb=pvB;
   if(pvB<tXB && isMin) //82 major floor/ceiling stays strictly between last two extrema
     {
      double cl1,cl2; int cb1,cb2;
      //--- 14.241 سطح Ch باید قبل از اکستریم لگ ساخته شده باشد: در خود کندل اکستریم، سقف (برای Ch صعودی) فقط اگر کندل نزولی باشد
      //    (سقف قبل از کف) و کف (برای Ch نزولی) فقط اگر کندل صعودی باشد (کف قبل از سقف) قبل از اکستریم است.
      int rEnd=tXB;
      if(tXB-1>=pvB && (bear3?C[tXB]<O[tXB]:C[tXB]>O[tXB])) rEnd=tXB-1;
      LowRange(pvB,rEnd,cl1,cb1);
      HighRange(pvB,rEnd,cl2,cb2);
      cl=bear3?MathMin(pvP,cl1):MathMax(pvP,cl2);
      cb=bear3?((cl1<pvP)?cb1:pvB):((cl2>pvP)?cb2:pvB);
     }
   //--- 14.242 قانون کاربر: نواحی/سطوح قبل از چاک ماژور ماشه‌دار اعتبار ندارند → سطح Ch.i/Ch.ii نمی‌تواند سوینگی قبل از مبدأ آن چاک باشد
   //    (لاگ BTCUSD D1: بعد از چاک ماژور 2026.09.18، Ch.i هم‌جهت روی سوینگ 2026.06.22 و خط تأیید قرمز از 2026.09.04 ساخته شد)
   if(isMin)
     {
      int fl=RootFloor();
      if(fl!=NA_I && cb!=NA_I && cb<fl)
        {
         if(st.debug) /*P294*/{if(TsLogAllowed(2,247)) PrintFormat("%s[%s] 14.242 CH رد شد: سطح %s (کندل %s) قبل از چاک ماژور ماشه‌دار (%s) است",st.tag,Tm(i),DoubleToString(cl,_Digits),Tm(cb),Tm(fl));}
         return;
        }
     }
   //14.341 Minor/subminor (and nearSw) CH: reject only a CAUSALLY active mother.
   // Whole-move containment by an already exited historical candle is not internality.
   if((isMin || nearSw) && cb!=NA_I && cb>=2)
     {
      bool bigIn=InOneCandle(cb,cl,!bear3,cb);
      //14.341 A historical candle is NOT a mother after price exited its range
      // BEFORE this pivot formed. InOneCandle already checks that causal condition.
      // Do not re-reject via mere containment of [cb..i] by a long-expired candle:
      // AUDUSD M1 2026.11.27:13:44 exited13:45, valid14:19 pivot broke14:22.
      if(bigIn)
        {
         if(st.debug) /*P294*/{if(TsLogAllowed(2,248)) PrintFormat("%s[%s] 14.42 CH رد شد: سوینگ مرجع %s (کندل %s) داخل رنج کندل بزرگ‌تر قبلی است",st.tag,Tm(i),DoubleToString(cl,_Digits),Tm(cb));}
         return;
        }
     }
   bool pbT=(tDir==1)?mHOn:mLOn;
   //--- ۴.۱۲ گرب سایه‌ای سطح CH → تأیید با Close فراتر از عمیق‌ترین سایه
   int g1B=NA_I; double gW=NA_D; int gWB=NA_I;
   if(isMin && st.debug && (IsNa(tChL) || cl!=tChL))
     { tChL=cl; /*P294*/{if(TsLogAllowed(2,249)) PrintFormat("%s[%s] سطح Ch.i ماشه %s ← %s (کندل %s)",st.tag,Tm(i),tKind,DoubleToString(cl,_Digits),Tm(cb));} }
   // CH125 EXPERIMENTAL: a pre-extreme sweep after the selected pivot must
   // remain visible as a prior touch; do not restart the scan at tXB.
   // Closed engine bars only: current bar i is excluded below.
   int gFrom=cb+1, gTouch126=NA_I;
   if(i-1>=gFrom)
      for(int q=MathMax(gFrom,i-400); q<=i-1; q++)
        {
         // Drawing ends on equality too; wick frontier transfers only on strict breach.
         if(gTouch126==NA_I && (bear3?L[q]<=cl:H[q]>=cl)) gTouch126=q;
         if(bear3?L[q]<cl:H[q]>cl)
           {
            if(g1B==NA_I) g1B=q;
            if(IsNa(gW) || (bear3?L[q]<gW:H[q]>gW)) { gW=bear3?L[q]:H[q]; gWB=q; }
           }
        }
   double need=IsNa(gW)?cl:gW;
   if(mTrend==tDir && !pbT)
     {
      tDir=0;
      if(st.debug) /*P294*/{if(TsLogAllowed(2,250)) PrintFormat("%s[%s] لغو ماشه %s: ساختار این تایم‌فریم خودش هم‌جهت شد",st.tag,Tm(i),tKind);}
      return;
     }
   if(!(bear3?close<need:close>need)) return;
   //--- 14.26 اگر همین کندل سقف/کف محافظ ساختار فعلی را هم شکست، چاک همان ساختار قبلی است: ماشه (فلیپ/ناحیه/نقدینگی/نزدیک‌ترین سوینگ) چاک تازه نمی‌سازد و ساختار قبلی پاک نمی‌شود
   if(!isMin)
     {
      double stLv=bear3?(mlPend?mlLvl:(mLOn?mL:NA_D)):(mhPend?mhLvl:(mHOn?mH:NA_D));
      if(!IsNa(stLv) && (bear3?close<stLv:close>stLv))
        {
         if(st.debug) /*P294*/{if(TsLogAllowed(2,251)) PrintFormat("%s[%s] 14.26 لغو ماشه %s: همین کندل سطح ساختار %s را هم شکست → چاک ساختار قبلی",st.tag,Tm(i),tKind,DoubleToString(stLv,_Digits));}
         tDir=0;
         return;
        }
     }
   //--- 14.248 قانون جهت سوینگ‌ها (همه‌ی ماشه‌ها: نقدینگی / POI / فلیپ‌زون؛ همه‌ی ساختارها): بعد از سویپ نقدینگی یا برخورد به ناحیه
   //    انتظار «تغییر جهت» داریم. چاک نزولی فقط وقتی معتبر است که قیمت قبلش در حال رشد بوده؛ اگر کف سطح چاک از کف سوینگ قبلی پایین‌تر
   //    (LL) و هم‌زمان سقف اکستریم گرب از سقف سوینگ قبلی پایین‌تر (LH) باشد، قیمت از قبل در ریزش است → چاک نمی‌سازیم و ساختار قبلی ادامه می‌یابد.
   //    چاک صعودی برعکس: سقف سطح چاک بالاتر از سقف سوینگ قبلی (HH) و کف اکستریم گرب بالاتر از کف سوینگ قبلی (HL).
   //    (طلا W1، 2026.11.15: CH ماژور از 1M FLIP.i روی کف 3870.22؛ کف و سقف هر دو از سوینگ قبلی پایین‌تر بودند)
   if(g_SwDirChk && cb!=NA_I && !IsNa(tX))
     {
      int rb0=(tXB==NA_I)?cb:MathMin(cb,tXB);
      int pLb=NA_I,pHb=NA_I; double pLv=NA_D,pHv=NA_D;
      for(int q=rb0-1; q>=MathMax(2,rb0-300) && (pLb==NA_I || pHb==NA_I); q--)
        {
         if(pLb==NA_I && PivS(q,false)) { pLb=q; pLv=L[q]; }
         if(pHb==NA_I && PivS(q,true))  { pHb=q; pHv=H[q]; }
        }
      if(pLb!=NA_I && pHb!=NA_I)
        {
         bool contin=bear3?(cl<pLv && tX<pHv):(cl>pHv && tX>pLv);
         if(contin)
           {
            if(st.debug) /*P294*/{if(TsLogAllowed(2,252)) PrintFormat("%s[%s] 14.248 لغو ماشه %s: روند سوینگ‌ها از قبل %s است (سطح چاک %s | اکستریم گرب %s | سوینگ قبلی کف %s سقف %s) → تغییر جهت نیست، ساختار قبلی ادامه دارد",
                                     st.tag,Tm(i),tKind,bear3?"نزولی (LH+LL)":"صعودی (HH+HL)",DoubleToString(cl,_Digits),DoubleToString(tX,_Digits),DoubleToString(pLv,_Digits),DoubleToString(pHv,_Digits));}
            if(tKind!="EX" && tKind!="MPL" && tKind!="DP" && tKind!="FLIP") { usedL=tLvl; usedX=NA_D; }   // نقدینگی: دوباره ماشه نمی‌دهد (ناحیه‌ها هنگام ماشه مصرف شده‌اند)
            tDir=0;
            return;
           }
        }
     }

   //--- 9.2.5 CH ماژور: پاک کردن همه ساختارهای قبلی + تزریق وضعیت (لایه ۲ همین کندل CH را رسم می‌کند)
   //--- 2.10 مینور: فقط ساختار COUNTER پاک (تمرین: کم‌رنگ) می‌شود، تاریخچه قبلی می‌ماند
   if(isMin)
     {
      //--- 3.20 قانون کاربر: پس از CH معتبرِ هم‌جهت ساختار مرجع که از ماشه POI یا نقدینگی
      //     (تاچ یا Grab) آمده، دقیقاً آخرین ساختار COUNTER همین لایه باطل می‌شود.
      //     این قانون برای Ch.i (مینور در برابر ماژور) و Ch.ii (ساب‌مینور در برابر مینور)
      //     یکسان است؛ نوع ماشه (POI یا Liquidity)، zHit و هم‌سطح بودن CH با سقف/کف
      //     ساختار، استثنا ایجاد نمی‌کند. Purge از cntN فقط همان بازه ساختار COUNTER
      //     ثبت‌شده را پاک می‌کند و از طریق OnParentPurge فرزندهای متعلق به آن را نیز حذف می‌کند.
      if(cntN>=0)
        {
         Purge(cntN,-1);
         if(st.debug) /*P294*/{if(TsLogAllowed(2,253)) PrintFormat("%s[%s] ماشه %s: آخرین ساختار COUNTER باطل و نواحی آن حذف شد",st.tag,Tm(i),tKind);}
        }
      //--- 2.82 جفت Ch پولبکی از مسیر ماشه: اگر IDM مرجع هنوز تاچ نشده → منتظر جابه‌جایی IDM مرجع
      if(cntN>=0 && srcP!=NULL)
        {
         int D2=srcP.mTrend;
         bool conf2=(D2==1)?srcP.mHOn:(D2==-1)?srcP.mLOn:true;
         if(!conf2)
           {
            if(!cxOn) { cxFrom=cntN; cxIdB=cntIdB; }   // 2.83
            cxOn=true; cxTo=-1;
            if(st.debug) /*P294*/{if(TsLogAllowed(2,254)) PrintFormat("%s[%s] 2.82 %s از ماشه قبل از تاچ IDM مرجع → در انتظار جابه‌جایی IDM مرجع (پاک‌سازی پولبک)",st.tag,Tm(i),st.txtCH);}
           }
        }
      //32 This is the validated/triggered CH boundary (all rejection gates are ABOVE).
      // Withdraw prior active/untouched drawing sources even when there is no COUNTER range.
      HistoryPurge32();FlipClr(true);
      cntN=-1; trgCH=true; trgFrom=MathMin(cb,tXB);
      if(isMin) { zHit=true; rxLeg=true; }  // 2.42 | 14.249 منشأ واکنشی
      //89 Record the EXACT POI whose touch produced this reactive Ch.i/Ch.ii. The reaction leg
      // naturally builds its own POIs inside that origin; same-TF priority must not retire it for that.
      rxOwner89=NULL; rxKind89=-1; rxTop89=NA_D; rxBot89=NA_D;
      if(mtfOwner6!=NULL && !IsNa(tFar) && !IsNa(tNear) && (tKind=="EX" || tKind=="MPL" || tKind=="DP"))
        { rxOwner89=mtfOwner6; rxKind89=(tKind=="DP")?1:0; rxTop89=MathMax(tNear,tFar); rxBot89=MathMin(tNear,tFar); }
     }
   else
     {
      trgAny=true;
      trgOwnerLayer6=(trgSfx==".i")?1:((trgSfx==".ii")?2:0);
      tradeCut9=CloseTime(i);
      trgProof9=tProof9;trgSourceCut9=tSourceCut9;trgTouch9=tTouch9;trgKind9=tKind;trgLevel9=tLvl;
      trgOwnerClose6=CloseTime(i);trgOwner6=mtfOwner6; // CH6 capture BEFORE branch state is restored
      //--- 2.47 / 2.50 هر ماشه HTF (ماژور یا .i) = شروع ساختار (پاک‌سازی کامل)
      //34 Drawing-only hard reset: confirmed MAJOR CH triggered from a genuine HIGHER-TF source.
      //93 User rule: a reaction to ANY higher-TF zone (EX/MPL/DP/FLIP) OR liquidity
      // (HIGH/LOW, IDM, ENG; major, .i or .ii source) that produces a MAJOR triggered CH
      // invalidates and deletes ALL previous drawings/structures. Ch.i/Ch.ii, ordinary and
      // same-TF CH still keep history. Drawings only: finance/receipts/positions unchanged.
      bool zone93=!IsNa(tFar) && (tKind=="EX" || tKind=="MPL" || tKind=="DP" || tKind=="FLIP");
      bool liq93=IsNa(tFar) && (tKind=="H" || tKind=="L" || tKind=="IDM" || tKind=="ENG");
      histReset34=tProof9 && mtfOwner6!=NULL && PeriodSeconds(mtfOwner6.tf)>PeriodSeconds(tf)
                  && (zone93 || liq93);
      if(histReset34 && st.debug) PrintFormat("TrueSMC HISTRESET93 | tf=%s owner=%s kind=%s%s level=%s source=%s scope=ALL_PREVIOUS_DRAWINGS finance=UNCHANGED",
                                              tfNm,mtfOwner6.tfNm,tKind,trgSfx,DoubleToString(tLvl,_Digits),zone93?"ZONE":"LIQUIDITY");
      HistoryPurge32(histReset34);
      FlipClr(!histReset34);
      trgMaj=true;
      chFloorB=cb;                        // 14.242 هر سطح/ناحیه مینور و ساب‌مینور قبل از مبدأ این چاک ماشه‌دار بی‌اعتبار است
     }
   mTrend=bear3?1:-1;
   mhPend=false; mlPend=false; mhOpen=false; mlOpen=false;
   ClearMhSeg(); ClearMlSeg();
   mhTB=NA_I; mlTB=NA_I; mhTL=""; mlTL=""; mhTLv=NA_D; mlTLv=NA_D;   // 13.41
   if(bear3) { mL=cl; mLBar=cb; mLOn=true; mHOn=false; }
   else      { mH=cl; mHBar=cb; mHOn=true; mLOn=false; }
   //100 User rule (BTCUSD W1 2026.11.08): a reactive Ch.i/Ch.ii confirmed EXACTLY on this layer's own IDM level is the CH,
   // not the IDM. Both were drawn from the same swing candle on the same level and the labels overlapped (chart read IDM.ii).
   // The own-layer IDM.i/IDM.ii line+label on that level are deleted (and forgotten from history 32); the Ch line/label
   // drawn by Layer 2 on this candle remain. Drawings only: IDM/liquidity/structure/scenario/finance state unchanged.
   if(isMin && !IsNa(cl))
     {
      double e100=_Point*0.5; bool a100=false,d100=false;
      if(!IsNa(idLvl) && MathAbs(idLvl-cl)<=e100 && (idLine!="" || idLbl!=""))
        {
         string l100=idLine,t100=idLbl; IdmRelocDel94(idLine,idLbl); a100=true;
         if(idDoneLine==l100 && l100!="") { idDoneLine=""; d100=true; } if(idDoneLbl==t100 && t100!="") { idDoneLbl=""; d100=true; }
        }
      if(!IsNa(idDoneLvl) && MathAbs(idDoneLvl-cl)<=e100 && (idDoneLine!="" || idDoneLbl!=""))
        { IdmRelocDel94(idDoneLine,idDoneLbl); d100=true; }
      if((a100 || d100) && st.debug) PrintFormat("TrueSMC CHIDM100 | tf=%s layer=%s level=%s idm=%s replaced=CH",tfNm,st.txtCH,DoubleToString(cl,_Digits),d100?"TOUCHED":"ACTIVE");
     }
   idLine=""; idLbl=""; idLvl=NA_D; idBar=NA_I; idMode=0;
   IdmBegin17(i); // triggered leg owns a NEW frozen pre-break initial window, no prior-leg seed leakage
   idDoneLine=""; idDoneLbl=""; idDoneBar=NA_I; idDoneLvl=NA_D; idSwept=false;
   circHiLbl=""; circLoLbl=""; circHiBar=NA_I; circLoBar=NA_I;
   zOn=false; zBorn=NA_I; zSrch=false; zDir=0; eOn=false; eLine=""; eLbl=""; dOn=false; dBorn=NA_I; zFix=false;
   zBox.r=""; zBox.t=""; dBox.r=""; dBox.t="";
   mhLine=""; mhLbl=""; mlLine=""; mlLbl="";
   //--- 9.2.6 نمایش نقدینگی/ناحیه HTF که ماشه را زد
   //--- 3.18 برچسب = تایم‌فریم HTF + نام کامل سطح + منبع ساختار HTF + قیمت دقیق
   //    H/L → HIGH/LOW ساختار | IDM | ENG | EX/MPL/DP (ناحیه: لبه نزدیک-لبه دور)
   //    منبع: ""=ساختار ماژور HTF | ".i"=مینور HTF | ".ii"=ساب‌مینور HTF
   //    فقط متن عوض شده؛ منطق ماشه/CH هیچ تغییری ندارد
   int b0=MathMax(tB-5,0);
   string tNm=(tKind=="H")?"HIGH":(tKind=="L")?"LOW":tKind;     // 3.18
   if(isMin && !(tKind=="FLIP" && !IsNa(tFar))) { }   // 2.10 مینور: نقدینگی/ناحیه ماژور خودش روی نمودار هست | 14.28 مگر ناحیه فلیپ (مجازی است و جای دیگر کشیده نمی‌شود)
   else if(IsNa(tFar))
     {
      string ln=Level(b0,i,tLvl,STYLE_DASH,st.htfCol);
      if(draw && ln!="") ObjectSetInteger(0,ln,OBJPROP_WIDTH,2);
      if(draw)
        {
         string tx=nm+" "+tNm+trgSfx+" "+DoubleToString(tLvl,_Digits);   // 3.18 مثلاً: M15 HIGH.i 2650.35
         string lb=NewName();
         if(ObjectCreate(0,lb,OBJ_TEXT,0,T[b0],tLvl))
           {
            if(!ObjectSetString(0,lb,OBJPROP_TEXT,tx))
               /*P294*/{if(TsLogAllowed(2,255)) PrintFormat("TrueSMC: متن برچسب ماشه تنظیم نشد (%s) خطا %d",tx,GetLastError());}
            ObjectSetInteger(0,lb,OBJPROP_COLOR,st.htfCol);
            ObjectSetInteger(0,lb,OBJPROP_FONTSIZE,st.fontSize);
            ObjectSetInteger(0,lb,OBJPROP_ANCHOR,bear3?ANCHOR_LEFT_LOWER:ANCHOR_LEFT_UPPER);
            ObjectSetInteger(0,lb,OBJPROP_SELECTABLE,false);
           }
        }
     }
   else
     {
      string tx=nm+" "+tNm+trgSfx+" "+DoubleToString(tNear,_Digits)+"-"+DoubleToString(tFar,_Digits);   // 3.18
      TBox hb; BoxNew(hb,b0,MathMax(tNear,tFar),i,MathMin(tNear,tFar),st.htfBg,tx);
      if(draw && hb.t!="") ObjectSetInteger(0,hb.t,OBJPROP_COLOR,st.htfCol);
     }
   //128 Drawing only: retain each earlier record-wick frontier, ending at its
   // first subsequent touch (including equality). The final frontier is drawn
   // by Layer2 below. No trigger, trading or risk state changes here.
   if(g1B!=NA_I && st.showMaj && draw)
     {
      int wickBar128=g1B, firstTouch128=NA_I;
      double wick128=bear3?L[g1B]:H[g1B];
      for(int q128=g1B+1;q128<=i-1;q128++)
        {
         double w128=bear3?L[q128]:H[q128];
         bool touch128=bear3?(w128<=wick128):(w128>=wick128);
         bool sweep128=bear3?(w128<wick128):(w128>wick128);
         if(touch128 && firstTouch128==NA_I) firstTouch128=q128;
         if(sweep128)
           {
            string ln128=Level(wickBar128,firstTouch128,wick128,STYLE_DOT,st.confCol);
            if(ln128!="") ObjectSetInteger(0,ln128,OBJPROP_BACK,false);
            HistoryKeep32(ln128);
            wickBar128=q128;wick128=w128;firstTouch128=NA_I;
           }
        }
     }
   //--- ۴.۱۲ گرب قبلی سطح CH → سری گرب تزریق می‌شود
   if(g1B!=NA_I)
     {
      if(bear3)
        {
         mlPend=true; mlOpen=false; mlLvl=gW; mlBar=gWB;
         if(st.showMaj)
           {
            mlLine=Level(cb,gTouch126,cl,st.grabSty,st.majCol); mlLineB1=cb;
            mlLbl=Text(cb,gTouch126,cl,st.txtGrab,false,st.majCol);
            ArrPushS(mlSegL,mlLine); ArrPushS(mlSegT,mlLbl); ArrPushI(mlSegB,cb); ArrPushD(mlSegY,cl);
           }
        }
      else
        {
         mhPend=true; mhOpen=false; mhLvl=gW; mhBar=gWB;
         if(st.showMaj)
           {
            mhLine=Level(cb,gTouch126,cl,st.grabSty,st.majCol); mhLineB1=cb;
            mhLbl=Text(cb,gTouch126,cl,st.txtGrab,true,st.majCol);
            ArrPushS(mhSegL,mhLine); ArrPushS(mhSegT,mhLbl); ArrPushI(mhSegB,cb); ArrPushD(mhSegY,cl);
           }
        }
     }
   else if(gTouch126!=NA_I)
     {
      // Exact touch without a strict sweep: keep the old threshold unchanged,
      // but stop the historic line at its first touch for the native CH drawing.
      if(bear3) { mlTB=gTouch126; mlTLv=cl; mlTL=st.showMaj?Level(cb,gTouch126,cl,st.grabSty,st.majCol):""; }
      else      { mhTB=gTouch126; mhTLv=cl; mhTL=st.showMaj?Level(cb,gTouch126,cl,st.grabSty,st.majCol):""; }
     }
   if(st.debug) /*P294*/{if(TsLogAllowed(2,256)) PrintFormat("%s[%s] %s از ماشه %s %s ← سطح %s (%s)",st.tag,Tm(i),isMin?st.txtCH+" (PRO)":"CH ماژور",nm,tKind+trgSfx,DoubleToString(cl,_Digits),tFull?"سوینگ کامل":"برخورد اول");}

   if(IsNa(tFar)) { usedL=tLvl; usedX=tX; }
   tDir=0;
  }
//+------------------------------------------------------------------+

//--- 2.72 فهرست نقدینگی مصرف‌شده HTF — جدا برای هر منبع ماشه (trgSfx: "" / ".i" / ".ii")
bool CTsmcEngine::SpentHas(const double lv)
  {
   if(IsNa(lv)) return false;
   double e=_Point*0.5;
   if(trgSfx=="")        { for(int k=0; k<ArraySize(spL0); k++) if(MathAbs(spL0[k]-lv)<=e) return true; }
   else if(trgSfx==".i") { for(int k=0; k<ArraySize(spL1); k++) if(MathAbs(spL1[k]-lv)<=e) return true; }
   else                  { for(int k=0; k<ArraySize(spL2); k++) if(MathAbs(spL2[k]-lv)<=e) return true; }
   return false;
  }
void CTsmcEngine::SpentAdd(const double lv)
  {
   if(IsNa(lv) || SpentHas(lv)) return;
   if(trgSfx=="")        { ArrPushD(spL0,lv); if(ArraySize(spL0)>60) ArrayRemove(spL0,0,1); }
   else if(trgSfx==".i") { ArrPushD(spL1,lv); if(ArraySize(spL1)>60) ArrayRemove(spL1,0,1); }
   else                  { ArrPushD(spL2,lv); if(ArraySize(spL2)>60) ArrayRemove(spL2,0,1); }
  }

//--- 3.21 قانون دقیق Mother Candle / Internal Range برای Ch.i و Ch.ii
// سوینگ فقط وقتی Internal است که تمام کندل سوینگ داخل رنج یک کندل مادرِ سمت چپ
// باشد و قیمت از زمان تشکیل مادر تا قبل از تشکیل سوینگ، حتی با یک سایه، از High/Low
// مادر خارج نشده باشد. اگر خروج ابتدا رخ دهد و سوینگ بعداً تشکیل شود، سوینگ معتبر است.
// شکستِ بعد از تشکیل سوینگ هرگز آن سوینگ را به‌صورت عطف‌به‌ماسبق معتبر نمی‌کند.
//78 A mother encloses the swing AND every intervening candle iff it encloses
// their suffix extrema. Same inclusive bounds/strict escape, O(1000), not O(1000^2).
// No cache: current history corrections, repeated calls and reset are read afresh.
//79 A containing mother MUST contain its immediate successor. Cache only the
// last such candidate in each causal H/L prefix; absence is an exact FALSE proof.
// Presence uses the unchanged78 bounded scan, NOT an approximate mother choice.
// RunEngine invalidates from the overwritten anchor BEFORE any ingested H/L writes.
void CTsmcEngine::MotherInvalidate79(const int from)
  {
   motherValid79=MathMin(motherValid79,MathMax(from,0));
  }
bool CTsmcEngine::InOneCandle(int sb,double p,bool isHigh,int toB)
  {
   if(sb<=0 || sb>=ArraySize(H)) return false;
   if(ArraySize(motherCandidate79)<=sb && ArrayResize(motherCandidate79,sb+1,512)!=sb+1) return InOneCandleScan79(sb,p,isHigh,toB);
   if(motherValid79==0) {motherCandidate79[0]=NA_I;motherValid79=1;}
   for(int k79=motherValid79;k79<=sb;k79++)
     {
      int m79=k79-1;
      // Negated strict escape matches original comparisons, including NaN/Inf.
      motherCandidate79[k79]=(!(H[k79]>H[m79] || L[k79]<L[m79]))?m79:motherCandidate79[m79];
     }
   if(motherValid79<=sb) motherValid79=sb+1;
   if(motherCandidate79[sb]<MathMax(sb-1000,0)) return false;
   return InOneCandleScan79(sb,p,isHigh,toB);
  }
bool CTsmcEngine::InOneCandleScan79(int sb,double p,bool isHigh,int toB)
  {
   if(sb<=0 || sb>=ArraySize(H)) return false;
   double hi78=H[sb],lo78=L[sb];
   if(!MathIsValidNumber(hi78) || !MathIsValidNumber(lo78)) return InOneCandleSlow78(sb,p,isHigh,toB);
   for(int m=sb-1;m>=MathMax(sb-1000,0);m--)
     {
      if(!MathIsValidNumber(H[m]) || !MathIsValidNumber(L[m])) return InOneCandleSlow78(sb,p,isHigh,toB);
      if(!(hi78>H[m] || lo78<L[m])) return true;
      if(H[m]>hi78) hi78=H[m];
      if(L[m]<lo78) lo78=L[m];
     }
   return false;
  }
bool CTsmcEngine::InOneCandleSlow78(int sb,double p,bool isHigh,int toB)
  {
   if(sb<=0 || sb>=ArraySize(H)) return false;
   // تصمیم فقط با اطلاعاتی گرفته می‌شود که تا کندل قبل از تشکیل سوینگ وجود داشته؛
   // toB برای سازگاری امضای مشترک تابع نگه داشته شده و شکست‌های بعدی نادیده‌اند.
   int lastBeforeSwing=sb-1;

   // هر کندل سمت چپ که کل کندل سوینگ را دربر بگیرد می‌تواند Mother Candle باشد.
   for(int m=sb-1; m>=MathMax(sb-1000,0); m--)
     {
      // اگر حتی بخشی از کندل سوینگ بیرون رنج مادر باشد، این مادر آن را محصور نکرده است.
      if(H[sb]>H[m] || L[sb]<L[m]) continue;

      bool exitedBeforeSwing=false;
      // شرط زمانی مهم: خروج باید در کندلی پیش از کندل تشکیل سوینگ اتفاق افتاده باشد.
      for(int b=m+1; b<=lastBeforeSwing; b++)
        {
         if(H[b]>H[m] || L[b]<L[m])
           {
            exitedBeforeSwing=true;
            break;
           }
        }
      // اگر پیش از سوینگ خروجی رخ نداده، این سوینگ هنوز داخل Mother Range است.
      if(!exitedBeforeSwing) return true;
     }
   return false;
  }

//--- 2.04 سوینگ داخلی نوع ۱: درون هر سوینگ بزرگ‌تر سمت چپ (نه فقط نزدیک‌ترین)
bool CTsmcEngine::Internal1(int sb,double p,bool isHigh)
  {
   // قانون قطعی: هر سوینگ ساخته شده در Internal Range کندل مادر، بی ارزش است.
   if(InOneCandle(sb,p,isHigh,cur)) return true;
   double P=p;
   int    from=sb;
   double o=isHigh?L[sb]:H[sb];
   //--- 2.25 مینور: کندل صعودی اول کف بعد سقف می‌سازد → سقفِ خودِ کندل کفِ سوینگ بعد از آن کف است (قرینه برای سقف)
   if(isMin) { if(!isHigh && C[sb]>=O[sb]) o=L[sb]; if(isHigh && C[sb]<=O[sb]) o=H[sb]; }
   for(int depth=0; depth<12; depth++)
     {
      int bp=NA_I;
      for(int b=from-1; b>=MathMax(sb-1000,0); b--)
        {
         if(isHigh?H[b]>P:L[b]<P) { bp=b; break; }
         o=isHigh?MathMin(o,L[b]):MathMax(o,H[b]);
        }
      if(bp==NA_I) return false;
      double P2=isHigh?H[bp]:L[bp];
      double o2=isHigh?L[bp]:H[bp];
      bool found=false;
      for(int b=bp-1; b>=MathMax(bp-1000,0); b--)
        {
         if(isHigh?H[b]>P2:L[b]<P2) { found=true; break; }
         o2=isHigh?MathMin(o2,L[b]):MathMax(o2,H[b]);
        }
      if(!found) return false;
      if(isHigh?(o>=o2):(o<=o2)) return true;
      //--- این سقف بزرگ‌تر شکسته شده؛ سقف بالاتر بعدی
      o=isHigh?MathMin(o,L[bp]):MathMax(o,H[bp]);
      P=P2; from=bp;
     }
   return false;
  }
