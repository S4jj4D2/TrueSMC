//+------------------------------------------------------------------+
//| TrueSMC_Scob.mqh                                                 |
//| Copyright © S4jj4D_Finance                                       |
//| ماژول ۹ — تأییدیه SCOB (Single Candle Order Block) — نسخه 3.21    |
//| 3.20 (کاربر ۴ Nov، طلا M15 17:30): باکس SC روی همان کندل(های) سازنده  |
//|       ناحیه منبع افتاد (کندل تأیید درون کندل فلیپ → مادرش = کندل فلیپ) |
//|       → دو ناحیه روی هم (SC زرد + S2D = سبز، متن «SC»+«S2D»). حالا:    |
//|       کندل SC (یا کندل IFC آن) ≤ آخرین کندل سازنده منبع → باکس SC رسم   |
//|       نمی‌شود (ناحیه منبع همان اوردربلاک است)؛ رویداد تشکیل برای ورود     |
//|       اکسپرت ثبت می‌شود (باکس = ناحیه منبع)                             |
//| 3.19 (قانون کاربر ۴ Nov): High 1 (کندلی که Close آن‌سوی Open آن SCOB |
//|       را تأیید می‌کند) هرگز از کندل‌های سازنده ناحیه منبع نیست:      |
//|       فلیپ → از کندل فلیپ تا کندل شکست + کندل خروج (IFC، محدوده فلیپ |
//|       را کامل می‌کند) | EX/MPL/DP → کندل OB + کندل خروج + کندل FVG    |
//|       High 1 باید بعد از آخرین کندل سازنده باشد؛ وگرنه منتظر High 2 بعدی |
//|       طلا M1 4 Nov 2026 ~20:00: SC نزولی روی کندلی که D2S را کامل کرد |
//| 3.18: رویداد تشکیل سطح نقدینگی منبع را هم دارد (evLv) — خروج Failed  |
//| 3.17 (قانون کاربر ۴ Nov): برخورد به فلیپ زون فعال همان موتور = ماشه   |
//|       SCOB (منبع FLIP) — مستقل از روند ساختار (فلیپ خلاف روند هم)؛   |
//|       فلیپ منبع SC را با 3.07 حذف نمی‌کند | رویداد evFl برای اکسپرت      |
//| 3.16: رویداد تشکیل نوع منبع را هم دارد: evLiq (نقدینگی / ناحیه POI)  |
//| 3.15: «رویداد تشکیل» (evOn/ev*) لحظه ساخت SC ثبت می‌شود و تا Run بعدی |
//|       می‌ماند، حتی اگر SC در همان کندل با 3.07/3.12/ساختار تازه حذف شود |
//|       → اکسپرت هیچ SCOB را از دست نمی‌دهد. تأیید هم‌کندل با شروع      |
//|       ساختار از ماشه HTF (trgMaj) هم قبل از پاک‌سازی ثبت می‌شود        |
//| 3.14: قانون 3.07 فقط وقتی فلیپ «بعد از» SC ساخته شده (کندل فلیپ ≥  |
//|       کندل SC) یا فلیپ قدیمی‌تر هم‌جهت است. فلیپ قدیمی‌تر خلاف جهت   |
//|       که کندل تأیید SCOB آن‌سوی لبه دورش بسته شد = فلیپ شکسته →      |
//|       SC می‌ماند. طلا M1 4 Nov 2026 10:21: SC صعودی ماژور (منبع DP)   |
//|       روی D2S مینور [4028.60–4030.44] حذف می‌شد، Close 4031.57       |
//| 3.13: High 1 نباید از High 2 فراتر رفته باشد (نزولی H[h1] ≤ H[h2] |
//|       | صعودی L[h1] ≥ L[h2]) — کندل قبل از ماشه که اکستریمش آن‌سوی   |
//|       High 2 است (مثل کندل شکست/خروج ناحیه) High 1 نیست → منتظر      |
//|       High 2 بعدی. طلا H4 17 Sep 2026: SC صعودی مینور روی کندل 12:00 |
//|       (Ch.i) با Low 4304.97 < Low 2 = 4351.22                      |
//| 3.12: ناحیه ساختار تازه (EX/MPL/DP) روی SC → SC حذف                  |
//| 3.11: High 1 هرگز کندل سازنده نقدینگی/ناحیه نیست | IFC فقط وقتی کندل   |
//|       SC کندل قبلش (غیرداخلی، تاچ‌نشده) را انگولف کرده؛ وگرنه کندل اصلی |
//| 3.09: گرب IDM تأییدشده/سویپ‌شده هم ماشه SCOB | گرب نقدینگی بعدی       |
//|       محدودیت Failed ناحیه منبع را دور نمی‌زند                         |
//| 3.07: فلیپ زون روی SC فعال (یا چسبیده < ۱ پیپ) → SC حذف، فلیپ می‌ماند |
//| 3.05: SC تاچ‌نشده با شکست هر سوینگ در جهتش (حتی سوینگ قبل از High 2) |
//|       یا BOS/CH هر سه ساختار حذف می‌شود                               |
//| 3.04: کندل داخلی هرگز SCOB یا High 1 نیست (مادرش جای آن) | نقطه‌چین   |
//|       Open کندل High 1 ریز و طلایی کم‌رنگ | IFC: کندل خروج = اولین    |
//|       کندل غیرداخلی (کندل‌های داخلی بین OB و خروج بی‌ارزش‌اند)         |
//| 3.03: Failed خود SC = عبور قیمت از لبه دور باکس حتی ۱ پیپ (سایه)،   |
//|       نه Close | High 1 تأیید کاربر: فقط از تاچ به بعد، با هر High 2  |
//|       تازه (ناحیه Failed نشده) جستجو از نو                            |
//| کلاس مستقل CTsmcScob: موتور TrueSMC_Engine.mqh دست نمی‌خورد؛       |
//| هر موتور نمودار (ماژور، مینور، ساب‌مینور) یک CTsmcScob دارد.       |
//|                                                                  |
//| مدل ریاضی (نزولی؛ صعودی قرینه) — فقط تایم‌فریم جاری:               |
//|  [13.2] ماشه (وضعیت ساختار در شروع کندل i، لگ نزولی mTrend=-1):     |
//|     نقدینگی: IDM (لگ باز)، ENG، سقف ساختار (سطح CH) — سایه i به سطح   |
//|              رسید؛ Close آن‌سوی سطح = Failed (ماشه نیست)               |
//|     ناحیه:   DP، EX/MPL — H[i] ≥ کف ناحیه و H[i] ≤ سقف (Failed نشده)  |
//|     POI یک تأیید؛ نقدینگی با سویپ/تأیید تازه تا ابطال معتبر تکرارپذیر است. |
//|  [13.3] در انتظار:                                                 |
//|     h2 = بیشترین High از ماشه (High 2) — با هر سقف تازه جابه‌جا      |
//|     h1 (High 1) = بالاترین سایه بین ماشه و h2 (کندل ماشه < h2)        |
//|                  یا کندل قبل از h2 / مادرش (ماشه = h2)                |
//|                  3.13: شرط H[h1] ≤ H[h2]                            |
//|     تأیید: اولین کندل c ≥ h2 با  C[c] < O[h1]                       |
//|     لغو: ناحیه منبع با سایه رد شد | نقدینگی منبع با Close رد شد |     |
//|          شکست ساختار با Close بدون تأیید | روند ساختار عوض شد         |
//|  [13.4] باکس SC: در [h2 .. c-1] بالاترین اوردربلاک معتبر:           |
//|     خروج با بدنه؛ اگر کندل خروج قبل از c است → FVG + تاچ‌نشده تا c    |
//|     اگر کندل خروج = c است → بدون FVG (مثل فلیپ، قطعی)                 |
//|     هیچ‌کدام → خود کندل c | محدوده ObZone (IFC) | خط‌چین Open کندل h1  |
//|  [13.1] SC فعال:                                                   |
//|     تاچ‌نشده + شکست سوینگ در جهت (Close) یا BOS/CH همان جهت → حذف    |
//|     تاچ (H ≥ کف باکس) → ثابت؛ واکنش = Low زیر پایین‌ترین Low از c تا تاچ  |
//|     → می‌ماند | High بالای سقف باکس (۱ پیپ کافی) بدون واکنش → Failed → حذف |
//|     نقدینگی: SC Failed شد ولی Close آن‌سوی خود نقدینگی نبود → SCOB بعدی |
//|  [13.8] 3.07 + 3.14 فلیپ روی SC → SC حذف، به‌جز فلیپ قدیمی‌تر خلاف    |
//|     جهت که Close کندل تأیید از لبه دورش گذشت (فلیپ شکسته)            |
//|  ورود (برای اکسپرت): sE1 = Close کندل تأیید | sE2 = Open کندل High 1 | |
//|     sT/sB = باکس SC | sX = High 2 | sZt/sZb = ناحیه منبع (NA = نقدینگی)                                   |
//|  تمرین (keepDel): SC حذف‌شده کم‌رنگ می‌ماند                          |
//+------------------------------------------------------------------+

class CTsmcScob
  {
public:
   CTsmcEngine      *E;                  // موتور ساختار
   CTsmcScob        *peer[3];            // SCOB موتورهای نمودار (ماژور، مینور، ساب‌مینور)
   bool              on;
   color             col;                // رنگ باکس SC
   color             lnCol;              // 3.04 رنگ نقطه‌چین Open کندل High 1
   //--- [13.0] وضعیت ساختار در شروع کندل (قبل از Step)
   int               vTr,vZDir,vZTy;
   bool              vZOn,vDOn,vEOn,vIdOn;
   double            vZt,vZb,vDt,vDb,vE,vId,vMH,vML;
   double            vIdD;               // 3.09 IDM تاچ‌شده / سویپ‌شده (لگ تأییدشده) تا Close آن‌سو
   int               vIdB,vIdDB,vEB,vDB,vZB,vMHB,vMLB;   // 3.11 کندل سازنده هر نقدینگی/ناحیه
   bool              vFOn[2];            // 3.17 فلیپ فعال در شروع کندل (0 D2S | 1 S2D)
   double            vFt[2],vFb[2];
   int               vFK[2];
   int               vFBk[2];            // 3.19 کندل شکست فلیپ (آخرین کندل سازنده فلیپ)
   double            vKZ,vKD;            // 3.12 کلید (سقف+کف) ناحیه EX/MPL و DP این موتور در شروع کندل (رسم‌شده)
   //--- [13.3] در انتظار تأیید (اندیس 0 = نزولی | 1 = صعودی)
   bool              pProof9[2]; int pTouch9[2]; datetime pCut9[2]; // actual source contact, never context
   bool              pOn[2];
   int               pTrg[2],pTrgH[2],pH2[2];   // آخرین ماشه | ماشه مرجع High 1 | کندل High 2
   bool              pLiq[2];
   int               pSrc[2];            // 3.11 کندل سازنده منبع ماشه (High 1 باید بعد از آن باشد)
   double            pLv[2],pZt[2],pZb[2];
   string            pKd[2];
   //--- [13.1] SC فعال (خروجی برای اکسپرت)
   int               sSt[2];             // 0 ندارد | 1 فعال تاچ‌نشده | 2 تاچ‌شده منتظر واکنش
   string            sR[2],sTx[2],sLn[2];
   //140 Keep every SC drawing handle for this owner until a structural break.
   // Reaction can make the SC historical (sSt=0) while the drawing remains visible.
   string            scLifeR140[],scLifeTx140[],scLifeLn140[];
   datetime          scLifeAt141[];      // SC confirmation close, used to compare cross-chain break chronology
   int               sK[2],sC[2],sH1[2],sH2[2],sTB[2];
   double            sT[2],sB[2],sE1[2],sE2[2],sX[2],sExL[2];
   bool              sLiq[2];
   int               sSrc[2];            // 3.11
   double            sZk[2][6];          // 3.12 نواحی ساختار موجود قبل از کندل تأیید (هر سه موتور) — روی هم افتادن با این‌ها مجاز
   double            sLv[2];
   double            sZt[2],sZb[2];      // 3.14 ناحیه منبع SC (NA = نقدینگی) — اکسپرت: SL پشت ناحیه منبع
   //--- 3.15 رویداد تشکیل SC در همین کندل (برای ورود اکسپرت؛ مستقل از حذف بعدی SC)
   bool              evProof9[2]; int evTouch9[2]; datetime evCut9[2]; string evKind9[2];
   int               evSource47[2];string evEvent47[2]; //47 eligibility receipt, not a drawing state
   bool              evOn[2];
   int               evC[2],evK[2];
   double            evT[2],evB[2],evX[2],evZt[2],evZb[2];
   bool              evFl[2];            // 3.17 منبع = فلیپ زون
   double            evScTop10[2],evScBot10[2]; // actual confirmed SC/IFC, independent of source/display aliases
   double            evLv[2];            // 3.18 سطح نقدینگی منبع (NA = ناحیه)
   int               vZOrigin357,vDOrigin357,vFOrigin357[2],pOrigin357[2],evOrigin357[2]; //357 trade metadata ONLY
   bool              evLiq[2];           // 3.16 منبع = نقدینگی (IDM / ENG / سقف-کف ساختار) | false = ناحیه POI
   string            sKd[2];
   //--- نواحی (سقف+کف) و نقدینگی‌هایی که ماشه SCOB شده‌اند
   double            uZ[],uL[];
   //73 POI consumption is a confirmation fact, independent of display/entry/scenario registration.
   // Stable native source identity, never top+bot; no200-item eviction, no clear on BOS/CH/End.
   string            pSourceKey73[2],usedSource73[];
   void              SourceReset73() {ArrayResize(usedSource73,0);} // full deterministic history rebuild ONLY
   int               SourceFamily73(const string kind);
   string            SourceKey73(const int family,const int d);
   bool              SourceUsed73(const string key);
   bool              SourceReady73(const int d);
   bool              SourceClaim73(const int d,const int c);

                     CTsmcScob() { E=NULL; on=true; col=C'255,245,157'; lnCol=C'214,190,110'; for(int q=0; q<3; q++) peer[q]=NULL; Clr(); EvClr(); }
   void              Clr();
   void              EvClr() { for(int d=0; d<2; d++) { evSource47[d]=-1;evEvent47[d]="";evProof9[d]=false;evTouch9[d]=NA_I;evCut9[d]=0;evKind9[d]="";evScTop10[d]=NA_D;evScBot10[d]=NA_D;evOn[d]=false; evOrigin357[d]=0; evC[d]=NA_I; evK[d]=NA_I; evT[d]=NA_D; evB[d]=NA_D; evX[d]=NA_D; evZt[d]=NA_D; evZb[d]=NA_D; evLiq[d]=false; evFl[d]=false; evLv[d]=NA_D; } }
   void              Snap();
   void              Run(const int i);
   void              InvalidateScThrough141(const datetime cut);
   int               InvalidateUntouched142(const datetime cut);

protected:
   string            Tm(const int b) { return TimeToString(E.T[b],TIME_DATE|TIME_MINUTES); }
   string            Px(const double v) { return IsNa(v)?"-":DoubleToString(v,_Digits); }
   bool              Has(double &a[],const double v);
   void              Add(double &a[],const double v);
   string            NewName() { E.objN++; return E.pfx+IntegerToString(E.objN); }
   datetime          BreakCut11()
     {
      if(E==NULL) return 0;
      datetime cut=E.scobBreak11;
      for(int q=0;q<3;q++)
        if(peer[q]!=NULL && peer[q].E!=NULL && peer[q].E.tf==E.tf && peer[q].E.scobBreak11>cut) cut=peer[q].E.scobBreak11;
      return cut;
     }
   bool              Alive(const int d) { return sR[d]!="" && ObjectFind(0,sR[d])>=0; }
   void              BoxRight(const int d,const int b2);
   void              TrackScLife140(const int d,const int c,const string r,const string tx,const string ln);
   void              RetireScLife140(const string reason,const int i);
   bool              sHid[2];                 // 12.40 باکس SC روی فلیپ‌زون → فقط نمایش مخفی (ورود برقرار)
   void              HideIfFlip(const int d);
   bool              LiquidityFailed366(const int d,const int i);
   void              RetireFailedFlips365(const int d,const int k,const int c,const double top,const double bot);
   void              End(const int d,const string why);
   void              Arm(const int d,const int i,const bool liq,const double lv,const double zt,const double zb,const string kd,const int src);
   void              Cancel(const int d,const string why);
   int               H1(const int d);
   void              Make(const int d,const int c,const int h1);
   bool              Peer(const int d,const int k);
   int               ObJ(const int i,const int brk,const bool bear);
   void              ObZone(const int i,const int j,const bool bear,double &t,double &b);
   bool              PivLeft(const int b,const bool hi);
   bool              Piv(const int b,const bool hi);
   bool              FPiv(const int b,const bool hi);
   int               Mother(const int b);           // 3.04
   int               SrcEnd(const int b,const bool fvg);   // 3.19 آخرین کندل سازنده اوردربلاک b (خروج، + FVG)
   int               Brk(const int e,const bool bear,const int org);
   void              Diag(const int i);
/*R67_OBSERVER_BEGIN*/
   void R67Pending(const int d,const string record,const string why);
   void R67Make(const int d,const int c,const int h1,const int h2,const int ob,const int exitBar,const int preIFC,const int k,const bool ifc,const double top,const double bot,const string route);
/*R67_OBSERVER_END*/

  };

//+------------------------------------------------------------------+
void CTsmcScob::Clr()
  {
   for(int d=0; d<2; d++)
     {

/*R67_OBSERVER_BEGIN*/
      R67Pending(d,"PENDING_RESET","CLR_OWNER_OR_REBUILD");
      if(E!=NULL && TsR67Ready(E.tf) && sSt[d]!=0 && E.cur>=0 && E.cur<ArraySize(E.T)) TsR67Row("ACTIVE_RESET",g_r67TF,TsR67Layer(E),d==1?1:-1,E.CloseTime(E.cur),-1,"","CLR_OWNER_OR_REBUILD",sC[d]);
/*R67_OBSERVER_END*/
      pProof9[d]=false;pTouch9[d]=NA_I;pCut9[d]=0;
      pOrigin357[d]=0; vFOrigin357[d]=0;
      pSourceKey73[d]="";
      pOn[d]=false; pTrg[d]=NA_I; pTrgH[d]=NA_I; pH2[d]=NA_I; pLiq[d]=false; pSrc[d]=NA_I; sSrc[d]=NA_I; pLv[d]=NA_D; pZt[d]=NA_D; pZb[d]=NA_D; pKd[d]="";
      sSt[d]=0; sR[d]=""; sTx[d]=""; sLn[d]=""; sK[d]=NA_I; sC[d]=NA_I; sH1[d]=NA_I; sH2[d]=NA_I; sTB[d]=NA_I;
      sT[d]=NA_D; sB[d]=NA_D; sE1[d]=NA_D; sE2[d]=NA_D; sX[d]=NA_D; sExL[d]=NA_D; sLiq[d]=false; sLv[d]=NA_D; sKd[d]=""; sZt[d]=NA_D; sZb[d]=NA_D;
     }
   ArrayResize(uZ,0); ArrayResize(uL,0);
   vTr=0; vZDir=0; vZTy=0; vZOn=false; vDOn=false; vEOn=false; vIdOn=false;
   vZt=NA_D; vZb=NA_D; vDt=NA_D; vDb=NA_D; vE=NA_D; vId=NA_D; vMH=NA_D; vML=NA_D; vIdD=NA_D;
   vZOrigin357=0; vDOrigin357=0;
   vKZ=NA_D; vKD=NA_D;
   for(int f=0; f<2; f++) { vFOn[f]=false; vFt[f]=NA_D; vFb[f]=NA_D; vFK[f]=NA_I; vFBk[f]=NA_I; }   // 3.17 / 3.19
   vIdB=NA_I; vIdDB=NA_I; vEB=NA_I; vDB=NA_I; vZB=NA_I; vMHB=NA_I; vMLB=NA_I;
  }
bool CTsmcScob::Has(double &a[],const double v)
  {
   if(IsNa(v)) return true;
   double e=_Point*0.5;
   for(int k=0; k<ArraySize(a); k++) if(MathAbs(a[k]-v)<=e) return true;
   return false;
  }
void CTsmcScob::Add(double &a[],const double v)
  {
   if(IsNa(v)) return;
   int n=ArraySize(a); ArrayResize(a,n+1); a[n]=v;
   if(n+1>200) ArrayRemove(a,0,1);
  }

//+------------------------------------------------------------------+
//| [13.0] وضعیت ساختار در شروع کندل — قبل از Step همان موتور         |
//|        (ماشه با نواحی/نقدینگی‌ای سنجیده می‌شود که روی نمودار بودند) |
//+------------------------------------------------------------------+
void CTsmcScob::Snap()
  {
   if(E==NULL) return;
   vZOrigin357=E.TradeOrigin357(E.zBorn); vDOrigin357=E.TradeOrigin357(E.dBorn);
   for(int f=0;f<2;f++) vFOrigin357[f]=E.TradeOrigin357(E.fBrk[f]);
   vTr=E.mTrend; vZDir=E.zDir; vZTy=E.zTyp;
   vZOn=E.zOn && !E.zTch && E.zBox.r!="";   vZt=E.zTop; vZb=E.zBot;
   vDOn=E.dOn && !E.dTch && E.dBox.r!="";   vDt=E.dTop; vDb=E.dBot;
   vEOn=E.eOn && !E.eTch && E.eLine!="";    vE=E.eLvl;
   bool legOpen=(E.mTrend==-1 && !E.mLOn) || (E.mTrend==1 && !E.mHOn);
   vIdOn=legOpen && !IsNa(E.idLvl) && E.idBar!=NA_I; vId=E.idLvl;
   //--- 3.09 IDM بعد از تأیید لگ (تاچ یا سویپ IDM، مثل طلا H4 16 Sep) — گرب آن هم ماشه است، تا Close آن‌سوی آن
   bool legConf=(E.mTrend==-1 && E.mLOn) || (E.mTrend==1 && E.mHOn);
   vIdD=(legConf && !IsNa(E.idDoneLvl) && !E.idDead)?E.idDoneLvl:NA_D;
   //--- سقف/کف ساختار (سطح CH) که هنوز گرب نشده
   vKZ=(E.zOn && E.zBox.r!="")?E.zTop+E.zBot:NA_D; vKD=(E.dOn && E.dBox.r!="")?E.dTop+E.dBot:NA_D;   // 3.12
   vIdB=E.idBar; vIdDB=E.idDoneBar; vEB=E.eBar; vDB=E.dX; vZB=E.zZB; vMHB=E.mHBar; vMLB=E.mLBar;   // 3.11
   //--- 3.17 فلیپ‌های فعال این موتور (فلیپ تازه همین کندل لمس حساب نمی‌شود)
   for(int f=0; f<2; f++) { vFOn[f]=(E.fSt[f]!=0 && E.fBx[f].r!="" && !E.noFlipTrade && (!g_FlipNeedBrk || E.fSB[f])); vFt[f]=E.fT[f]; vFb[f]=E.fB[f]; vFK[f]=E.fK[f]; vFBk[f]=E.fBrk[f]; }
   vMH=(E.mTrend==-1 && E.mHOn && !E.mhPend)?E.mH:NA_D;
   vML=(E.mTrend==1 && E.mLOn && !E.mlPend)?E.mL:NA_D;
   double lp47=NA_D;int lb47=-1;
   //65 IDM, like ENG/boundary, survives drawing/native-slot disappearance while its exact source stays live.
   // No first-confirmation/stop-loss watermark may consume standalone liquidity.
   if(TsScLiquidityCache47(E,SC47_IDM,lp47,lb47)) {vIdOn=true;vId=lp47;vIdB=lb47;}
   if(TsScLiquidityCache47(E,SC47_ENG,lp47,lb47)) {vEOn=true;vE=lp47;vEB=lb47;}
   if(TsScLiquidityCache47(E,SC47_BOUNDARY,lp47,lb47)) {if(E.mTrend<0) {vMH=lp47;vMHB=lb47;}else {vML=lp47;vMLB=lb47;}}
   double pt47=NA_D,pb47=NA_D;int pk47=-1;
   if(TsScPoiCache47(E,SC47_DP,pt47,pb47,pk47)) {vDOn=true;vDt=pt47;vDb=pb47;vDB=pk47;}
   if(TsScPoiCache47(E,SC47_EXTREME,pt47,pb47,pk47)) {vZOn=true;vZt=pt47;vZb=pb47;vZB=pk47;int cx47=TsScOwnerIndex47(E);int sx47=g_scContexts47[cx47].source[SC47_EXTREME];vZTy=g_scSources47[sx47].kind=="MPL"?2:1;}
   for(int f47=0;f47<2;f47++)
      if(TsScPoiCache47(E,f47==0?SC47_D2S:SC47_S2D,pt47,pb47,pk47))
        {int cx47=TsScOwnerIndex47(E),sx47=g_scContexts47[cx47].source[f47==0?SC47_D2S:SC47_S2D];vFOn[f47]=true;vFt[f47]=pt47;vFb[f47]=pb47;vFK[f47]=pk47;vFBk[f47]=g_scSources47[sx47].nativeBreak;vFOrigin357[f47]=E.TradeOrigin357(vFBk[f47]);}


  }

//+------------------------------------------------------------------+
//| [13] هر کندل — بعد از Step هر سه موتور و FlipChk                   |
//+------------------------------------------------------------------+
void CTsmcScob::Run(const int i)
  {
   if(E==NULL || !on || !E.draw || i<3) return;
   if(E.priorityRetired48==E.CloseTime(i)) {RetireScLife140("PRIORITY_RETIRE",i);Clr();EvClr();return;} //140 retire visible and fixed SC handles too
   EvClr();                               // 3.15 رویداد فقط برای همین کندل
   if(E.trgMaj)
     {
      // L9 INVALIDATE first. Retire visible/fixed SC drawings before resetting state.
      RetireScLife140("MAJOR_RESET",i);
      Clr();EvClr();return;
     }
   if(BreakCut11()>=E.T[i]+PeriodSeconds(E.tf))
     {
      // S11 all three engines have stepped BEFORE Run: a sibling break is equally binding.
      // Break wins same-bar ties. No pre-break pending setup can Make after this boundary.
      // Cancel pending candidates, but retire only never-touched SCOBs across all three layers.
      for(int d=0;d<2;d++)
        {
         if(pOn[d] && TsLogAllowed(2)) PrintFormat("TrueSMC S11_SCOB_END | tf=%s side=%d break=%I64d reason=ANY_LAYER_BOS_CH",E.tfNm,d,(long)BreakCut11());
/*R67_OBSERVER_BEGIN*/
         R67Pending(d,"PENDING_CANCEL","ANY_LAYER_BOS_CH");
/*R67_OBSERVER_END*/
         pOn[d]=false;pProof9[d]=false;pTouch9[d]=NA_I;
        }
      for(int q=0;q<3;q++) if(peer[q]!=NULL) peer[q].InvalidateUntouched142(BreakCut11());
      InvalidateUntouched142(BreakCut11());
      EvClr();return; // preserve touched SC drawings and consumed-source watermarks

     }
   bool brkU=E.evBullBOS || E.evBullCH, brkD=E.evBearBOS || E.evBearCH;
   bool dbg=E.st.debug; string tg=E.st.tag;
   // I19 Step has already failed equal/overlapping DP. Retire ONLY that DP-backed source.
   if(vDOn && E.DpGapBlocked19(vDt,vDb)) vDOn=false; // pre-Step snapshot cannot arm after failure
   for(int d=0;d<2;d++)
     {
      if(pOn[d] && pKd[d]==E.st.txtDP && E.DpGapBlocked19(pZt[d],pZb[d]))
        { Cancel(d,"DP/IDM Failed");pProof9[d]=false;pTouch9[d]=NA_I; }
      if(sSt[d]!=0 && sKd[d]==E.st.txtDP && E.DpGapBlocked19(sZt[d],sZb[d])) End(d,"DP/IDM Failed");
     }

   //--- [13.1] SC فعال: تاچ / شکست سوینگ / واکنش / Failed
   for(int d=0; d<2; d++)
     {
      if(sSt[d]==0 || i<=sC[d]) continue;
      if(!Alive(d)) { sSt[d]=0; sR[d]=""; sTx[d]=""; continue; }   // پاک‌سازی ساختار (Purge)
      bool bear=(d==0);
      bool tch=bear?E.H[i]>=sB[d]:E.L[i]<=sT[d];
      if(sSt[d]==1)
        {
         if(!tch)
           {
            //--- ① تاچ‌نشده + شکست سوینگ در جهت (با Close) → ساختار تازه (مثلاً EX.i) جایش می‌آید → SC حذف
            //    3.05 هر سوینگ (حتی قبل از High 2) که بعد از تشکیل SC با Close شکسته شود + BOS/CH هر سه ساختار
            //         طلا H1 15 Oct: SC ساب‌مینور (MPL.ii) با Ch.i مینور حذف نمی‌شد (سوینگ قبل از High 2 بود)
            int sb=Brk(i,bear,MathMax(0,sH2[d]-500));
            bool pBrk=false;
            for(int q=0; q<3; q++)
               if(peer[q]!=NULL && peer[q].E!=NULL)
                  pBrk=pBrk || (bear?(peer[q].E.evBearBOS || peer[q].E.evBearCH):(peer[q].E.evBullBOS || peer[q].E.evBullCH));
            if((bear?brkD:brkU) || pBrk || sb!=NA_I)
              {
               End(d,"شکست سوینگ");
               if(dbg) /*P294*/{if(TsLogAllowed(2,199)) PrintFormat("%s[%s] SC %s حذف ← شکست %s قبل از تاچ",tg,Tm(i),bear?"نزولی":"صعودی",
                                   sb!=NA_I?"سوینگ "+Px(bear?E.L[sb]:E.H[sb]):"ساختار");}
               continue;
              }
            BoxRight(d,i);
            continue;
           }
         //--- ② تاچ → باکس ثابت؛ اکستریم حرکت از تأیید تا تاچ = مرجع واکنش
         sSt[d]=2; sTB[d]=i; BoxRight(d,i);
         double ex=bear?E.L[sC[d]]:E.H[sC[d]];
         for(int b=sC[d]+1; b<=i; b++) ex=bear?MathMin(ex,E.L[b]):MathMax(ex,E.H[b]);
         sExL[d]=ex;
         if(dbg) /*P294*/{if(TsLogAllowed(2,200)) PrintFormat("%s[%s] SC %s [%s–%s] تاچ شد → ورود | منتظر واکنش (اکستریم %s)",tg,Tm(i),bear?"نزولی":"صعودی",Px(sB[d]),Px(sT[d]),Px(ex));}
        }
      //--- ③ 3.03 تاچ‌شده: عبور از لبه دور باکس (حتی ۱ پیپ، با سایه) بدون واکنش → Failed → حذف
      if(bear?E.H[i]>sT[d]:E.L[i]<sB[d])
        {
         bool liq=sLiq[d]; double lv=sLv[d]; string kd=sKd[d]; int tb=sTB[d];
         End(d,"Failed");
         if(dbg) /*P294*/{if(TsLogAllowed(2,201)) PrintFormat("%s[%s] SC %s بدون واکنش Failed شد (%s %s از لبه %s) → حذف",tg,Tm(i),bear?"نزولی":"صعودی",
                             bear?"سقف":"کف",Px(bear?E.H[i]:E.L[i]),Px(bear?sT[d]:sB[d]));}
         //--- ④ نقدینگی: تا Close آن‌سوی خود نقدینگی یا شکست ساختار با Close → SCOB بعدی همان نقدینگی
         if(liq && !IsNa(lv) && (bear?E.C[i]<=lv:E.C[i]>=lv) && !brkU && !brkD && E.mTrend==(bear?-1:1))
           {
            Arm(d,i,true,lv,NA_D,NA_D,kd,sSrc[d]);
            int h2=i; for(int b=(tb==NA_I?i:tb); b<=i; b++) if(bear?E.H[b]>=E.H[h2]:E.L[b]<=E.L[h2]) h2=b;
            pH2[d]=h2; pTrgH[d]=h2;
            if(dbg) /*P294*/{if(TsLogAllowed(2,202)) PrintFormat("%s[%s] نقدینگی %s %s هنوز زنده است → SCOB بعدی",tg,Tm(i),kd,Px(lv));}
           }
         continue;
        }
      //--- ⑤ واکنش: اکستریم تازه بعد از تاچ → SC ثابت می‌ماند (دیگر فعال نیست)
      if(sSt[d]==2 && (bear?E.L[i]<sExL[d]:E.H[i]>sExL[d]))
        {
         if(dbg) /*P294*/{if(TsLogAllowed(2,203)) PrintFormat("%s[%s] SC %s [%s–%s] واکنش داد → ثابت می‌ماند",tg,Tm(i),bear?"نزولی":"صعودی",Px(sB[d]),Px(sT[d]));}
         sSt[d]=0; sR[d]=""; sTx[d]=""; sLn[d]="";
        }
     }

   //--- [13.2.0] 3.17 فلیپ زون (قانون کاربر): برخورد سایه به باکس فلیپ هم‌جهت (D2S → SCOB نزولی | S2D → صعودی)
   //     بدون شرط روند ساختار | سایه از لبه دور رد شد = Failed در همان کندل → SCOB ندارد | هر فلیپ یک‌بار
   for(int d=0; d<2; d++)
     {
      bool bear=(d==0);
      if(!vFOn[d] || IsNa(vFt[d]) || IsNa(vFb[d]) || vFt[d]<=vFb[d]) continue;
      if(!(bear?E.H[i]>=vFb[d]:E.L[i]<=vFt[d])) continue;
      //--- 3.19 کندل‌های سازنده فلیپ: کندل فلیپ .. کندل شکست + کندل خروج (IFC) → High 1 فقط بعد از آن‌ها
      int fs=MathMax(vFK[d],MathMax(vFBk[d],SrcEnd(vFK[d],false)));
      if(bear?E.H[i]<=vFt[d]:E.L[i]>=vFb[d]) Arm(d,i,false,NA_D,vFt[d],vFb[d],"FLIP",fs);
      else if(dbg) /*P294*/{if(TsLogAllowed(2,204)) PrintFormat("%s[%s] فلیپ %s در همان کندل تاچ Failed شد → SCOB ندارد",tg,Tm(i),bear?"D2S":"S2D");}
     }
   //--- 3.21: منبع در انتظار را پیش از اسکن ماشه‌های همین کندل اعتبارسنجی کن.
   //     با Failed شدن منبع قبلی، انتظار آزاد می‌شود تا ماشه معتبر بعدی همین کندل
   //     (ENG / EX / MPL / DP یا نقدینگی دیگر) از دست نرود.
   for(int d=0; d<2; d++)
     {
      if(!pOn[d]) continue;
      bool bear=(d==0);
      if(pKd[d]!="FLIP" && E.mTrend!=(bear?-1:1))
        { Cancel(d,"روند ساختار عوض شد"); continue; }
      if(!IsNa(bear?pZt[d]:pZb[d]) && (bear?E.H[i]>pZt[d]:E.L[i]<pZb[d]))
        { Cancel(d,"ناحیه منبع Failed شد؛ بررسی ماشه‌های بعدی"); continue; }
      if(LiquidityFailed366(d,i))
        { Cancel(d,"نقدینگی "+pKd[d]+" با Close از اکستریم سویپ Failed شد؛ بررسی ماشه‌های بعدی"); continue; }
     }

   //--- [13.2] ماشه تازه: نواحی و نقدینگی‌ها (به ترتیب نزدیکی به قیمت → آخرین = منبع)
   for(int d=0; d<2; d++)
     {
      bool bear=(d==0); int dir=bear?-1:1;
      if(vTr!=dir || E.mTrend!=dir) continue;
      double hi=E.H[i],lo=E.L[i],cl=E.C[i];
      //--- IDM (لگ باز)
      if(vIdOn && (bear?hi>vId:lo<vId))
        {
         Add(uL,vId);
         if(bear?cl<=vId:cl>=vId) Arm(d,i,true,vId,NA_D,NA_D,E.st.txtIDM,vIdB);
         else if(dbg) /*P294*/{if(TsLogAllowed(2,205)) PrintFormat("%s[%s] %s %s با Close رد شد → SCOB ندارد",tg,Tm(i),E.st.txtIDM,Px(vId));}
        }
      //--- 3.09 IDM تأییدشده/سویپ‌شده (در روند نزولی سقف | صعودی کف)
      if(!IsNa(vIdD) && (bear?hi>vIdD:lo<vIdD))
        {
         Add(uL,vIdD);
         if(bear?cl<=vIdD:cl>=vIdD) Arm(d,i,true,vIdD,NA_D,NA_D,E.st.txtIDM,vIdDB);
         else if(dbg) /*P294*/{if(TsLogAllowed(2,206)) PrintFormat("%s[%s] %s %s با Close رد شد → SCOB ندارد",tg,Tm(i),E.st.txtIDM,Px(vIdD));}
        }
      //--- ENG
      if(vEOn && (bear?hi>vE:lo<vE))
        {
         Add(uL,vE);
         if(bear?cl<=vE:cl>=vE) Arm(d,i,true,vE,NA_D,NA_D,E.st.txtENG,vEB);
        }
      //--- DP
      if(vDOn && vZDir==dir && (bear?hi>=vDb:lo<=vDt))
        {
         if(bear?hi<=vDt:lo>=vDb) Arm(d,i,false,NA_D,vDt,vDb,E.st.txtDP,MathMax(vDB,SrcEnd(vDB,true)));   // 3.19
         else if(dbg) /*P294*/{if(TsLogAllowed(2,207)) PrintFormat("%s[%s] %s در همان کندل تاچ Failed شد → SCOB ندارد",tg,Tm(i),E.st.txtDP);}
        }
      //--- EX / MPL
      if(vZOn && vZDir==dir && (bear?hi>=vZb:lo<=vZt))
        {
         string kz=(vZTy==1)?E.st.txtEX:"MPL";
         if(bear?hi<=vZt:lo>=vZb) Arm(d,i,false,NA_D,vZt,vZb,kz,MathMax(vZB,SrcEnd(vZB,true)));   // 3.19
         else if(dbg) /*P294*/{if(TsLogAllowed(2,208)) PrintFormat("%s[%s] %s در همان کندل تاچ Failed شد → SCOB ندارد",tg,Tm(i),kz);}
        }
      //--- سقف/کف ساختار که قرار بود CH شود ولی فقط گرب شد (سایه بدون Close)
      double sv=bear?vMH:vML;
      if(!IsNa(sv) && (bear?hi>sv:lo<sv))
        {
         Add(uL,sv);
         if(bear?cl<=sv:cl>=sv) Arm(d,i,true,sv,NA_D,NA_D,bear?"سقف ساختار":"کف ساختار",bear?vMHB:vMLB);
        }
     }

   //--- [13.3] در انتظار: لغو / High 2 تازه / تأیید (Close آن‌سوی Open کندل High 1)
   for(int d=0; d<2; d++)
     {
      if(!pOn[d]) continue;
      bool bear=(d==0);
      if(pKd[d]!="FLIP" && E.mTrend!=(bear?-1:1)) { Cancel(d,"روند ساختار عوض شد"); continue; }   // 3.17 فلیپ مستقل از روند
      //--- 3.09 محدودیت ناحیه با گرب نقدینگی بعدی دور زده نمی‌شود (طلا H4 17 Sep: High 2 بالای سقف EX.i)
      if(!IsNa(bear?pZt[d]:pZb[d]) && (bear?E.H[i]>pZt[d]:E.L[i]<pZb[d])) { Cancel(d,"ناحیه منبع Failed شد"); continue; }
      if(LiquidityFailed366(d,i)) { Cancel(d,"نقدینگی "+pKd[d]+" با Close از اکستریم سویپ Failed شد"); continue; }
      if(bear?E.H[i]>E.H[pH2[d]]:E.L[i]<E.L[pH2[d]]) { pH2[d]=i; pTrgH[d]=pTrg[d]; }
      int h1=H1(d);
      if(h1!=NA_I && (bear?E.C[i]<E.O[h1]:E.C[i]>E.O[h1]))
        {
         pOn[d]=false;
         Make(d,i,h1);
         continue;
        }
      if(bear?brkD:brkU) Cancel(d,"شکست ساختار با Close بدون تأیید");
     }
   //--- [13.9] 3.12 ناحیه ساختار تازه (EX / MPL / DP هر سه موتور) که بعد از تشکیل SC ساخته شد و روی SC افتاد یا به آن
   //     چسبید (< ۱ پیپ) → SC حذف (ساختار جدید = شکست سوینگ؛ اولویت با نواحی ساختار). نواحی قدیمی‌تر (مثل ناحیه منبع) مستثنا
   //     طلا H4 7 Jul 2026: SC و EX.i مینور روی یک کندل
   for(int d=0; d<2; d++)
     {
      if(sSt[d]==0 || !Alive(d)) continue;
      bool kill=false;
      for(int q=0; q<3 && !kill; q++)
        {
         if(peer[q]==NULL || peer[q].E==NULL) continue;
         CTsmcEngine *M=peer[q].E;
         for(int z=0; z<2 && !kill; z++)
           {
            bool zon=(z==0)?(M.zOn && M.zBox.r!=""):(M.dOn && M.dBox.r!="");   // 3.12.1 نام zon (on = عضو کلاس)
            if(!zon) continue;
            double zt=(z==0)?M.zTop:M.dTop, zb=(z==0)?M.zBot:M.dBot;
            if(MathMax(sB[d]-zt,zb-sT[d])>=10*_Point) continue;            // نه روی هم، نه چسبیده
            bool old=false;
            for(int u=0; u<6; u++) if(!IsNa(sZk[d][u]) && MathAbs(sZk[d][u]-(zt+zb))<=_Point*0.5) old=true;
            if(old) continue;
            if(E.st.debug) /*P294*/{if(TsLogAllowed(2,209)) PrintFormat("%s[%s] 3.12 SC [%s–%s] روی ناحیه ساختار تازه %s [%s–%s] → SC حذف",E.st.tag,Tm(i),
                                       Px(sB[d]),Px(sT[d]),z==0?M.st.txtEX:M.st.txtDP,Px(zb),Px(zt));}
            End(d,"ناحیه ساختار");
            kill=true;
           }
        }
     }
   //--- [13.8] 3.07 فلیپ زون فعال (هر موتور، هر جهت) روی SC فعال یا چسبیده به آن (< ۱ پیپ) → SC حذف، فلیپ می‌ماند
   //     (فلیپ از شکست سوینگ ساخته می‌شود و شکست سوینگ = SC نامعتبر — قانون ۱)
   //     3.14 استثنا: فلیپ قدیمی‌تر از SC (کندل فلیپ < کندل SC) و خلاف جهت SC که Close کندل تأیید SCOB از لبه دورش
   //          گذشت = فلیپ شکسته (Failed) → SC می‌ماند. صعودی: Close > سقف D2S | نزولی: Close < کف S2D
   //          طلا M1 4 Nov 2026 10:21: SC صعودی ماژور [4026.78–4029.09] روی D2S مینور [4028.60–4030.44]، Close 4031.57
   for(int d=0; d<2; d++)
     {
      if(sSt[d]==0 || !Alive(d)) continue;
      bool kill=false;
      for(int q=0; q<3 && !kill; q++)
        {
         if(peer[q]==NULL || peer[q].E==NULL) continue;
         CTsmcEngine *M=peer[q].E;
         for(int f=0; f<2 && !kill; f++)
           {
            if(M.fSt[f]==0 || M.fBx[f].r=="") continue;
            if(M.fBx[f].b2<sK[d]) continue;                                   // هم‌زمان نیستند
            if(sKd[d]=="FLIP" && f==d) continue;                              // 3.17 فلیپ منبع (هم‌جهت) SC خودش را حذف نمی‌کند
            if(MathMax(sB[d]-M.fT[f],M.fB[f]-sT[d])>=10*_Point) continue;     // نه روی هم، نه چسبیده
            //--- 3.14 فلیپ قدیمی‌تر خلاف جهت که کندل تأیید SCOB از لبه دورش رد شد → فلیپ شکسته، مانع SC نیست
            bool older=(M.fK[f]!=NA_I && M.fK[f]<sK[d]);
            bool opp=(f!=d);                                                  // f: 0 D2S نزولی | 1 S2D صعودی (هم‌اندیس d)
            bool broke=(d==1)?(E.C[sC[d]]>M.fT[f]):(E.C[sC[d]]<M.fB[f]);
            if(older && opp && broke)
              {
               if(E.st.debug) /*P294*/{if(TsLogAllowed(2,210)) PrintFormat("%s[%s] 3.14 SC [%s–%s] روی %s قدیمی [%s–%s] که Close تأیید %s از آن گذشت → فلیپ شکسته، SC می‌ماند",
                                          E.st.tag,Tm(i),Px(sB[d]),Px(sT[d]),f==0?"D2S":"S2D",Px(M.fB[f]),Px(M.fT[f]),Px(E.C[sC[d]]));}
               continue;
              }
            if(E.st.debug) /*P294*/{if(TsLogAllowed(2,211)) PrintFormat("%s[%s] 3.07 SC [%s–%s] روی %s [%s–%s] → SC حذف، فلیپ می‌ماند",E.st.tag,Tm(i),
                                       Px(sB[d]),Px(sT[d]),f==0?"D2S":"S2D",Px(M.fB[f]),Px(M.fT[f]));}
            End(d,"فلیپ زون");
            kill=true;
           }
        }
     }
   if(E.st.dgA>0 && E.T[i]>=E.st.dgA) Diag(i);
  }

//+------------------------------------------------------------------+
//| [13.2.1] ماشه → در انتظار (اگر از قبل در انتظار است، همان ادامه دارد) |
//+------------------------------------------------------------------+
void CTsmcScob::Arm(const int d,const int i,const bool liq,const double lv,const double zt,const double zb,const string kd,const int src)
  {
   bool bear=(d==0);
   int family73=SourceFamily73(kd);
   if(family73==0 || liq!=(family73<=3)) return; // SC/unknown NEVER a source, even on display-only engines
   string offered73=liq?"":SourceKey73(family73,d);
   if(!liq && (offered73=="" || SourceUsed73(offered73))) return;

   if(!TsScNativeSourceAvailable47(E,kd,bear?-1:1,zt,zb,lv)) return;
   if(!liq && pOn[d] && !pLiq[d] && pZt[d]==zt && pZb[d]==zb) return; //47 preserve original touch/confirmation chronology
   if(liq && pOn[d] && pLiq[d] && pLv[d]==lv) return; //47 continue existing native confirmation; a new event may arm after Make
   //--- 3.09 نقدینگی آن‌سوی ناحیه منبع (ناحیه در همین کندل Failed) → در انتظار تازه از همین کندل
   if(pOn[d] && liq && !IsNa(bear?pZt[d]:pZb[d]) && (bear?E.H[i]>pZt[d]:E.L[i]<pZb[d])) pOn[d]=false;
   if(!pOn[d]) { pSourceKey73[d]="";pOn[d]=true; pH2[d]=i; pTrgH[d]=i; pZt[d]=NA_D; pZb[d]=NA_D; pLv[d]=NA_D; }
   else if(bear?E.H[i]>E.H[pH2[d]]:E.L[i]<E.L[pH2[d]]) { pH2[d]=i; pTrgH[d]=i; }
   pProof9[d]=(liq?(!IsNa(lv) && lv>0 && (bear?E.H[i]>lv:E.L[i]<lv) && (bear?E.C[i]<=lv:E.C[i]>=lv))
                    :(!IsNa(zt) && !IsNa(zb) && zt>zb && zb>0 && E.H[i]>=zb && E.L[i]<=zt && (bear?E.H[i]<=zt:E.L[i]>=zb)));
   pTouch9[d]=i;pCut9[d]=E.tradeCut9;
   pTrg[d]=i;
   if(pH2[d]==i) pTrgH[d]=i;
   if(!liq) pSourceKey73[d]=offered73; // retained POI constraint survives a later liquidity label
   pLiq[d]=liq; pKd[d]=kd; pSrc[d]=src;   // 3.11
   if(liq) pLv[d]=lv;                     // 3.09 نقدینگی داخل ناحیه: محدودیت ناحیه می‌ماند
   else { pZt[d]=zt; pZb[d]=zb; pLv[d]=NA_D; }
   //357 A zone-backed SC inherits that zone, even if confirmation is after BOS.
   // A standalone liquidity SC is classified when confirmed (no source POI to inherit).
   if(!liq) pOrigin357[d]=(kd=="FLIP")?vFOrigin357[d]:((kd==E.st.txtDP)?vDOrigin357:vZOrigin357);
   else if(IsNa(pZt[d]) || IsNa(pZb[d])) pOrigin357[d]=0;

/*R67_OBSERVER_BEGIN*/
   R67Pending(d,"SWEEP_ARM","NATIVE_ARM_COMPLETED");
/*R67_OBSERVER_END*/
   if(E.st.debug) /*P294*/{if(TsLogAllowed(2,212)) PrintFormat("%s[%s] ماشه SCOB %s ← %s %s",E.st.tag,Tm(i),bear?"نزولی":"صعودی",kd,
                              liq?Px(lv):"["+Px(zb)+"–"+Px(zt)+"]");}
  }
void CTsmcScob::Cancel(const int d,const string why)
  {
/*R67_OBSERVER_BEGIN*/
   R67Pending(d,"PENDING_CANCEL",why);
/*R67_OBSERVER_END*/

   pOn[d]=false;
   if(E.st.debug) /*P294*/{if(TsLogAllowed(2,213)) PrintFormat("%s[%s] SCOB %s در انتظار لغو ← %s",E.st.tag,Tm(E.cur),d==0?"نزولی":"صعودی",why);}
  }
//--- [13.3.1] High 1: بالاترین سایه از کندل ماشه تا قبل از High 2 | ماشه = High 2 → کندل قبل (مادرش)
//     3.13 شرط ریاضی: High 1 فراتر از High 2 نیست (نزولی H[h1] ≤ H[h2] | صعودی L[h1] ≥ L[h2])
int CTsmcScob::H1(const int d)
  {
   bool bear=(d==0);
   int h2=pH2[d], t=pTrgH[d];
   int sb=pSrc[d];                               // 3.11 کندل سازنده نقدینگی/ناحیه — High 1 نمی‌تواند خودش یا قبل از آن باشد
   if(h2==NA_I) return NA_I;
   int r=NA_I;
   if(t!=NA_I && t<h2)
     {
      //--- 3.04 کندل داخلی هرگز High 1 نیست → فقط کندل‌های غیرداخلی؛ نتیجه داخلی → مادرش
      int best=NA_I;
      for(int b=t; b<=h2-1; b++)
        {
         if(Mother(b)!=b || (sb!=NA_I && b<=sb)) continue;
         if(best==NA_I || (bear?E.H[b]>=E.H[best]:E.L[b]<=E.L[best])) best=b;
        }
      if(best!=NA_I) r=best;
      else
        {
         int mt=Mother(t);
         r=(sb!=NA_I && mt<=sb)?NA_I:mt;
        }
     }
   else
     {
      if(h2-1<1) return NA_I;
      int mp=Mother(h2-1);                       // کندل قبل از High 2 یا مادرش
      if(sb!=NA_I && mp<=sb)
        {
         if(E.st.debug) /*P294*/{if(TsLogAllowed(2,214)) PrintFormat("%s[%s] 3.11 کندل قبل از High 2 (%s) همان کندل %s است → High 1 نیست، منتظر High 2 بعدی",
                                    E.st.tag,Tm(E.cur),Tm(mp),pKd[d]);}
         return NA_I;
        }
      r=mp;
     }
   //--- 3.13 High 1 آن‌سوی High 2 (مثلاً کندل شکست/خروج ناحیه قبل از برخورد) → High 1 نیست، منتظر High 2 بعدی
   if(r!=NA_I && (bear?E.H[r]>E.H[h2]:E.L[r]<E.L[h2]))
     {
      if(E.st.debug && E.cur==h2)
         /*P294*/{if(TsLogAllowed(2,215)) PrintFormat("%s[%s] 3.13 کندل %s (%s %s) از High 2 %s فراتر است → High 1 نیست، منتظر High 2 بعدی",E.st.tag,Tm(E.cur),Tm(r),
                     bear?"سقف":"کف",Px(bear?E.H[r]:E.L[r]),Px(bear?E.H[h2]:E.L[h2]));}
      return NA_I;
     }
   return r;
  }
//--- 3.19 آخرین کندل سازنده اوردربلاک (فلیپ / EX / MPL / DP) با کندل b:
//     خروج = اولین کندل غیرداخلی بعد از b (3.04؛ محدوده IFC را کامل می‌کند) | fvg → + کندل بعدی (FVG)
//     هیچ‌وقت بعد از کندل جاری نیست | b نامعتبر → NA_I
int CTsmcScob::SrcEnd(const int b,const bool fvg)
  {
   if(b==NA_I || b<0) return NA_I;
   int last=E.cur;
   int r=b+1;
   while(r<=last && E.H[r]<=E.H[b] && E.L[r]>=E.L[b]) r++;
   if(r>last) return last;
   if(fvg) r++;
   return MathMin(r,last);
  }
//--- 3.04 مادر کندل b: قدیمی‌ترین کندلی که همه کندل‌های بعدش تا b درونش هستند (b غیرداخلی → خودش)
int CTsmcScob::Mother(const int b)
  {
   int mm=b; double bH=E.H[b],bL=E.L[b];
   for(int q=b-1; q>=MathMax(1,b-30); q--)
     {
      if(E.H[q]>=bH && E.L[q]<=bL) mm=q;
      bH=MathMax(bH,E.H[q]); bL=MathMin(bL,E.L[q]);
     }
   return mm;
  }

//+------------------------------------------------------------------+
//| [13.4] ساخت SC در کندل تأیید c                                    |
//+------------------------------------------------------------------+
void CTsmcScob::Make(const int d,const int c,const int h1)
  {
   if(!pProof9[d] || pCut9[d]!=E.tradeCut9 || pTouch9[d]<0 || pTouch9[d]>c
      || E.T[pTouch9[d]]+PeriodSeconds(E.tf)<=E.tradeCut9
      || E.T[pTouch9[d]]+PeriodSeconds(E.tf)<=BreakCut11()) return;

   if(!SourceReady73(d)) {Cancel(d,"SOURCE73_CONSUMED_OR_INVALID_KIND");return;}
   bool bear=(d==0);
   if(!TsScNativeSourceAvailable47(E,pKd[d],bear?-1:1,pZt[d],pZb[d],pLv[d])) return;
   int h2=pH2[d];
   int k=NA_I; double zt=NA_D,zb=NA_D;
   //--- بالاترین اوردربلاک معتبر از High 2 تا قبل از کندل تأیید
   for(int b=h2; b<=c-1; b++)
     {
      if(Mother(b)!=b) continue;                 // 3.04 کندل داخلی هرگز SCOB نیست
      int j=ObJ(b,c,bear);
      if(j==NA_I) continue;
      double t=E.H[b],bt=E.L[b];                 // 3.11 IFC فقط با قانون زیر (کندل SC کندل قبلش را انگولف کرده)
      if(k==NA_I || (bear?t>=zt:bt<=zb)) { k=b; zt=t; zb=bt; }
     }

/*R67_OBSERVER_BEGIN*/
   int r67_ob=k,r67_exit=NA_I;
   if(TsR67Ready(E.tf) && k!=NA_I) r67_exit=ObJ(k,c,bear);
/*R67_OBSERVER_END*/
   //--- نبود → خود کندلی که آن‌سوی Open کندل High 1 بسته شد (حالت دوکندلی؛ 3.04 داخلی → مادرش)
   if(k==NA_I) { k=Mother(c); zt=E.H[k]; zb=E.L[k]; }
   //--- 3.11 IFC (قانون کاربر، نزولی؛ صعودی قرینه): سقف کندل SC بالاتر از کندل قبلش p، p غیرداخلی،
   //     کندل SC کندل p را انگولف کرده (کف پایین‌تر هم)، و p بعد از کندل SC تا تأیید تاچ نشده
   //     → باکس = کل کندل p + سایه کندل SC (ورود بهینه‌تر) | وگرنه همان کندل اصلی SC

/*R67_OBSERVER_BEGIN*/
   int r67_preIFC=k;
/*R67_OBSERVER_END*/
   bool ifc=false;
   int p=k-1;
   if(p>=1 && Mother(p)==p && (bear?(E.H[k]>E.H[p] && E.L[k]<E.L[p]):(E.L[k]<E.L[p] && E.H[k]>E.H[p])))
     {
      bool tch=false;
      for(int q=k+1; q<=c && !tch; q++) if(bear?E.H[q]>=E.L[p]:E.L[q]<=E.H[p]) tch=true;
      if(!tch) { ifc=true; if(bear) zb=E.L[p]; else zt=E.H[p]; k=p; }
     }
   evScTop10[d]=zt;evScBot10[d]=zb; // capture actual box BEFORE 3.20 source/display substitution
   //--- 3.20 کندل SC (یا IFC آن) جزو کندل‌های سازنده ناحیه منبع است → همان ناحیه منبع؛ باکس دوم رسم نمی‌شود
   //     تأیید SCOB رخ داده → رویداد تشکیل (ورود اکسپرت) با باکس = ناحیه منبع
   if(pSrc[d]!=NA_I && k<=pSrc[d])
     {

/*R67_OBSERVER_BEGIN*/
      R67Make(d,c,h1,h2,r67_ob,r67_exit,r67_preIFC,k,ifc,zt,zb,"SOURCE_DISPLAY_ALIAS");
/*R67_OBSERVER_END*/
      if(!SourceClaim73(d,c)) {Cancel(d,"SOURCE73_ALREADY_CONFIRMED");return;}
      bool zn=!IsNa(pZt[d]) && !IsNa(pZb[d]);
      evOn[d]=true; evC[d]=c; evK[d]=k;
      evProof9[d]=pProof9[d];evTouch9[d]=pTouch9[d];evCut9[d]=pCut9[d];evKind9[d]=pKd[d];
      evT[d]=zn?pZt[d]:E.H[c]; evB[d]=zn?pZb[d]:E.L[c];
      evX[d]=bear?E.H[h2]:E.L[h2]; evZt[d]=pZt[d]; evZb[d]=pZb[d]; evLiq[d]=pLiq[d]; evFl[d]=(pKd[d]=="FLIP"); evLv[d]=pLv[d]; evOrigin357[d]=(!IsNa(pZt[d]) && !IsNa(pZb[d]))?pOrigin357[d]:E.TradeOrigin357(c);
      if(E.st.debug) /*P294*/{if(TsLogAllowed(2,216)) PrintFormat("%s[%s] 3.20 SC %s روی کندل %s = کندل سازنده %s → باکس دوم رسم نمی‌شود (تأیید برای ورود ثبت شد)",
                                 E.st.tag,Tm(c),bear?"نزولی":"صعودی",Tm(k),pKd[d]);}
      return;
     }
   if(Peer(d,k))
     {
/*R67_OBSERVER_BEGIN*/
      R67Make(d,c,h1,h2,r67_ob,r67_exit,r67_preIFC,k,ifc,zt,zb,"PEER_SUPPRESSED_NO_EVENT");
/*R67_OBSERVER_END*/

      if(E.st.debug) /*P294*/{if(TsLogAllowed(2,217)) PrintFormat("%s[%s] SC کندل %s روی SC ساختار دیگر → رسم نمی‌شود",E.st.tag,Tm(c),Tm(k));}
      return;
     }

/*R67_OBSERVER_BEGIN*/
   R67Make(d,c,h1,h2,r67_ob,r67_exit,r67_preIFC,k,ifc,zt,zb,"NORMAL_NATIVE_EVENT");
/*R67_OBSERVER_END*/
   if(!SourceClaim73(d,c)) {Cancel(d,"SOURCE73_ALREADY_CONFIRMED");return;}
   RetireFailedFlips365(d,k,c,zt,zb); //365 before drawing/hiding this confirmation
   //--- هر جهت یک SC فعال: تاچ‌نشده قبلی حذف | تاچ‌شده قبلی ثابت می‌ماند
   if(sSt[d]==1) End(d,"SC تازه");
   else if(sSt[d]==2) { sSt[d]=0; sR[d]=""; sTx[d]=""; sLn[d]=""; }
   //--- باکس + متن SC
   string r=NewName(), tx=NewName();
   ObjectCreate(0,r,OBJ_RECTANGLE,0,E.T[k],zt,E.T[c],zb);
   ObjectSetInteger(0,r,OBJPROP_COLOR,col);
   ObjectSetInteger(0,r,OBJPROP_FILL,true);
   ObjectSetInteger(0,r,OBJPROP_BACK,true);
   ObjectSetInteger(0,r,OBJPROP_SELECTABLE,false);
   ObjectCreate(0,tx,OBJ_TEXT,0,E.T[(int)MathRound((k+c)/2.0)],(zt+zb)/2.0);
   ObjectSetString(0,tx,OBJPROP_TEXT,"SC");
   ObjectSetInteger(0,tx,OBJPROP_COLOR,E.st.poiTxt);
   ObjectSetInteger(0,tx,OBJPROP_FONTSIZE,E.st.fontSize);
   ObjectSetInteger(0,tx,OBJPROP_ANCHOR,ANCHOR_CENTER);
   ObjectSetInteger(0,tx,OBJPROP_SELECTABLE,false);
   //--- 3.04 نقطه‌چین ریز و کم‌رنگ Open کندل High 1 (سطح تکمیل = ورود دوم) — با خطوط مینور قاطی نشود
   string ln=NewName();
   ObjectCreate(0,ln,OBJ_TREND,0,E.T[h1],E.O[h1],E.T[c],E.O[h1]);
   ObjectSetInteger(0,ln,OBJPROP_COLOR,lnCol);   // طلایی کم‌رنگ هم‌خانواده باکس SC (نه رنگ ساختار)
   ObjectSetInteger(0,ln,OBJPROP_STYLE,STYLE_DOT);
   ObjectSetInteger(0,ln,OBJPROP_WIDTH,1);
   ObjectSetInteger(0,ln,OBJPROP_RAY_RIGHT,false);
   ObjectSetInteger(0,ln,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,ln,OBJPROP_BACK,true);
   TrackScLife140(d,c,r,tx,ln);
   sSt[d]=1; sR[d]=r; sTx[d]=tx; sLn[d]=ln; sHid[d]=false;
   for(int q=0; q<3; q++)                   // 3.12 نواحی ساختار پیش از این کندل
     {
      bool ok=peer[q]!=NULL;
      sZk[d][2*q]  =ok?peer[q].vKZ:NA_D;
      sZk[d][2*q+1]=ok?peer[q].vKD:NA_D;
     }
   sK[d]=k; sC[d]=c; sH1[d]=h1; sH2[d]=h2; sTB[d]=NA_I;
   sT[d]=zt; sB[d]=zb; sE1[d]=E.C[c]; sE2[d]=E.O[h1]; sX[d]=bear?E.H[h2]:E.L[h2]; sExL[d]=NA_D;
   sLiq[d]=pLiq[d]; sLv[d]=pLv[d]; sKd[d]=pKd[d]; sSrc[d]=pSrc[d];
   sZt[d]=pZt[d]; sZb[d]=pZb[d];            // 3.14 ناحیه منبع (نقدینگی → NA)
   HideIfFlip(d); //365 THIS SC geometry/source, never stale previous-slot coordinates
   //--- 3.15 رویداد تشکیل (اکسپرت در همین کندل وارد می‌شود، حتی اگر SC بلافاصله حذف شود)
   evOn[d]=true; evC[d]=c; evK[d]=k; evT[d]=zt; evB[d]=zb; evX[d]=sX[d]; evZt[d]=pZt[d]; evZb[d]=pZb[d]; evLiq[d]=pLiq[d]; evFl[d]=(pKd[d]=="FLIP"); evLv[d]=pLv[d]; evOrigin357[d]=(!IsNa(pZt[d]) && !IsNa(pZb[d]))?pOrigin357[d]:E.TradeOrigin357(c);
   evProof9[d]=pProof9[d];evTouch9[d]=pTouch9[d];evCut9[d]=pCut9[d];evKind9[d]=pKd[d];
   if(E.st.debug) /*P294*/{if(TsLogAllowed(2,218)) PrintFormat("%s[%s] SC %s ← کندل %s%s [%s–%s] | High 2 %s (%s) | High 1 %s Open %s | منبع %s | ورود: Close %s / Open %s / باکس",
                              E.st.tag,Tm(c),bear?"نزولی":"صعودی",Tm(k),ifc?" (IFC)":"",Px(zb),Px(zt),Px(sX[d]),Tm(h2),Tm(h1),Px(E.O[h1]),pKd[d],
                              Px(E.C[c]),Px(E.O[h1]));}
  }
//366 Once a valid liquidity sweep is armed, High2 is its invalidation extreme.
// A close through the old liquidity INSIDE that sweep candle is not a new failure.
// Source POI/FLIP far-edge checks remain unchanged. No rearming a failed extreme.
bool CTsmcScob::LiquidityFailed366(const int d,const int i)
  {
   if(IsNa(pLv[d])) return false;
   double limit=pLv[d];
   //47 strict own-level close invalidates liquidity; sweep extreme is NOT its failure level.
   return d==0?E.C[i]>limit:E.C[i]<limit;
  }
//365 retire only older, overlapping, independently-failed opposite flips.
// No new confirmation, future-bar inspection, or deletion of a valid flip.
void CTsmcScob::RetireFailedFlips365(const int d,const int k,const int c,const double top,const double bot)
  {
   if(E==NULL || c<0 || c>E.cur || c>=ArraySize(E.C)) return;
   bool independent=pKd[d]!="FLIP" && (pLiq[d] || (!IsNa(pZt[d]) && !IsNa(pZb[d]) && pZt[d]>pZb[d]));
   double close=E.C[c];
   for(int q=0;q<3;q++)
     {
      CTsmcScob *P=peer[q];if(P==NULL || P.E==NULL) continue;
      CTsmcEngine *M=P.E;
      if(M.tf!=E.tf) continue; // indices comparable only within one timeframe
      for(int f=0;f<2;f++)
        {
         if(M.fSt[f]==0 || M.fBx[f].r=="") continue;
         if(!TsScobRetiresFlip365(d,k,c,top,bot,independent,f,M.fK[f],M.fBrk[f],M.fBx[f].b2,M.fT[f],M.fB[f],close,10*_Point)) continue;
         if(TsLogAllowed(2,490)) PrintFormat("TrueSMC SC_FLIP_RETIRE365 | scTF=%s scSource=%s side=%d scBar=%s confirmed=%s flipLayer=%s fixed=0 flipK=%d flipBreak=%d close=%.8f flipTop=%.8f flipBot=%.8f reason=OLDER_OPPOSITE_FLIP_FAILED_BY_CONFIRMATION_CLOSE",E.tfNm,pKd[d],d,Tm(k),Tm(c),M.st.tag,M.fK[f],M.fBrk[f],close,M.fT[f],M.fB[f]);
         M.ScobRetireFlip365(f);
        }
      for(int x=ArraySize(M.fxR)-1;x>=0;x--)
        {
         if(!TsScobRetiresFlip365(d,k,c,top,bot,independent,M.fxD[x],M.fxK[x],M.fxBk[x],M.fxE[x],M.fxTp[x],M.fxBt[x],close,10*_Point)) continue;
         if(TsLogAllowed(2,490)) PrintFormat("TrueSMC SC_FLIP_RETIRE365 | scTF=%s scSource=%s side=%d scBar=%s confirmed=%s flipLayer=%s fixed=1 flipK=%d flipBreak=%d close=%.8f flipTop=%.8f flipBot=%.8f reason=OLDER_OPPOSITE_FLIP_FAILED_BY_CONFIRMATION_CLOSE",E.tfNm,pKd[d],d,Tm(k),Tm(c),M.st.tag,M.fxK[x],M.fxBk[x],close,M.fxTp[x],M.fxBt[x]);
         if(!M.HistoryKept24(M.fxR[x])) ObjectDelete(0,M.fxR[x]);
         if(!M.HistoryKept24(M.fxT[x])) ObjectDelete(0,M.fxT[x]);
         M.FixDel(x); //33 public history query; no protected Del access; source still retired
        }
     }
  }
//--- SC هم‌کندل و هم‌جهت در موتور دیگر نمودار (ماژور زودتر پردازش می‌شود → ساختار بالاتر می‌ماند)
bool CTsmcScob::Peer(const int d,const int k)
  {
   for(int q=0; q<3; q++)
     {
      CTsmcScob *P=peer[q];
      if(P==NULL || P==GetPointer(this)) continue;
      if(P.sSt[d]!=0 && P.sK[d]==k) return true;
     }
   return false;
  }
//--- 12.40 SC که ≥ ۳۰٪ ارتفاعش روی فلیپ‌زون زنده (هر تایم‌فریم نمودار) افتاده → فقط فلیپ دیده شود
void CTsmcScob::HideIfFlip(const int d)
 {
  if(sSt[d]==0 || sR[d]=="" || sHid[d]) return;
  double h=sT[d]-sB[d]; if(h<=0) return;
  for(int q=0; q<3; q++)
    {
     CTsmcScob *P=peer[q];
     if(P==NULL) continue;
     CTsmcEngine *M=P.E;
     if(M==NULL) continue;
     for(int f=0; f<2; f++)
       {
        if(M.fSt[f]==0 || M.fBx[f].r=="") continue;
        double ft=M.fT[f], fb=M.fB[f];
        if(IsNa(ft) || IsNa(fb) || ft<=fb) continue;
        if(M.fBx[f].b2<sK[d]) continue;
        double ov=MathMin(sT[d],ft)-MathMax(sB[d],fb);
        if(ov<=0.3*h) continue;
        ObjectSetInteger(0,sR[d],OBJPROP_COLOR,clrNONE);
        ObjectSetInteger(0,sR[d],OBJPROP_FILL,false);
        if(sTx[d]!="") ObjectSetString(0,sTx[d],OBJPROP_TEXT," ");
        if(sLn[d]!="") ObjectSetInteger(0,sLn[d],OBJPROP_COLOR,clrNONE);
        sHid[d]=true;
        return;
       }
    }
 }
void CTsmcScob::BoxRight(const int d,const int b2)
  {
   if(sR[d]=="") return;
   HideIfFlip(d);
   ObjectMove(0,sR[d],1,E.T[b2],sB[d]);
   ObjectMove(0,sR[d],0,E.T[sK[d]],sT[d]);
   ObjectMove(0,sTx[d],0,E.T[(int)MathRound((sK[d]+b2)/2.0)],(sT[d]+sB[d])/2.0);
  }
//140 Record the chart objects independently of live SC state. In particular, the
// reaction path deliberately sets sSt=0 and clears sR/sTx/sLn while leaving the
// yellow box as history; that drawing must still be removable on the next BOS/CH.
void CTsmcScob::TrackScLife140(const int d,const int c,const string r,const string tx,const string ln)
  {
   int n=ArraySize(scLifeR140);
   ArrayResize(scLifeR140,n+1); ArrayResize(scLifeTx140,n+1); ArrayResize(scLifeLn140,n+1); ArrayResize(scLifeAt141,n+1);
   scLifeR140[n]=r; scLifeTx140[n]=tx; scLifeLn140[n]=ln;
   scLifeAt141[n]=(E!=NULL && c>=0 && c<ArraySize(E.T))?E.CloseTime(c):0;
  }
//140 Remove every SC created by this owner since its last structural reset. Native
// engine Step/PoiPublish precedes SCOB::Run and owns EX/MPL calculation and drawing.
// This is a handoff, not an SC-shaped substitute or a duplicate POI rectangle.
void CTsmcScob::RetireScLife140(const string reason,const int i)
  {
   int n=ArraySize(scLifeR140),removed=0;
   for(int q=0;q<n;q++)
     {
      if(scLifeR140[q]!="" && ObjectFind(0,scLifeR140[q])>=0) {ObjectDelete(0,scLifeR140[q]);removed++;}
      if(scLifeTx140[q]!="" && ObjectFind(0,scLifeTx140[q])>=0) {ObjectDelete(0,scLifeTx140[q]);removed++;}
      if(scLifeLn140[q]!="" && ObjectFind(0,scLifeLn140[q])>=0) {ObjectDelete(0,scLifeLn140[q]);removed++;}
     }
   ArrayResize(scLifeR140,0); ArrayResize(scLifeTx140,0); ArrayResize(scLifeLn140,0); ArrayResize(scLifeAt141,0);
   // Also remove any live handle not yet represented in the ledger (defensive recovery).
   for(int d=0;d<2;d++)
     {
      if(sR[d]!="" && ObjectFind(0,sR[d])>=0) {ObjectDelete(0,sR[d]);removed++;}
      if(sTx[d]!="" && ObjectFind(0,sTx[d])>=0) {ObjectDelete(0,sTx[d]);removed++;}
      if(sLn[d]!="" && ObjectFind(0,sLn[d])>=0) {ObjectDelete(0,sLn[d]);removed++;}
      sSt[d]=0;sR[d]="";sTx[d]="";sLn[d]="";sHid[d]=false;
     }
   string poi="SEARCH_EX_MPL"; int born=-1;
   if(E!=NULL && E.zOn && !E.zSrch && E.zBox.r!="" && E.zTyp==1 && E.zTop>E.zBot && E.zBorn==i)
     {poi="EX_READY_NATIVE_CURRENT_BAR";born=E.zBorn;}
   else if(E!=NULL && E.zOn && !E.zSrch && E.zBox.r!="" && E.zTyp==2 && E.zTop>E.zBot && E.zBorn==i)
     {poi="MPL_READY_NATIVE_CURRENT_BAR";born=E.zBorn;}
   if(E!=NULL && TsLogAllowed(1,540))
      PrintFormat("TrueSMC S140_SC_BREAK_HANDOFF | tf=%s owner=%s at=%s reason=%s removed=%d next=%s poiBorn=%d nativeTop=%.8f nativeBot=%.8f duplicateDraw=0",
                  E.tfNm,E.st.tag,(i>=0 && i<ArraySize(E.T))?TimeToString(E.CloseTime(i),TIME_DATE|TIME_MINUTES):"-",reason,removed,poi,born,E.zTop,E.zBot);
  }

//141 A confirmed break in the Entry chain can invalidate a Structure-chain SC
//even though the two chains own different prefixes and CTsmcScob peer arrays.
//Chronology is strict: drawings born after the propagated cut remain untouched.
void CTsmcScob::InvalidateScThrough141(const datetime cut)
  {
   if(E==NULL || cut<=0) return;
   for(int d=0;d<2;d++)
     {
      if(sSt[d]!=0 && sC[d]>=0 && sC[d]<ArraySize(E.T) && E.CloseTime(sC[d])<=cut)
         End(d,"CROSS_CHAIN_BOS_CH");
      if(pOn[d] && pTouch9[d]>=0 && pTouch9[d]<ArraySize(E.T) && E.CloseTime(pTouch9[d])<=cut)
        {Cancel(d,"CROSS_CHAIN_BOS_CH");pProof9[d]=false;pTouch9[d]=NA_I;}
     }
   int n=ArraySize(scLifeR140),w=0,removed=0;
   for(int q=0;q<n;q++)
     {
      bool old=(q<ArraySize(scLifeAt141) && scLifeAt141[q]>0 && scLifeAt141[q]<=cut);
      if(old)
        {
         if(scLifeR140[q]!="" && ObjectFind(0,scLifeR140[q])>=0) {ObjectDelete(0,scLifeR140[q]);removed++;}
         if(scLifeTx140[q]!="" && ObjectFind(0,scLifeTx140[q])>=0) {ObjectDelete(0,scLifeTx140[q]);removed++;}
         if(scLifeLn140[q]!="" && ObjectFind(0,scLifeLn140[q])>=0) {ObjectDelete(0,scLifeLn140[q]);removed++;}
         continue;
        }
      if(w!=q) {scLifeR140[w]=scLifeR140[q];scLifeTx140[w]=scLifeTx140[q];scLifeLn140[w]=scLifeLn140[q];scLifeAt141[w]=scLifeAt141[q];}
      w++;
     }
   ArrayResize(scLifeR140,w);ArrayResize(scLifeTx140,w);ArrayResize(scLifeLn140,w);ArrayResize(scLifeAt141,w);
   if(removed>0 && TsLogAllowed(1,541))
      PrintFormat("TrueSMC S141_SC_CROSSCHAIN_INVALIDATE | owner=%s pfx=%s cut=%s removed=%d source=ENTRY_CHAIN_STRUCTURAL_BREAK futureSC=KEEP",
                  E.st.tag,E.pfx,TimeToString(cut,TIME_DATE|TIME_MINUTES),removed);
  }

int CTsmcScob::InvalidateUntouched142(const datetime cut)
  {
   if(E==NULL || cut<=0) return 0;
   int removed=0;
   for(int d=0;d<2;d++)
     {
      // The contractual target: a valid SC which has NEVER been touched (state 1).
      if(sSt[d]!=1 || sC[d]<0 || sC[d]>=ArraySize(E.T) || E.CloseTime(sC[d])>cut) continue;
      string r=sR[d],tx=sTx[d],ln=sLn[d];
      if(r!="" && ObjectFind(0,r)>=0) {ObjectDelete(0,r);removed++;}
      if(tx!="" && ObjectFind(0,tx)>=0) {ObjectDelete(0,tx);removed++;}
      if(ln!="" && ObjectFind(0,ln)>=0) {ObjectDelete(0,ln);removed++;}
      int n=ArraySize(scLifeR140),w=0;
      for(int q=0;q<n;q++)
        {
         if(scLifeR140[q]==r) continue;
         if(w!=q) {scLifeR140[w]=scLifeR140[q];scLifeTx140[w]=scLifeTx140[q];scLifeLn140[w]=scLifeLn140[q];scLifeAt141[w]=scLifeAt141[q];}
         w++;
        }
      ArrayResize(scLifeR140,w);ArrayResize(scLifeTx140,w);ArrayResize(scLifeLn140,w);ArrayResize(scLifeAt141,w);
      sSt[d]=0;sR[d]="";sTx[d]="";sLn[d]="";sHid[d]=false;
     }
   return removed;
  }

//--- پایان SC: حالت تمرین → کم‌رنگ + دلیل | وگرنه حذف
void CTsmcScob::End(const int d,const string why)
  {
   if(sSt[d]==0) return;
/*R67_OBSERVER_BEGIN*/
   if(E!=NULL && TsR67Ready(E.tf) && E.cur>=0 && E.cur<ArraySize(E.T)) TsR67Row("ACTIVE_END",g_r67TF,TsR67Layer(E),d==1?1:-1,E.CloseTime(E.cur),-1,"",why,sC[d],0,sT[d],sB[d],sX[d],sLv[d],0,0,sKd[d]);
/*R67_OBSERVER_END*/
   if(E.st.keepDel && Alive(d))
     {
      if(sSt[d]==1) BoxRight(d,E.cur);
      ObjectSetInteger(0,sR[d],OBJPROP_COLOR,E.st.delCol);
      ObjectSetString(0,sTx[d],OBJPROP_TEXT,"SC · "+why);
      if(sLn[d]!="") ObjectSetInteger(0,sLn[d],OBJPROP_COLOR,E.st.delCol);
     }
   else
     {
      if(sR[d]!="") ObjectDelete(0,sR[d]);
      if(sTx[d]!="") ObjectDelete(0,sTx[d]);
      if(sLn[d]!="") ObjectDelete(0,sLn[d]);
     }
   sSt[d]=0; sR[d]=""; sTx[d]=""; sLn[d]="";
  }

//+------------------------------------------------------------------+
//| [13.5] اوردربلاک SC (همان قوانین ObJ / ObZone موتور)               |
//|   خروج: اولین کندل غیرداخلی j بعد از i با Close آن‌سوی کندل i        |
//|   j = کندل تأیید → قطعی بدون FVG | j قبل از تأیید → FVG + تاچ‌نشده تا تأیید |
//+------------------------------------------------------------------+
int CTsmcScob::ObJ(const int i,const int brk,const bool bear)
  {
   int j=NA_I;
   for(int b=i+1; b<=brk; b++) if(!(E.H[b]<=E.H[i] && E.L[b]>=E.L[i])) { j=b; break; }
   if(j==NA_I) return NA_I;
   if(!(bear?E.C[j]<E.L[i]:E.C[j]>E.H[i])) return NA_I;
   if(j==brk) return j;
   double fbT=MathMax(E.O[j],E.C[j]), fbB=MathMin(E.O[j],E.C[j]);
   bool fvg=bear?(MathMin(fbT,E.L[i])>MathMax(fbB,E.H[j+1])):(MathMin(fbT,E.L[j+1])>MathMax(fbB,E.H[i]));
   if(!fvg) return NA_I;
   for(int b=j+1; b<=brk; b++) if(bear?E.H[b]>=E.L[i]:E.L[b]<=E.H[i]) return NA_I;
   return j;
  }
//--- 2.88 IFC: کندل خروج بلافاصله بعد از OB سایه آن را گرفت → + سایه کندل خروج
void CTsmcScob::ObZone(const int i,const int j,const bool bear,double &t,double &b)
  {
   t=E.H[i]; b=E.L[i];
   //--- 3.04 کندل‌های بین OB و کندل خروج همه داخلی‌اند (بی‌ارزش) → j > i کافی است
   if(j>i && j<ArraySize(E.H) && (bear?E.H[j]>E.H[i]:E.L[j]<E.L[i])) { if(bear) t=E.H[j]; else b=E.L[j]; }
  }

//+------------------------------------------------------------------+
//| [13.6] شکست سوینگ در جهت SC با Close (کپی FlipBrk / FlipPiv موتور)  |
//|   ماژور: سوینگ کامل‌شده استخرها | مینور/ساب‌مینور: پیوت کندلی       |
//+------------------------------------------------------------------+
bool CTsmcScob::PivLeft(const int b,const bool hi)
  {
   if(b<1 || b>=ArraySize(E.H)) return false;
   int m=b-1; double bH=E.H[b-1],bL=E.L[b-1];
   for(int k=b-2; k>=1 && k>=b-30; k--)
     {
      if(E.H[k]>=bH && E.L[k]<=bL) m=k;
      bH=MathMax(bH,E.H[k]); bL=MathMin(bL,E.L[k]);
     }
   return hi?E.H[b]>E.H[m]:E.L[b]<E.L[m];
  }
bool CTsmcScob::Piv(const int b,const bool hi)
  {
   int n=ArraySize(E.H), cu=E.cur;
   if(b<1 || b>=n || b+1>cu) return false;
   if(!PivLeft(b,hi)) return false;
   int r=b+1;
   while(r<=cu && r<n && E.H[r]<=E.H[b] && E.L[r]>=E.L[b]) r++;
   if(r>cu || r>=n) return false;
   return hi?E.H[r]<E.H[b]:E.L[r]>E.L[b];
  }
bool CTsmcScob::FPiv(const int b,const bool hi)
  {
   if(Piv(b,hi)) return true;
   int n=ArraySize(E.H), cu=E.cur;
   if(b<1 || b>=n || b+1>cu || !PivLeft(b,hi)) return false;
   int r=b+1;
   while(r<=cu && r<n && E.H[r]<=E.H[b] && E.L[r]>=E.L[b]) r++;
   if(r>cu || r>=n) return false;
   if(hi) return E.L[r]<E.L[b] && E.H[r]>E.H[b] && E.C[r]>=E.O[r] && E.C[r]<=E.H[b];
   return E.H[r]>E.H[b] && E.L[r]<E.L[b] && E.C[r]<=E.O[r] && E.C[r]>=E.L[b];
  }
//--- نزولی: سوینگ کف b > org که Close کندل e زیرش بسته شد و قبلاً با Close شکسته نشده بود | صعودی قرینه
int CTsmcScob::Brk(const int e,const bool bear,const int org)
  {
   if(e<3 || org==NA_I) return NA_I;
   double c=E.C[e], mc=E.C[e-1];
   if(!E.isMin)
     {
      int span=MathMin(e-1,500);
      double ext[]; ArrayResize(ext,span+1);
      ext[0]=bear?DBL_MAX:-DBL_MAX;
      for(int q=1; q<=span; q++) ext[q]=bear?MathMin(ext[q-1],E.C[e-q]):MathMax(ext[q-1],E.C[e-q]);
      int best=NA_I;
      for(int pass=0; pass<2; pass++)
        {
         CPool *pl=bear?((pass==0)?GetPointer(E.sl):GetPointer(E.rsl)):((pass==0)?GetPointer(E.sh):GetPointer(E.rsh));
         for(int k=pl.Size()-1; k>=0; k--)
           {
            int b=pl.b[k];
            if(b>e-1 || b<=org || e-1-b>span || k>=ArraySize(pl.c) || pl.c[k]>e-1) continue;
            double p=pl.p[k], cl=ext[e-1-b];
            if(bear?(p>c && cl>=p):(p<c && cl<=p)) { if(best==NA_I || b>best) best=b; }
           }
        }
      return best;
     }
   for(int b=e-2; b>=MathMax(MathMax(1,org+1),e-500); b--)
     {
      if(bear?mc<=c:mc>=c) break;
      double p=bear?E.L[b]:E.H[b];
      if((bear?(p>c && p<=mc):(p<c && p>=mc)) && FPiv(b,!bear)) return b;
      mc=bear?MathMin(mc,E.C[b]):MathMax(mc,E.C[b]);
     }
   return NA_I;
  }

//+------------------------------------------------------------------+
//| [13.7] عیب‌یابی (با InpDebugFrom) — یک خط برای هر کندل              |
//+------------------------------------------------------------------+
void CTsmcScob::Diag(const int i)
  {
   string nm=!E.isMin?"ماژور":((E.srcP!=NULL && E.srcP.isMin)?"ساب‌مینور":"مینور");
   string s="";
   for(int d=0; d<2; d++)
     {
      string p=pOn[d]?StringFormat("انتظار[%s H2=%s@%s]",pKd[d],Px(d==0?E.H[pH2[d]]:E.L[pH2[d]]),Tm(pH2[d])):"-";
      string a=(sSt[d]==0)?"-":StringFormat("%d[%s–%s]@%s",sSt[d],Px(sB[d]),Px(sT[d]),Tm(sK[d]));
      s+=StringFormat(" %s: %s SC=%s",d==0?"نزولی":"صعودی",p,a);
     }
   /*P294*/{if(TsLogAllowed(2,219)) PrintFormat("[DIAG SC %s][%s]%s",nm,Tm(i),s);}
  }
//+------------------------------------------------------------------+

/*R67_OBSERVER_BEGIN*/

void CTsmcScob::R67Pending(const int d,const string record,const string why)
  {
   if(E==NULL || !TsR67Ready(E.tf) || !pOn[d] || E.cur<0 || E.cur>=ArraySize(E.T)) return;
   int dir=d==1?1:-1,context=TsScOwnerIndex47(E),id=TsScFindSource47(E,pKd[d],dir,pZt[d],pZb[d],pLv[d]);
   datetime at=E.CloseTime(E.cur);
   string key=StringFormat("SETUP:%d:%d:%d:%I64d",context,dir,pTouch9[d],(long)pCut9[d]);
   TsR67Row(record,g_r67TF,TsR67Layer(E),dir,at,id,key,why,pTouch9[d],0,pLv[d],pZt[d],pZb[d],pCut9[d],(int)pProof9[d],pSrc[d],pKd[d]);
   if(record=="SWEEP_ARM")
     {
      TsR67Bar(E,dir,at,id,key,"TOUCH",pTouch9[d]);
      TsR67Bar(E,dir,at,id,key,"ARM_H2",pH2[d]);
      TsR67Source(E,id,dir,at,key);TsR67Flush();
     }
  }
void CTsmcScob::R67Make(const int d,const int c,const int h1,const int h2,const int ob,const int exitBar,const int preIFC,const int k,const bool ifc,const double top,const double bot,const string route)
  {
   if(E==NULL || !TsR67Ready(E.tf) || c<0 || c>E.cur || c>=ArraySize(E.T)) return;
   int dir=d==1?1:-1,context=TsScOwnerIndex47(E),layer=TsR67Layer(E);
   datetime at=E.CloseTime(c);if(at<g_r67Start) return;
   int id=TsScFindSource47(E,pKd[d],dir,pZt[d],pZb[d],pLv[d]);
   string event=StringFormat("SC:%d:%d:%I64d",context,dir,(long)at);
   TsR67Row("MAKE",g_r67TF,layer,dir,at,id,event,route,k,0,(int)ifc,ob,exitBar,preIFC,h1,h2,ob==NA_I?"FALLBACK_MOTHER_CONFIRM":"VALID_OB_FROM_H2_TO_CONFIRM");
   TsR67Row("GEOMETRY",g_r67TF,layer,dir,at,id,event,pKd[d],pSrc[d],0,top,bot,pLv[d],pZt[d],pZb[d],pCut9[d],"actual_SC_before_display_alias");
   TsR67Source(E,id,dir,at,event);
   TsR67Bar(E,dir,at,id,event,"TOUCH",pTouch9[d]);
   TsR67Bar(E,dir,at,id,event,"TRIGGER_REF_H1",pTrgH[d]);
   TsR67Bar(E,dir,at,id,event,"H1",h1);
   TsR67Bar(E,dir,at,id,event,"H2",h2);
   TsR67Bar(E,dir,at,id,event,"OB_SELECTED",ob);
   TsR67Bar(E,dir,at,id,event,"OB_EXIT",exitBar);
   TsR67Bar(E,dir,at,id,event,"SC_PRE_IFC",preIFC);
   TsR67Bar(E,dir,at,id,event,"SC_FINAL_K",k);
   TsR67Bar(E,dir,at,id,event,"CONFIRM",c);
   TsR67Bar(E,dir,at,id,event,"CONFIRM_MOTHER",Mother(c));
   TsR67Bar(E,dir,at,id,event,"SOURCE_COMPLETION",pSrc[d]);
   TsR67Flush();
  }

/*R67_OBSERVER_END*/

//73 Exhaustive source allowlist. A SCOB is an OUTPUT, never an input source family.
int CTsmcScob::SourceFamily73(const string kind)
  {
   if(E==NULL || kind=="SC" || kind=="SCOB") return 0;
   if(kind=="IDM" || kind==E.st.txtIDM) return 1;
   if(kind=="ENG" || kind==E.st.txtENG) return 2;
   if(kind=="H" || kind=="L" || kind=="سقف ساختار" || kind=="کف ساختار") return 3;
   if(kind=="FLIP" || kind=="D2S" || kind=="S2D") return 4;
   if(kind=="DP" || kind==E.st.txtDP) return 5;
   if(kind=="EX" || kind=="MPL" || kind==E.st.txtEX) return 6;
   return 0;
  }
string CTsmcScob::SourceKey73(const int family,const int d)
  {
   if(E==NULL || d<0 || d>1 || family<4 || family>6) return "";
   int b=family==4?vFK[d]:(family==5?vDB:vZB);
   if(b<0 || b>=ArraySize(E.T) || b>E.cur || E.T[b]<=0) return "";
   return StringFormat("POI73:%d:%d:%I64d",(int)E.tf,d,(long)E.T[b]); // same native region cannot relabel FLIP/DP/EX/MPL to renew
  }
bool CTsmcScob::SourceUsed73(const string key)
  {
   if(key=="") return false;
   for(int k=0;k<ArraySize(usedSource73);k++) if(usedSource73[k]==key) return true;
   for(int q=0;q<3;q++)
     {
      CTsmcScob *P=peer[q];
      if(P==NULL || P==GetPointer(this) || P.E==NULL || E==NULL || P.E.tf!=E.tf) continue;
      for(int k=0;k<ArraySize(P.usedSource73);k++) if(P.usedSource73[k]==key) return true;
     }
   return false;
  }
bool CTsmcScob::SourceReady73(const int d)
  {
   if(d<0 || d>1 || E==NULL) return false;
   int family=SourceFamily73(pKd[d]);
   if(family==0 || pLiq[d]!=(family<=3)) return false;
   bool constrained=!IsNa(pZt[d]) && !IsNa(pZb[d]) && pZt[d]>pZb[d];
   if(constrained || !pLiq[d]) return pSourceKey73[d]!="" && !SourceUsed73(pSourceKey73[d]);
   // No POI constraint: only the three explicit liquidity families can repeat.
   return pSourceKey73[d]=="" && !IsNa(pLv[d]) && pLv[d]>0;
  }
bool CTsmcScob::SourceClaim73(const int d,const int c)
  {
   if(!SourceReady73(d)) return false;
   if(pSourceKey73[d]=="") return true; // reusable liquidity, native fresh-sweep proof still mandatory
   int n=ArraySize(usedSource73);
   if(ArrayResize(usedSource73,n+1)!=n+1) return false;
   usedSource73[n]=pSourceKey73[d]; // atomic BEFORE event/drawing; no order-success dependency
   if(TsLogAllowed(2,573)) PrintFormat("TrueSMC SCOB_SOURCE73_CONSUMED | tf=%s source=%s kind=%s confirm=%I64d policy=ONE_SCOB_PER_POI noRecursiveSC=1",E.tfNm,pSourceKey73[d],pKd[d],(long)E.CloseTime(c));
   return true;
  }
