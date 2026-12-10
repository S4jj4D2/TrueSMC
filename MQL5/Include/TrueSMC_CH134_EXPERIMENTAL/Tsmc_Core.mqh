//+------------------------------------------------------------------+
//| Tsmc_Core.mqh — بخشی از TrueSMC_Engine.mqh (v3.17)
//| Copyright © S4jj4D_Finance
//| هسته: Reset، ذخیره ماشه، رسم، بازه‌ها، Step (ترتیب پردازش هر کندل)
//| مستقل کامپایل نمی‌شود: فقط از طریق TrueSMC_Engine.mqh (#include) 
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
void CTsmcEngine::Reset()
  {
   drawWarn75=0; //75 diagnostics only
   priorityFloor48=0;priorityRetired48=0;priorityStepFloor86=0;
   ArrayResize(histPending24,0); ArrayResize(histDone24,0);
   egSrc24=NA_I;egDir24=0;egChecked24=NA_I;egTB24=NA_I;
   egTop24=NA_D;egBot24=NA_D;egExited24=false;
   ArrayResize(egMplSrc29,0);ArrayResize(egMplDir29,0);ArrayResize(egMplForm29,0);
   ArrayResize(egMplSeen29,0);ArrayResize(egMplEdge29,0); //29 derived geometry ONLY, no account reset
   scobBreak11=0;
   idmBorn17=NA_I;idmOrg17=NA_I;idmDir17=0;idmSeedCap17=NA_I;
   idmRawH17.Clear();idmRawL17.Clear();idmFullH17.Clear();idmFullL17.Clear();
   for(int d17=0;d17<2;d17++) {idmPend17[d17]=false;idmPrice17[d17]=NA_D;idmNeed17[d17]=NA_D;idmOrig17[d17]=NA_D;idmPB17[d17]=NA_I;idmLast17[d17]=NA_I;} // derived analysis only
   tradeCut9=0;tProof9=false;tOwnerTF9=0;tSourceCut9=0;tTouch9=0;trgProof9=false;trgSourceCut9=0;trgTouch9=0;trgKind9="";trgLevel9=0;
   trgOwnerLayer6=-1;trgOwnerClose6=0;mtfOwner6=NULL;trgOwner6=NULL;
   for(int q64=0;q64<3;q64++) gapPeer64[q64]=NULL;
   gapCaptured64=false; //64 geometry snapshot becomes valid AFTER own Step
   flipOriginPend64=false;flipOriginNeed64=NA_D; //64 private origin fallback only
   flipCtxDir60=0;flipCtxOrg60=NA_I;flipCtxBreak60=NA_I;flipAt60=NA_I;flipRefHi60=NA_D;flipRefLo60=NA_D; //60 FLIP-only causal leg reference
   for(int d58=0;d58<2;d58++) {flipPend58[d58]=false;flipPrice58[d58]=NA_D;flipNeed58[d58]=NA_D;flipOrig58[d58]=NA_D;flipPB58[d58]=NA_I;flipLast58[d58]=NA_I;} //58 FLIP-only full-close frontier
   flipH57.Clear();flipL57.Clear();ArrayResize(flipRetired57,0); //57 derived analytical state only
   for(int d377=0;d377<2;d377++) {flipOneOrg377[d377]=NA_I;flipOneK377[d377]=NA_I;flipOneSwing57[d377]=NA_I;}
   ArrayResize(tradeOrigin357,0); //357 reset derived provenance only
   rHi=NA_D; rLo=NA_D; rBar=NA_I;
   ArrayResize(obLeft354,0);             //354 derived candle ancestry only; no trade state
   hiLvl=NA_D; hiBar=NA_I; hiBroken=true;
   loLvl=NA_D; loBar=NA_I; loBroken=true;
   trend=0;
   hgPend=false; hgLvl=NA_D; hgBar=NA_I;
   lgPend=false; lgLvl=NA_D; lgBar=NA_I;

/*DP68_BEGIN*/

/*DP69_BEGIN*/
   ArrayResize(dpLeg69,0);dpLegVer69=0;dcLegV69=-1;DpReset74();
   /*PERF78_RESET*/ArrayResize(dpOpen78,0);dpOpenCount78=0;dpOpenReady78=true;
   /*PERF79_RESET*/ArrayResize(motherCandidate79,0);motherValid79=0;dpSorted79=true;
/*DP69_END*/
   pSHstart68=pSLstart68=pSHbaseBar68=pSLbaseBar68=rwSHstart68=rwSLstart68=NA_I;
/*DP68_END*/
   pSH=false; pSHtop=NA_D; pSHbar=NA_I; pSHbase=NA_D; pSHext=false; pSHorig=NA_D; lastSHt=NA_I;
   pSL=false; pSLbot=NA_D; pSLbar=NA_I; pSLbase=NA_D; pSLext=false; pSLorig=NA_D; lastSLt=NA_I;
   pSHout=false; pSLout=false; rwSHout=false; rwSLout=false;
   sh.Clear(); sl.Clear(); rsh.Clear(); rsl.Clear();
   rwSH=false; rwSHtop=NA_D; rwSHbar=NA_I; rwSHbase=NA_D;
   rwSL=false; rwSLbot=NA_D; rwSLbar=NA_I; rwSLbase=NA_D;
   mTrend=0;
   mH=NA_D; mHBar=NA_I; mHOn=false;
   mL=NA_D; mLBar=NA_I; mLOn=false;
   exLvl=NA_D; exBar=NA_I;
   idLvl=NA_D; idBar=NA_I; idLine=""; idLbl=""; idMode=0;
   aBar=NA_I; aLvl=NA_D;
   circHiBar=NA_I; circLoBar=NA_I; circHiLbl=""; circLoLbl="";
   idDoneLine=""; idDoneLbl=""; idDoneBar=NA_I; idDoneLvl=NA_D; idSwept=false;
   idRsLv134=NA_D; idRsSrc134=NA_I; idRsB134=NA_I; idRsLine134=""; idRsLbl134=""; //135 state + single active sweep reference
   idmTouchSrc132=NA_I; idmTouchAt132=0;            //132 alert-only latch
   gHP=NA_D; gHPBar=NA_I; gLP=NA_D; gLPBar=NA_I;
   ncSLb=NA_I; ncSHb=NA_I;
   mhPend=false; mhLvl=NA_D; mhBar=NA_I; mhLine=""; mhLbl=""; mhLineB1=NA_I; mhOpen=false;
   mlPend=false; mlLvl=NA_D; mlBar=NA_I; mlLine=""; mlLbl=""; mlLineB1=NA_I; mlOpen=false;
   ClearMhSeg(); ClearMlSeg();
   mhTB=NA_I; mlTB=NA_I; mhTL=""; mlTL=""; mhTLv=NA_D; mlTLv=NA_D;   // 13.41
   zBox.r=""; zBox.t=""; zOn=false; zSrch=false; zNoEx=false; zDir=0; zXB=NA_I; zTch=false; zTop=NA_D; zBot=NA_D;
   zZB=NA_I; zB0=NA_I; zTyp=0; zLimP=NA_D; zFix=false; zProv=false; zProvJ=NA_I; fpProv=false;
   eLine=""; eLbl=""; eLineB1=NA_I; eOn=false; eTch=false; eLvl=NA_D; eBar=NA_I;
   dGapOrigin19=NA_I;dGapDir19=0;ArrayResize(dGapTop19,0);ArrayResize(dGapBot19,0);
   dBox.r=""; dBox.t=""; dOn=false; dTch=false; dTop=NA_D; dBot=NA_D; dX=NA_I; dBorn=NA_I; zBorn=NA_I; dStr=true; ePoolN=0; ePoolVerA120=-1; ePoolVerB120=-1; ePoolDir120=0; dScan=false; dgK=NA_I; dcOk=false;
   zLogK=-2; zTB=NA_I; dTB=NA_I; eTB=NA_I; dpExChk=false;
   ArrayResize(snap,0);
   monthlySeen81=false;
   kP=-1; kS=-1; primSeen=false; prevPrimSeen=false; prevHTm=0; idDP=NA_D; idDead=false;
   tDir=0; tB=NA_I; tLvl=NA_D; tFar=NA_D; tNear=NA_D; tKind=""; tArmT=0;
   for(int r358=0;r358<2;r358++) { rxTop358[r358]=NA_D; rxBot358[r358]=NA_D; rxExt358[r358]=NA_D; rxBorn358[r358]=NA_I; rxDir358[r358]=0; }
   tX=NA_D; tXB=NA_I; tX0B=NA_I; tFull=false; usedZ=NA_D; usedD=NA_D; usedF=NA_D; tRef=NA_D; tRefT=0; usedL=NA_D; usedX=NA_D;
   dbgPrevId=NA_D;
   cntN=-1; cntIdB=NA_I; prvIdL=NA_D; prvIdB=NA_I; cxOn=false; cxFrom=-1; cxTo=-1; cxIdB=NA_I; zHit=false; rxLeg=false; rxOwner89=NULL; rxKind89=-1; rxTop89=NA_D; rxBot89=NA_D; trgCH=false; trgMaj=false; histReset34=false; chFloorB=NA_I; lbUpB=NA_I; lbDnB=NA_I; dupOk=false; trgFrom=NA_I; bosG=false; majBrk=false;
   pmH=NA_D; pmL=NA_D; pmhL=NA_D; pmlL=NA_D; tChL=NA_D; mIdEx=NA_I; mIdN=-1; mIdO=NA_I;
   trSum=0; trCnt=0; atrRma=NA_D; atrV=0;
   trgAny=false; rpA=NA_I; rpX=NA_I; rpB=NA_I; rpP=NA_D;   // 2.47
   SaveT(trB);                           // 2.46 ماشه دوم = حالت خالی
   SaveT(trC);                           // 2.70 ماشه سوم = حالت خالی
   for(int r82=0;r82<3;r82++) {SaveT(parked82[r82]);secondary82[r82]=false;bk101On[r82]=false;} //101
   ArrayResize(ckP,0); ArrayResize(ckC,0);
   ArrayResize(spL0,0); ArrayResize(spL1,0); ArrayResize(spL2,0);   // 2.72
   FlipClr();                            // 2.89
   brkLv=NA_D;                           // 2.90
  }
//--- 2.46 ذخیره/بازیابی وضعیت ماشه
void CTsmcEngine::SaveT(TTrg &o)
  {
   o.proof9=tProof9;o.ownerTF9=tOwnerTF9;o.sourceCut9=tSourceCut9;o.touch9=tTouch9;
   o.tDir=tDir; o.tB=tB; o.tArmT_i=tArmT_i; o.tLvl=tLvl; o.tFar=tFar; o.tNear=tNear; o.tKind=tKind; o.tArmT=tArmT;
   o.tX=tX; o.tXB=tXB; o.tX0B=tX0B; o.tFull=tFull; o.usedZ=usedZ; o.usedD=usedD; o.usedF=usedF; o.tRef=tRef; o.tRefT=tRefT; o.usedL=usedL; o.usedX=usedX;
   o.kP=kP; o.kS=kS; o.primSeen=primSeen; o.prevPrimSeen=prevPrimSeen; o.justSw=justSw; o.prevHTm=prevHTm; o.tChL=tChL;
  }
void CTsmcEngine::LoadT(const TTrg &o)
  {
   tProof9=o.proof9;tOwnerTF9=o.ownerTF9;tSourceCut9=o.sourceCut9;tTouch9=o.touch9;
   tDir=o.tDir; tB=o.tB; tArmT_i=o.tArmT_i; tLvl=o.tLvl; tFar=o.tFar; tNear=o.tNear; tKind=o.tKind; tArmT=o.tArmT;
   tX=o.tX; tXB=o.tXB; tX0B=o.tX0B; tFull=o.tFull; usedZ=o.usedZ; usedD=o.usedD; usedF=o.usedF; tRef=o.tRef; tRefT=o.tRefT; usedL=o.usedL; usedX=o.usedX;
   kP=o.kP; kS=o.kS; primSeen=o.primSeen; prevPrimSeen=o.prevPrimSeen; justSw=o.justSw; prevHTm=o.prevHTm; tChL=o.tChL;
  }

//+------------------------------------------------------------------+
//| [3.1] رسم                                                         |
//+------------------------------------------------------------------+
//75 Drawing diagnostics only: never a market/POI/order invalidation or account reset.
void CTsmcEngine::DrawFault75(const string site,const string why,const int b1,const int b2,const int error)
  {
   if(drawWarn75<2147483647) drawWarn75++;
   if(drawWarn75>8 && drawWarn75%256!=0) return;
   int layer=isMin?((srcP!=NULL && srcP.isMin)?2:1):0;
   PrintFormat("TrueSMC DRAW75_REJECT | site=%s why=%s tf=%s layer=%d pfx=%s cur=%d sizeT=%d b1=%d b2=%d idBar=%d exBar=%d error=%d count=%d state=UNCHANGED",
               site,why,tfNm,layer,pfx,cur,ArraySize(T),b1,b2,idBar,exBar,error,drawWarn75);
  }
bool CTsmcEngine::DrawCheck75(const string site,const int b1,const int b2,const double y1,const double y2)
  {
   int n=ArraySize(T);
   // Check EVERY index BEFORE reading T. Allocated forming/future slots are NOT anchors.
   if(cur<0 || cur>=n || b1<0 || b2<0 || b1>=n || b2>=n || b1>cur || b2>cur)
     {DrawFault75(site,"INDEX_OR_FUTURE",b1,b2,0);return false;}
   if(T[b1]<=0 || T[b2]<=0)
     {DrawFault75(site,"TIME",b1,b2,0);return false;}
   if(IsNa(y1) || IsNa(y2) || !MathIsValidNumber(y1) || !MathIsValidNumber(y2))
     {DrawFault75(site,"PRICE",b1,b2,0);return false;}
   return true;
  }
string CTsmcEngine::Level(int b1,int b2,double y,ENUM_LINE_STYLE s,color c)
  {
   if(!draw) return "";
   if(!DrawCheck75("Level",b1,b2,y,y)) return "";
   if(SameMaj(y)) return "";
   string n=NewName();
   if(!ObjectCreate(0,n,OBJ_TREND,0,T[b1],y,T[b2],y)) {DrawFault75("Level.create","OBJECT_CREATE",b1,b2,GetLastError());return "";}
   ObjectSetInteger(0,n,OBJPROP_COLOR,c);
   ObjectSetInteger(0,n,OBJPROP_STYLE,s);
   ObjectSetInteger(0,n,OBJPROP_WIDTH,1);
   ObjectSetInteger(0,n,OBJPROP_RAY_RIGHT,false);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,n,OBJPROP_BACK,true);
   return n;
  }
// متن چسبیده به خط: سطح سقف → بالای خط | سطح کف → زیر خط
string CTsmcEngine::Text(int b1,int b2,double y,string t,bool isHigh,color c)
  {
   if(!draw) return "";
   if(!DrawCheck75("Text",b1,b2,y,y)) return "";
   if(SameMaj(y)) return "";
   int m=(int)MathRound((b1+b2)/2.0);
   //--- 2.17 مینور: نزدیک خط IDM/ENG ماژور → متن سر راست خط مینور تا هر دو نام خوانده شوند
   bool shift=NearMaj(y);
   if(shift) m=b2;
   if(!DrawCheck75("Text.mid",m,m,y,y)) return "";
   string n=NewName();
   if(!ObjectCreate(0,n,OBJ_TEXT,0,T[m],y)) {DrawFault75("Text.create","OBJECT_CREATE",b1,b2,GetLastError());return "";}
   ObjectSetString(0,n,OBJPROP_TEXT,t);
   ObjectSetInteger(0,n,OBJPROP_COLOR,c);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE,st.fontSize);
   ObjectSetInteger(0,n,OBJPROP_ANCHOR,shift?(isHigh?ANCHOR_RIGHT_LOWER:ANCHOR_RIGHT_UPPER):(isHigh?ANCHOR_LOWER:ANCHOR_UPPER));
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
   return n;
  }
string CTsmcEngine::Circle(int b,double y)
  {
   if(!draw || !st.showCirc) return "";
   if(!DrawCheck75("Circle",b,b,y,y)) return "";
   string n=NewName();
   if(!ObjectCreate(0,n,OBJ_TEXT,0,T[b],y)) {DrawFault75("Circle.create","OBJECT_CREATE",b,b,GetLastError());return "";}
   ObjectSetString(0,n,OBJPROP_TEXT,"●");
   ObjectSetInteger(0,n,OBJPROP_COLOR,st.circCol);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE,st.fontSize+8);
   ObjectSetInteger(0,n,OBJPROP_ANCHOR,ANCHOR_CENTER);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
   return n;
  }
// [3.1.0] منحنی انتقال/سویپ: دو پاره‌خط با رأس در وسط (قوس ساده)
void CTsmcEngine::Curve(int b1,double y1,int b2,double y2,bool isUp)
  {
   if(!draw || !st.showCurve) return;
   if(!DrawCheck75("Curve",b1,b2,y1,y2)) return;
   double yMid=isUp?MathMax(y1,y2)+1.5*atrV:MathMin(y1,y2)-1.5*atrV;
   int m=(int)MathRound((b1+b2)/2.0);
   if(!DrawCheck75("Curve.mid",m,m,yMid,yMid)) return;
   string n1=NewName(),n2=NewName();
   if(!ObjectCreate(0,n1,OBJ_TREND,0,T[b1],y1,T[m],yMid)) {DrawFault75("Curve.create1","OBJECT_CREATE",b1,b2,GetLastError());return;}
   if(!ObjectCreate(0,n2,OBJ_TREND,0,T[m],yMid,T[b2],y2)) {ObjectDelete(0,n1);DrawFault75("Curve.create2","OBJECT_CREATE",b1,b2,GetLastError());return;}
   ObjectSetInteger(0,n1,OBJPROP_COLOR,st.curvCol); ObjectSetInteger(0,n2,OBJPROP_COLOR,st.curvCol);
   ObjectSetInteger(0,n1,OBJPROP_STYLE,STYLE_DOT);  ObjectSetInteger(0,n2,OBJPROP_STYLE,STYLE_DOT);
   ObjectSetInteger(0,n1,OBJPROP_SELECTABLE,false); ObjectSetInteger(0,n2,OBJPROP_SELECTABLE,false);
  }
// [3.1.1] خط IDM زنده: از کندل IDM تا کندل فعلی
void CTsmcEngine::IdmLive(string &ln,string &lb,int b,double y,bool isHigh)
  {
   if(!draw) return;
   if(!DrawCheck75("IdmLive",b,cur,y,y)) return;

   // 145: live-IDM handles can outlive their chart objects after a history/priority
   // purge. A non-empty name is NOT proof that the object still exists.
   bool lineAlive=(ln!="" && ObjectFind(0,ln)>=0);
   bool labelAlive=(lb!="" && ObjectFind(0,lb)>=0);
   if(!lineAlive)
     {
      if(labelAlive) ObjectDelete(0,lb);
      ln=""; lb="";
      ln=Level(b,cur,y,st.solid,st.majCol);
      if(ln!="") lb=Text(b,cur,y,st.txtIDM,isHigh,st.majCol);
      if(ln=="" || ObjectFind(0,ln)<0 || lb=="" || ObjectFind(0,lb)<0)
         DrawFault75("IdmLive.rebuild","OBJECT_MISSING_AFTER_CREATE",b,cur,0);
      return;
     }

   if(!ObjectMove(0,ln,0,T[b],y) || !ObjectMove(0,ln,1,T[cur],y))
     {
      ObjectDelete(0,ln); if(labelAlive) ObjectDelete(0,lb);
      ln=""; lb="";
      ln=Level(b,cur,y,st.solid,st.majCol);
      if(ln!="") lb=Text(b,cur,y,st.txtIDM,isHigh,st.majCol);
      return;
     }

   int m=(int)MathRound((b+cur)/2.0);
   if(!labelAlive) lb=Text(b,cur,y,st.txtIDM,isHigh,st.majCol);
   else
     {
      if(!ObjectMove(0,lb,0,T[m],y))
        { ObjectDelete(0,lb); lb=Text(b,cur,y,st.txtIDM,isHigh,st.majCol); }
      if(lb!="") ObjectSetInteger(0,lb,OBJPROP_ANCHOR,isHigh?ANCHOR_LOWER:ANCHOR_UPPER);
     }
  }

//+------------------------------------------------------------------+
//| [3.2] پایین‌ترین/بالاترین از fromBar تا اکنون (تساوی → قدیمی‌تر)   |
//+------------------------------------------------------------------+
void CTsmcEngine::Lowest(int fromBar,double &v,int &b)
  {
   v=L[cur]; b=cur;
   int span=MathMin(cur-fromBar,4999);
   for(int off=1; off<=span; off++)
      if(L[cur-off]<=v) { v=L[cur-off]; b=cur-off; }
  }
void CTsmcEngine::Highest(int fromBar,double &v,int &b)
  {
   v=H[cur]; b=cur;
   int span=MathMin(cur-fromBar,4999);
   for(int off=1; off<=span; off++)
      if(H[cur-off]>=v) { v=H[cur-off]; b=cur-off; }
  }
// [3.6] بازه a..b (شامل هر دو)؛ تساوی → جدیدتر
void CTsmcEngine::LowRange(int a,int b,double &v,int &bb)
  {
   v=NA_D; bb=NA_I;
   int o1=MathMax(cur-b,0), o2=MathMin(cur-a,4999);
   for(int off=o1; off<=o2; off++)
     {
      int k=cur-off; if(k<0) break;
      if(IsNa(v) || L[k]<v) { v=L[k]; bb=k; }
     }
  }
void CTsmcEngine::HighRange(int a,int b,double &v,int &bb)
  {
   v=NA_D; bb=NA_I;
   int o1=MathMax(cur-b,0), o2=MathMin(cur-a,4999);
   for(int off=o1; off<=o2; off++)
     {
      int k=cur-off; if(k<0) break;
      if(IsNa(v) || H[k]>v) { v=H[k]; bb=k; }
     }
  }
// [3.4] آخرین سوینگ با afterBar < کندل ≤ beforeBar
void CTsmcEngine::LastSwing(CPool &pl,int afterBar,int beforeBar,double &p,int &b)
  {
   p=NA_D; b=NA_I;
   for(int i=pl.Size()-1; i>=0; i--)
     {
      int bi=pl.b[i];
      if(bi<=beforeBar && bi>afterBar && bi>b && pl.c[i]<=cur)
        { p=pl.p[i]; b=bi; } //374 formation chronology, never future receipts
     }
  }
// [3.7] کاندید IDM: سوینگ‌های کامل‌شده بعد از کندل lo
void CTsmcEngine::CandSwing(CPool &pl,int lo,int aB,bool isHigh,double &cP,int &cB)
  {
   cP=NA_D; cB=NA_I;
   for(int k=0; k<pl.Size(); k++)
     {
      int bi=pl.b[k]; double v=pl.p[k];
      if(bi<=lo || bi<=cB || bi>=cur || pl.c[k]<=bi || pl.c[k]>cur) continue;
      //374 Major retains its completed-pool and continuation-close gates.
      // Chronology replaces the old price-depth/newExt ranking; validity stays.
      if(!MinIdmFull355(bi,v,isHigh,cur)) continue;
      cP=v; cB=bi;
     }
  }

//+------------------------------------------------------------------+
//| [4] یک کندل بسته‌شده                                              |
//+------------------------------------------------------------------+
void CTsmcEngine::Step(const int i)
  {
   long objectStart48=objN;int trendStart48=mTrend;
   priorityStepFloor86=objN; //86 freeze BEFORE this bar can create/promote any drawing
   cur=i;
   if(st.dgA>0) st.debug=draw && T[i]>=st.dgA;   // 2.94 یک گزینه عیب‌یابی: از این زمان همه لاگ‌ها
   //--- ATR(14) به روش RMA (فقط برای ارتفاع قوس منحنی)
   double tr=(i==0)?H[i]-L[i]:MathMax(H[i],C[i-1])-MathMin(L[i],C[i-1]);
   if(trCnt<14) { trSum+=tr; trCnt++; if(trCnt==14) atrRma=trSum/14.0; }
   else atrRma=(atrRma*13.0+tr)/14.0;
   atrV=IsNa(atrRma)?tr:atrRma;
   if(i==0) { rHi=H[0]; rLo=L[0]; rBar=0; TradeOriginCommit357(0); SnapOut(0); return; }   // [4] مقداردهی اولیه
   //132 start-of-bar live touched-IDM state: the SAME predicate CTsmcScob::Snap uses for vIdD (3.09).
   int    rsDir134=mTrend;
   bool   rsConf134=(mTrend==-1 && mLOn) || (mTrend==1 && mHOn);
   double rsLv134=(rsConf134 && !IsNa(idDoneLvl) && !idDead)?idDoneLvl:NA_D;
   int    rsSrc134=idDoneBar;
   evBullBOS=false; evBullCH=false; evBearBOS=false; evBearCH=false; evIDM=false; evIdmT=false; rst=false;
   brkLv=NA_D;                           // 2.90
   trgMaj=false; histReset34=false; majBrk=false;
   //--- 2.30 سطوح ماژور قبل از شکست این کندل (برای هم‌ترازی مینور)
   pmH=mH; pmL=mL; pmhL=mhPend?mhLvl:NA_D; pmlL=mlPend?mlLvl:NA_D;
   Layer1(i);
   //--- 2.70 ساب‌مینور: نقطه بررسی شماره اشیاء (والد بعد از همین کندل ↔ فرزند قبل از آن) برای ③
   if(isMin && srcP!=NULL && srcP.isMin)
     {
      int nc=ArraySize(ckP);
      if(nc==0 || ckP[nc-1]!=srcP.objN) { ArrayResize(ckP,nc+1); ArrayResize(ckC,nc+1); ckP[nc]=srcP.objN; ckC[nc]=objN; }
     }
   //--- [10.1] 2.11 مینور: BOS/CH ماژور → مینور تمام | بدون مینور → جستجوی Ch.i خلاف ماژور
   //     2.70 ساب‌مینور: «ماژور» = مینور (srcP) — شکست مینور یا شکست ماژور → ساب‌مینور تمام
   if(isMin && srcP!=NULL)
     {
      //--- 2.14 CH ماژور از ماشه HTF = نقطه شروع ساختار → قبل از آن هیچ مینوری نمی‌ماند
      if(srcP.trgMaj)
        {
         tradeCut9=srcP.tradeCut9; // inherited root invalidation includes every minor/subminor source
         tProof9=false;
         histReset34=srcP.histReset34; //34 only validated root MAJOR HTF POI CH authorizes deleting history
         HistoryPurge32(histReset34);
         FlipClr(!histReset34);            // source retirement unchanged; drawing exception propagated ALL3
         Terminate("شروع ساختار ماژور از ماشه HTF");
         trgMaj=true;                     // 2.70 زنجیره‌ای → ساب‌مینور هم همه را پاک می‌کند
        }
      //--- 2.30 شکست ماژور: اول شکست/گرب همین کندل مینور رسم می‌شود، بعد مینور تمام (پایین Step)
      //     2.70 srcP.majBrk = شکست ماژور برای ساب‌مینور (مینور همین کندل تمام شد)
      else if(srcP.evBullBOS || srcP.evBullCH || srcP.evBearBOS || srcP.evBearCH || (srcP.isMin && (srcP.majBrk || srcP.rst))) majBrk=true;
      //--- 2.70 ساختار مرجع تمام شده (مثلاً مینور با پاک‌سازی 2.64) → ساب‌مینور هم تمام
      else if(srcP.mTrend==0) { if(mTrend!=0) Terminate("ساختار مرجع تمام شد"); }
      //--- 2.79 IDM مرجع همین کندل تاچ شد (لگ تأیید شد) و مینور هم‌جهت مرجع است → پولبک شروع می‌شود:
      //     مینور هم‌جهت تمام (اگر مینور پولبکی 2.64 در انتظار بود → کامل پاک)، و Ch.i از نحوه تاچ IDM:
      //     Close پشت IDM → Ch.i خلاف جهت (②) | فقط گرب سایه‌ای → ماشه IDM و شکست نزدیک‌ترین سوینگ
      else if(srcP.evIdmT && mTrend!=0 && mTrend==srcP.mTrend)
        {
         if(cxOn) { brkL=""; brkT=""; Purge(cxFrom,-1); cxOn=false; }
         Terminate("2.79 IDM مرجع تاچ شد → مینور هم‌جهت تمام");
         MinorStart(i);
        }
      else if(mTrend==0)
        {
         //--- 14.242 ساب‌مینور فقط درون محدوده ساختار مینور خلاف‌جهت ساخته می‌شود: اگر مینور هم‌جهت ماژور (PRO) است و
         //    لگ ماژور IDM ندارد، پولبک لگ ماژور = ساختار مینور (Ch.i) است نه ساب‌مینور (Ch.ii) → اینجا شروع نمی‌شود
         bool blkSub=(srcP.isMin && srcP.srcP!=NULL && !srcP.srcP.isMin && srcP.mTrend!=0 && srcP.mTrend==srcP.srcP.mTrend
                      && IsNa(srcP.srcP.idLvl) && !(srcP.srcP.mTrend==1?srcP.srcP.mHOn:srcP.srcP.mLOn));
         if(!blkSub) MinorStart(i);
        }
      //--- 14.242 مینور هم‌جهت ماژور (PRO) در لگ ماژورِ بدون IDM: پولبک لگ ماژور درون محدوده ماژور = Ch.i مینور خلاف‌جهت
      //    (قبلاً مینور PRO مانع می‌شد و پولبک به ساب‌مینور می‌رسید). پایان PRO + شروع Ch.i مثل مسیر 2.79
      else if(!srcP.isMin && mTrend==srcP.mTrend && IsNa(srcP.idLvl) && !(srcP.mTrend==1?srcP.mHOn:srcP.mLOn) && MinorStart(i,true))
        {
         Terminate("14.242 پولبک لگ ماژور بدون IDM → مینور هم‌جهت تمام");
         MinorStart(i);
        }
      //--- 3.14 لگ ماژور بدون IDM: مینور خلاف جهت از اکستریم ماژور؛ IDM ماژور ساخته شد → همه مینورهای خلاف جهت این لگ پاک
      if(mTrend!=0 && mTrend==-srcP.mTrend && cntN>=0 && cntIdB==NA_I && !srcP.isMin && srcP.idBar!=NA_I && (srcP.mTrend==1?!srcP.mHOn:!srcP.mLOn))
        {
         //32 A reference IDM appearing is NOT a triggered CH or a native break.
         // Keep the current structure/sources; only update the reference observation.
         cntIdB=srcP.idBar;
        }
      //--- 2.41 مینور خلاف جهتی که به IDM ماژور نرسید: IDM ماژور به سوینگ جدید رفت → پاک
      //    2.64 شامل ادامه PRO آن هم می‌شود (cxTo=-1 → تا آخر) + مینور تمام
      //         بعد از تاچ IDM ماژور (conf) دیگر پاک نمی‌شود → هر مینوری می‌ماند
      if(cxOn)
        {
         int D=srcP.mTrend;
         bool conf=(D==1)?srcP.mHOn:srcP.mLOn;
         if(srcP.trgMaj || majBrk || D==0 || conf) cxOn=false;   // 2.81 بعد از ماشه PRO (zHit) هم پاک‌سازی
         else if(srcP.idBar!=NA_I && srcP.idBar!=cxIdB)
           {
            //32 Reference IDM replacement alone cannot erase or terminate an own-layer structure.
            cxIdB=srcP.idBar;
            if(st.debug) /*P294*/{if(TsLogAllowed(2,0)) PrintFormat("%s[%s] IDM مرجع به سوینگ جدید (%s) رفت؛ بدون CH ماشه‌دار، ساختار و تاریخچه حفظ شد",st.tag,Tm(i),Tm(srcP.idBar));}
           }
        }
     }
   trgCH=false; brkL=""; brkT=""; trgFrom=NA_I;
   int  tBefore=mTrend;
   long nBefore=objN;
   //--- [9.2] ماشه تایم‌فریم بالاتر (بعد از لایه ۱ و قبل از لایه ۲، مثل Pine)
   //     مینور: «تایم‌فریم بالاتر» = ساختار ماژور همین تایم‌فریم → Ch.i در جهت ماژور (PRO)
   TSnap h; bool ok=false; string nm="";
   ObserveMonthly81(i); //81 shared monthly-zone latch BEFORE major/.i/.ii trigger routes
   trgSfx=""; trgAny=false;
   trgProof9=false;trgSourceCut9=0;trgTouch9=0;trgKind9="";trgLevel9=0;
   trgOwnerLayer6=-1;trgOwnerClose6=0;mtfOwner6=NULL;trgOwner6=NULL; // CH6 clear per Step, no stale trigger receipt
   //--- 2.80 کندل شکست مرجع: ماشه‌ای که از قبل مسلح بود هنوز می‌تواند همین کندل Ch بدهد
   if(!majBrk || tDir!=0) { MtfPre(i,h,ok,nm); if(ok) Trigger(i,h,nm); }
   //--- 2.46 ماشه دوم (فقط ماژور): نقدینگی/نواحی ساختار مینور تایم‌فریم بالاتر، مثل نواحی ماژور HTF
   if(!isMin && srcPm!=NULL && !trgAny)
     {
      TTrg a; SaveT(a); LoadT(trB);
      CTsmcEngine *p0=srcP,*s0=srcS;
      srcP=srcPm; srcS=srcSm; trgSfx=".i";
      TSnap hm; bool okm=false; string nmm="";
      MtfPre(i,hm,okm,nmm);
      if(okm && hm.arm)                    // 2.74 ساختار منبع منتظر Ch در جهت مرجع → منبع ماشه نیست
        {
         if(tDir!=0 && st.debug) /*P294*/{if(TsLogAllowed(2,1)) PrintFormat("[%s] 2.74 لغو ماشه %s.i: ساختار مینور %s ماشه PRO فعال دارد",Tm(i),tKind,nmm);}
         tDir=0; okm=false;
        }
      if(okm) Trigger(i,hm,nmm);
      srcP=p0; srcS=s0; trgSfx="";
      SaveT(trB);
      LoadT(a);
      if(trgAny) tDir=0;                  // CH از مینور HTF آمد → ماشه اول هم تمام
     }
   //--- 2.70 ماشه سوم (فقط ماژور): نقدینگی/نواحی ساختار ساب‌مینور تایم‌فریم بالاتر (برچسب .ii)
   if(!isMin && srcPs!=NULL && !trgAny)
     {
      TTrg a; SaveT(a); LoadT(trC);
      CTsmcEngine *p0=srcP,*s0=srcS;
      srcP=srcPs; srcS=srcSs; trgSfx=".ii";
      TSnap hs; bool oks=false; string nms="";
      MtfPre(i,hs,oks,nms);
      if(oks && hs.arm)                    // 2.74 ساختار منبع منتظر Ch در جهت مرجع → منبع ماشه نیست
        {
         if(tDir!=0 && st.debug) /*P294*/{if(TsLogAllowed(2,2)) PrintFormat("[%s] 2.74 لغو ماشه %s.ii: ساختار ساب‌مینور %s ماشه PRO فعال دارد",Tm(i),tKind,nms);}
         tDir=0; oks=false;
        }
      if(oks) Trigger(i,hs,nms);
      srcP=p0; srcS=s0; trgSfx="";
      SaveT(trC);
      LoadT(a);
      if(trgAny) { tDir=0; trB.tDir=0; }  // CH از ساب‌مینور HTF آمد → ماشه اول و دوم هم تمام
     }
   if(trgAny) {tDir=0;trB.tDir=0;trC.tDir=0;tProof9=false;trB.proof9=false;trC.proof9=false;ClearSourceArms82();} // L9 no older alternate arm survives the reset
   Layer2(i);
   HistoryStep24(); //24 snapshot completed drawing handles BEFORE Layer3, never a trade receipt
   //--- 14.252 ثبت کندل آخرین شکست (BOS/CH) هر جهت؛ ساختار تازه‌ی خلاف‌جهت نمی‌تواند سقف/کفی را که قبل از این شکست بوده «اکستریم ساختار» بگیرد
   if(evBullBOS || evBullCH) lbUpB=i;
   if(evBearBOS || evBearCH) lbDnB=i;
   //--- [10.2] تغییر جهت مینور با ساختار خودش (نه ماشه)
   //     خلاف ماژور → COUNTER: اشیاء از اینجا به بعد با Ch.i بعدی PRO پاک می‌شوند
   //     2.12 در جهت ماژور: IDM ماژور تاچ شده (سقف/کف ساختار معلوم) → PRO و COUNTER پاک (به‌جز Ch.i همین کندل)
   //     2.64 IDM ماژور تاچ نشده → مینور ادامه دارد؛ اگر IDM ماژور به سوینگ جدید برود، کل مینورهای پولبک پاک (2.41)
   if(isMin && srcP!=NULL && mTrend!=tBefore && !trgCH && !majBrk)
     {
      rxLeg=false; rxOwner89=NULL; rxKind89=-1; rxTop89=NA_D; rxBot89=NA_D; // 14.249 تغییر جهت با ساختار خودش (نه ماشه) → دیگر منشأ واکنشی نیست
      int D=srcP.mTrend;
      if(D!=0 && mTrend==-D) { if(cntN<0) { cntN=nBefore; cntIdB=srcP.idBar; } }   // 2.83
      else if(D!=0 && mTrend==D)
        {
         bool conf=(D==1)?srcP.mHOn:srcP.mLOn;
         if(conf) cntN=-1;                 // 2.15 شکست سقف/کف ساختار مینور → ساختارهای قبلی می‌مانند
         else
           {
            //--- 2.64 قبل از تاچ IDM ماژور: مینور ادامه دارد (لگ PRO با IDM.i)
            long c0=cntN; cntN=-1;
            if(c0>=0)                       // 2.81 بدون شرط zHit (2.42 برای این حالت حذف)
              {
               if(!cxOn) { cxFrom=c0; cxIdB=cntIdB; }   // 2.83 IDM مرجع لحظه شروع COUNTER (نه لحظه Ch)
               cxOn=true; cxTo=-1;
              }
            if(st.debug) /*P294*/{if(TsLogAllowed(2,3)) PrintFormat("%s[%s] 2.64 %s در جهت ماژور قبل از تاچ IDM ماژور → مینور ادامه دارد",st.tag,Tm(i),st.txtCH);}
           }
        }
      else cntN=-1;
     }
   if(st.debug) Debug(i);
   else if(draw && (evBullBOS || evBullCH || evBearBOS || evBearCH))   // 14.24 لاگ تشخیصی: چرا این CH/BOS خورد
      /*P294*/{if(TsLogAllowed(2,4)) PrintFormat("TrueSMC CHDBG | %s %s %s %s | روند بعد=%d | ماشه tDir=%d نوع=%s IDM=%s | سطح شکست=%s منشأ=%s اکستریم گرب=%s | %s",Tm(i),(evBullCH||evBearCH)?"CH":"BOS",(evBullBOS||evBullCH)?"صعودی":"نزولی",isMin?((srcP!=NULL && srcP.isMin)?"ساب‌مینور":"مینور"):"ماژور",mTrend,tDir,tKind,IsNa(idLvl)?"-":DoubleToString(idLvl,_Digits),IsNa(brkLv)?"-":DoubleToString(brkLv,_Digits),trgCH?"ماشه":"ساختار",(tXB!=NA_I && tXB>=0)?Tm(tXB):"-",trgSfx);}
   if(st.showEX) Layer3(i);
   PoiGapCapture64(); //64 detect peer changes occurring AFTER this layer searched
   FlipSync60(i); //60 AFTER final native structure; private receipts belong to this exact leg
   Flip(i);                              // 2.89 ماژول ۸ — فلیپ زون (بعد از ساختار و نواحی همین کندل)
   HistoryCapture32();                    //32 first-touch/fixed drawing handles, never trade sources
   if(draw && st.dgA>0 && T[i]>=st.dgA) Diag(i);   // 2.93/2.94
   if(isMin && majBrk) { Terminate("شکست ماژور"); zHit=false; }
   if(isMin && srcP!=NULL && srcP.trgMaj) zHit=false;
   if(evBullBOS || evBearBOS || evBullCH || evBearCH)
     {
      scobBreak11=CloseTime(i);
      if(TsLogAllowed(2,511)) PrintFormat("TrueSMC S11_STRUCTURE_BREAK | tf=%s minor=%d subminor=%d confirmed=%I64d bullBOS=%d bearBOS=%d bullCH=%d bearCH=%d invalidates=SCOB_ALL3_LAYERS",tfNm,(int)isMin,(int)(isMin && srcP!=NULL && srcP.isMin),(long)scobBreak11,(int)evBullBOS,(int)evBearBOS,(int)evBullCH,(int)evBearCH);
     }
   if(mTrend!=0 && (trendStart48!=mTrend || rst || trgCH)) priorityFloor48=objectStart48;
   IdmResweep134(i,rsDir134,rsLv134,rsSrc134); //134 relocated-level logic + drawing, after ALL structure work of this bar, before SnapOut/idDead update
   if(evIdmT && idDoneBar!=NA_I && !IsNa(idDoneLvl)) { idmTouchSrc132=idDoneBar; idmTouchAt132=T[i]; } //132 alert-only latch
   TradeOriginCommit357(i); //357 observer only, after ALL structural/POI/flip work
   SnapOut(i);
  }

//357 Immutable per-bar origin. Historical boxes query their discovery/formation bar,
// NEVER the latest break at the later touch/entry. No structure or chart mutations.
int CTsmcEngine::TradeOrigin357(const int b)
  {
   if(b<0 || b>cur || b>=ArraySize(tradeOrigin357)) return 0;
   return tradeOrigin357[b];
  }
void CTsmcEngine::TradeOriginCommit357(const int i)
  {
   if(i<0) return;
   int origin=(i>0)?TradeOrigin357(i-1):0;
   if(i==0) origin=0;
   else if((evBullCH || evBearCH) && !(evBullBOS || evBearBOS)) origin=1;
   else if((evBullBOS || evBearBOS) && !(evBullCH || evBearCH)) origin=2;
   else if(evBullCH || evBearCH || evBullBOS || evBearBOS) origin=0; // ambiguous: fail closed
   else if(rst || trgCH || trgAny) origin=1; // actual seeded/triggered CH, not parent trgMaj alone
   else if(mTrend==0) origin=0;
   if(ArraySize(tradeOrigin357)<=i) ArrayResize(tradeOrigin357,i+1);
   tradeOrigin357[i]=origin;
  }
