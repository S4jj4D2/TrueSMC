//+------------------------------------------------------------------+
//| Tsmc_Minor.mqh — بخشی از TrueSMC_Engine.mqh (v3.19)
//| Copyright © S4jj4D_Finance
//| مینور / ساب‌مینور: Seed، IDM.i، پیوت، Terminate، MinorStart، Purge، سویپ IDM
//| مستقل کامپایل نمی‌شود: فقط از طریق TrueSMC_Engine.mqh (#include)
//| 14.377: latest completed eligible swing, including reaction and reseeded legs.
//| No loose/internal follow fallback and no unconfirmed current-candle promotion.
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| [10] 2.10 ماژول ۶ — مینور: شروع از لگ ماژور و پاک‌سازی COUNTER    |
//+------------------------------------------------------------------+
//--- 10.3 ساختار مینور در جهت dir با سقف/کف ساختار (lv,lb) = اکستریم لگ ماژور
void CTsmcEngine::Seed(const int dir,const double lv,const int lb)
  {
   if(IsNa(lv) || lb==NA_I) return;
   priorityFloor48=objN; //48 retain previous completed drawings, retire ONLY this structure
   if(idLine!="") { Del(idLine); Del(idLbl); }
   if(zBox.r!="") { if(zTch) BoxDel(zBox); else ZoneEnd(zBox,zTyp==1?st.txtEX:"MPL","شکست"); }
   if(eOn && !eTch) EngEnd(true);
   if(dOn && !dTch) ZoneEnd(dBox,st.txtDP,"شکست");
   mhPend=false; mlPend=false; mhOpen=false; mlOpen=false;
   ClearMhSeg(); ClearMlSeg();
   mhTB=NA_I; mlTB=NA_I; mhTL=""; mlTL=""; mhTLv=NA_D; mlTLv=NA_D;   // 13.41
   mhLine=""; mhLbl=""; mlLine=""; mlLbl="";
   idLine=""; idLbl=""; idDoneLine=""; idDoneLbl=""; idDoneBar=NA_I; idDoneLvl=NA_D; idSwept=false;
   circHiLbl=""; circLoLbl=""; circHiBar=NA_I; circLoBar=NA_I;
   zOn=false; zBorn=NA_I; eOn=false; eLine=""; eLbl=""; dOn=false; dBorn=NA_I;
   zBox.r=""; zBox.t=""; dBox.r=""; dBox.t="";
   tDir=0; usedL=NA_D; usedX=NA_D; usedZ=NA_D; usedD=NA_D;
   for(int r358=0;r358<2;r358++) { rxTop358[r358]=NA_D; rxBot358[r358]=NA_D; rxExt358[r358]=NA_D; rxBorn358[r358]=NA_I; rxDir358[r358]=0; }
   ncSLb=NA_I; ncSHb=NA_I; cntN=-1; mIdEx=NA_I;
   if(dir==1)
     {
      mTrend=1; mL=lv; mLBar=lb; mLOn=true; mHOn=false;
      Highest(mLBar,exLvl,exBar);
      idMode=0; aBar=exBar; aLvl=exLvl;
      IdmBegin17(cur); // I17 initial internal exception also for minor/subminor // SEED_BULL
     }
   else
     {
      mTrend=-1; mH=lv; mHBar=lb; mHOn=true; mLOn=false;
      Lowest(mHBar,exLvl,exBar);
      idMode=0; aBar=exBar; aLvl=exLvl;
      IdmBegin17(cur); // I17 initial internal exception also for minor/subminor // SEED_BEAR
     }
   if(st.showMaj && st.showIDM && !IsNa(idLvl)) IdmLive(idLine,idLbl,idBar,idLvl,dir==-1);
   //--- جستجوی EX.i / DP.i لگ جدید
   zSrch=true; zDir=dir; zXB=lb; zNoEx=false; zLimP=NA_D; dScan=false; zFix=false;
  }

//--- 10.9 (2.27) اکستریم سوینگ‌های واقعی (هر دو استخر) با from < کندل < to
//--- 3.19 [2] فقط سوینگ کامل: سوینگ داخلی (Internal1) کاندید IDM بعدی لگ نیست
//         (این تابع فقط برای IDM بعد از اکستریم تازه لگ، پیش‌نمایش لایو و بازپخش جایگزین استفاده می‌شود)
//--- 14.18 قاعده IDM: سقف b (لگ نزولی) فقط وقتی IDM است که «کف دوم» (کمترین Low از b تا پیوت سقف بعدی) پایین‌تر از «کف اول» (کمترین Low از پیوت سقف قبلی تا b) باشد.
//    قرینه برای لگ صعودی (کف b: بالاترین High بعد از آن باید بالاتر از بالاترین High قبل از آن باشد). مثال 12 نوامبر: سقف 11:56 بین کف 11:54 و کف بالاتر 11:57 → IDM نیست
bool CTsmcEngine::IdmRuleOk(const bool isHigh,const int b,const int from,const int to)
  {
   if(!g_idmRule) return true;
   int n=ArraySize(H);
   int hi=MathMin(to,n-1);
   if(b<=from || b>=hi) return true;
   int a=from;
   for(int k=b-1; k>from; k--) if((isHigh?PivH(k):PivL(k)) && (!isMin || MinIdmFull355(k,isHigh?H[k]:L[k],isHigh,to))) { a=k; break; }
   int c=hi;
   for(int k=b+1; k<hi; k++) if((isHigh?PivH(k):PivL(k)) && (!isMin || MinIdmFull355(k,isHigh?H[k]:L[k],isHigh,to))) { c=k; break; }
   double l1=isHigh?DBL_MAX:-DBL_MAX, l2=l1;
   //25 On a shared extreme candle, the directional body places the opposite swing
   // BEFORE the new extreme. Its later low/high belongs to leg2, not BOTH legs.
   // Callers retain full/noninternal and as-of completion validation.
   int leftEnd25=(b==exBar && (isHigh?C[b]<O[b]:C[b]>O[b]))?b-1:b;
   for(int k=a; k<=leftEnd25; k++) l1=isHigh?MathMin(l1,L[k]):MathMax(l1,H[k]);
   for(int k=b; k<=c; k++) l2=isHigh?MathMin(l2,L[k]):MathMax(l2,H[k]);
   //36 Near-equal opposite extrema (<=3 SYMBOL_TRADE_TICK_SIZE) also qualify.
   // IDM eligibility ONLY: actual prices, CLOSE/sweep/pivot completion stay unchanged.
   bool ok=(isHigh?(l2<=l1):(l2>=l1)) || IdmSame36(l2,l1);
   if(!ok && st.debug) /*P294*/{if(TsLogAllowed(2,17)) PrintFormat("%s[%s] 14.18 IDM رد شد: سوینگ %s (کندل %s) | کف/سقف اول %s کف/سقف دوم %s (بالاتر/پایین‌تر نیست)",st.tag,Tm(cur),
                                   DoubleToString(isHigh?H[b]:L[b],_Digits),Tm(b),DoubleToString(l1,_Digits),DoubleToString(l2,_Digits));}
   return ok;
  }
//356 Leg-local multi-swing ancestry, retaining unconditional mother-candle exclusion.
bool CTsmcEngine::MinIdmInternal356(int sb,double p,bool isHigh,const int org)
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
      for(int b=from-1; b>=MathMax(sb-1000,org); b--)
        {
         if(isHigh?H[b]>P:L[b]<P) { bp=b; break; }
         o=isHigh?MathMin(o,L[b]):MathMax(o,H[b]);
        }
      if(bp==NA_I || bp<=org) return false;
      double P2=isHigh?H[bp]:L[bp];
      double o2=isHigh?L[bp]:H[bp];
      bool found=false;
      for(int b=bp-1; b>=MathMax(bp-1000,org); b--)
        {
         if(isHigh?H[b]>P2:L[b]<P2) { found=true; break; }
         o2=isHigh?MathMin(o2,L[b]):MathMax(o2,H[b]);
        }
      if(!found) return false;
      //36 <=3 native trade ticks at the opposite extreme is near-equality, not
      // strict larger-swing containment. Mother-candle exclusion is UNCHANGED;
      // caller must STILL prove completed own-leg swing and select latest formation.
      if(!IdmSame36(o,o2) && (isHigh?(o>o2):(o<o2))) return true;
      //--- این سقف بزرگ‌تر شکسته شده؛ سقف بالاتر بعدی
      o=isHigh?MathMin(o,L[bp]):MathMax(o,H[bp]);
      P=P2; from=bp;
     }
   return false;
  }


//356 Shared bounded completion validator (legacy355 method name retained for regression API).
bool CTsmcEngine::MinIdmFull355(const int b,const double p,const bool isHigh,const int to)
  {
   //28 b==to is valid ONLY with an already completed ordered native receipt below.
   if(b<1 || b>to || to>cur || to>=ArraySize(H) || to>=ArraySize(L) || IsNa(p)) return false;
   //356 IDM belongs to this structural leg, not an enclosing pre-origin swing.
   // Keep the candle mother test global; bound only the multi-swing ancestry.
   int org=isHigh?mHBar:mLBar;
   if(org==NA_I || org<0 || b<=org) return false;
   if(p!=(isHigh?H[b]:L[b]) || MinIdmInternal356(b,p,isHigh,org)) return false;
   // A confirmed candle pivot, respecting the same left-mother rule as Piv.
   if(PivLeft(b,isHigh))
     {
      int r=b+1;
      while(r<=to && H[r]<=H[b] && L[r]>=L[b]) r++;
      if(r<=to && (isHigh?H[r]<H[b]:L[r]>L[b])) return true;
     }
   // Or a swing already completed into either pool AS OF to (not a future receipt).
   for(int pass=0; pass<2; pass++)
     {
      CPool *pl=isHigh?((pass==0)?GetPointer(sh):GetPointer(rsh)):((pass==0)?GetPointer(sl):GetPointer(rsl));
      for(int k=pl.Size()-1; k>=0; k--)
         if(pl.b[k]==b && pl.p[k]==p && pl.c[k]>=b && pl.c[k]<=to
            && (pl.c[k]>b || (isMin && (isHigh?C[b]<O[b]:C[b]>O[b])))) return true; //28 native same-bar ordered completion
     }
   return false;
  }
void CTsmcEngine::MinSwExt(const bool isHigh,const int from,const int to,double &v,int &vb)
  {
   v=NA_D; vb=NA_I;
   //374 Chronology is invariant in every leg, including reaction-origin legs.
   // The existing reaction-specific 14.18 eligibility exemption is retained.
   const bool rx=(g_idmReact && rxLeg);
   //--- 2.34 پیوت مستقیم از کندل‌ها (سوینگ دوکندلی هم؛ مستقل از کندل مادر)
   for(int b=to-1; b>from && b>=1; b--)
     {
      if(b<1) continue;
      bool pv=isHigh?PivH(b):PivL(b);      // 2.36
      if(!pv) continue;
      double p=isHigh?H[b]:L[b];
      if(!MinIdmFull355(b,p,isHigh,to)) continue;  //355 full noninternal only
      if(!rx && !IdmRuleOk(isHigh,b,from,to)) continue;                                   // 14.18 کف دوم باید پایین‌تر از کف اول باشد
      v=p; vb=b; break; //374 newest valid direct pivot; pools may supply a newer receipt
     }
   for(int pass=0; pass<2; pass++)
     {
      CPool *pl=isHigh?((pass==0)?GetPointer(sh):GetPointer(rsh)):((pass==0)?GetPointer(sl):GetPointer(rsl));
      for(int k=pl.Size()-1; k>=0; k--)   // 2.57 بدون break (ترتیب کامل شدن)
        {
         int bq=pl.b[k];
         if(bq>=to || bq<=from) continue;
         double p=pl.p[k];
         if(vb!=NA_I && bq<=vb) continue; //374 formation time, never price depth
         if(pl.c[k]>to || !MinIdmFull355(bq,p,isHigh,to)) continue;   //355 full noninternal only
         if(!rx && !IdmRuleOk(isHigh,bq,from,to)) continue;                                  // 14.18
         v=p; vb=bq;
        }
     }
  }
//374 Seed/reseed: most recent COMPLETED non-internal opposite swing as of exBar.
// Do not rank by depth or pool completion order. The extreme itself is excluded.
void CTsmcEngine::MinLegIdm(const bool bull,const int i)
  {
   int org=bull?mLBar:mHBar;
   double v=NA_D; int vb=NA_I;
   if(org!=NA_I && exBar!=NA_I && exBar<=cur)
      for(int b=exBar-1; b>org && b>=1; b--)
         if(MinIdmFull355(b,bull?L[b]:H[b],!bull,exBar))
           { v=bull?L[b]:H[b]; vb=b; break; }
   idLvl=v; idBar=vb; idMode=0; prvIdL=NA_D; prvIdB=NA_I;
  }
//--- 10.11 (2.45) پیوت کندلی سخت‌گیر
bool CTsmcEngine::PivLeft(const int b,const bool hi)
  {
   if(b<1 || b>=ArraySize(H)) return false;
   //--- 2.52 مادر زنجیره‌ای: قدیمی‌ترین k که همه کندل‌های k+1..b-1 درون k هستند
   int m=b-1; double bH=H[b-1],bL=L[b-1];
   for(int k=b-2; k>=1 && k>=b-30; k--)
     {
      if(H[k]>=bH && L[k]<=bL) m=k;
      bH=MathMax(bH,H[k]); bL=MathMin(bL,L[k]);
     }
   return hi?H[b]>H[m]:L[b]<L[m];
  }
//--- 2.60 پیوت ساده: چپ = کندل قبل (بدون مادر)؛ راست = اولین کندل غیرداخلی b
bool CTsmcEngine::PivS(const int b,const bool hi)
  {
   int n=ArraySize(H);
   if(b<1 || b>=n || b+1>cur) return false;
   if(hi?H[b]<=H[b-1]:L[b]>=L[b-1]) return false;
   int r=b+1;
   while(r<=cur && r<n && H[r]<=H[b] && L[r]>=L[b]) r++;
   if(r>cur || r>=n) return false;
   return hi?H[r]<H[b]:L[r]>L[b];
  }
bool CTsmcEngine::Piv(const int b,const bool hi)
  {
   int n=ArraySize(H);
   if(b<1 || b>=n || b+1>cur) return false;
   if(!PivLeft(b,hi)) return false;
   int r=b+1;
   while(r<=cur && r<n && H[r]<=H[b] && L[r]>=L[b]) r++;
   if(r>cur || r>=n) return false;
   return hi?H[r]<H[b]:L[r]>L[b];
  }
//--- 10.5 BOS/CH ماژور: ساختار مینور تمام می‌شود (اشیاء رسم‌شده می‌مانند؛ IDM.i زنده و نواحی تاچ‌نشده مثل شکست ماژور)
void CTsmcEngine::Terminate(const string why)
  {
   ArrayResize(histPending24,0); //24 unfinished candidates are not archived by termination
   bool was=mTrend!=0;
   if(idLine!="") { Del(idLine); Del(idLbl); }
   if(zBox.r!="") { if(zTch) BoxDel(zBox); else if(majBrk) BoxDel(zBox); else ZoneEnd(zBox,zTyp==1?st.txtEX:"MPL","شکست"); }
   if(eOn && !eTch) {if(majBrk) {ObjectDelete(0,eLine);ObjectDelete(0,eLbl);} else EngEnd(true);}
   if(dOn && !dTch) {if(majBrk) {ObjectDelete(0,dBox.r);ObjectDelete(0,dBox.t);} else ZoneEnd(dBox,st.txtDP,"شکست");}
   //--- 2.89 فلیپ تاچ‌نشده / بی‌واکنش → حذف | 3.15 شکست ساختار مرجع هم‌جهت فلیپ → فلیپ ثابت روی نمودار می‌ماند
   for(int d=0; d<2; d++)
     {
      if(majBrk && fSt[d]==1) {FlipMarkRetired57(fK[d],d);ObjectDelete(0,fBx[d].r);ObjectDelete(0,fBx[d].t);fBx[d].r="";fBx[d].t="";fSt[d]=0;fPrv[d]=false;fLK[d]=NA_I;fLOrg[d]=NA_I;continue;} //62 no untouched continuation exception
      bool cont=majBrk && srcP!=NULL && fSt[d]!=0 && (d==1?(srcP.evBullBOS || srcP.evBullCH):(srcP.evBearBOS || srcP.evBearCH));
      if(cont)
        {
         if(st.debug) /*P294*/{if(TsLogAllowed(2,22)) PrintFormat("%s[%s] 3.15 %s کندل %s با شکست هم‌جهت ساختار بالاتر می‌ماند",st.tag,Tm(cur),d==0?"D2S":"S2D",Tm(fK[d]));}
         FixAdd(d,fSt[d]==1,srcP); fSt[d]=0; fPrv[d]=false;   // 3.17 تاچ‌نشده → منتظر IDM ساختار ادامه‌دهنده
        }
      else FlipEnd(d,"پایان ساختار");
     }
   mTrend=0; mHOn=false; mLOn=false;
   mhPend=false; mlPend=false; mhOpen=false; mlOpen=false;
   ClearMhSeg(); ClearMlSeg();
   mhTB=NA_I; mlTB=NA_I; mhTL=""; mlTL=""; mhTLv=NA_D; mlTLv=NA_D;   // 13.41
   mhLine=""; mhLbl=""; mlLine=""; mlLbl="";
   idLine=""; idLbl=""; idLvl=NA_D; idBar=NA_I; idMode=0;
   idDoneLine=""; idDoneLbl=""; idDoneBar=NA_I; idDoneLvl=NA_D; idSwept=false;
   zOn=false; zBorn=NA_I; zSrch=false; zDir=0; eOn=false; eLine=""; eLbl=""; dOn=false; dBorn=NA_I; zFix=false;
   zBox.r=""; zBox.t=""; dBox.r=""; dBox.t="";
   tDir=0; cntN=-1; bosG=false; rxLeg=false; rxOwner89=NULL; rxKind89=-1; rxTop89=NA_D; rxBot89=NA_D;
   if(st.debug && was) /*P294*/{if(TsLogAllowed(2,23)) PrintFormat("%s[%s] %s → ساختار مینور تمام شد",st.tag,Tm(cur),why);}
  }
//--- 10.7 (2.16) سطح مینور هم‌تراز با سطح ساختار ماژور → فقط ماژور رسم می‌شود
bool CTsmcEngine::SameMaj(const double y)
  {
   if(!isMin || dupOk || srcP==NULL || IsNa(y)) return false;
   if(StructLv(srcP,y)) return true;
   //--- 2.70 ساب‌مینور: سطح ساختار ماژور هم (فقط سطح بالاتر رسم می‌شود)
   return srcP.isMin && srcP.srcP!=NULL && StructLv(srcP.srcP,y);
  }
//--- فقط سطوح شکست/گرب ساختار موتور M (سقف، کف، سایه گرب، اکستریم) — IDM و ENG مستثنا
bool CTsmcEngine::StructLv(CTsmcEngine *M,const double y)
  {
   double e=_Point*0.5;
   double v[9]; v[0]=M.mH; v[1]=M.mL; v[2]=M.mhPend?M.mhLvl:NA_D; v[3]=M.mlPend?M.mlLvl:NA_D; v[4]=M.exLvl;
   v[5]=M.pmH; v[6]=M.pmL; v[7]=M.pmhL; v[8]=M.pmlL;   // 2.30 سطوح قبل از شکست همین کندل
   for(int k=0; k<9; k++) if(!IsNa(v[k]) && MathAbs(v[k]-y)<=e) return true;
   return false;
  }
bool CTsmcEngine::NearMaj(const double y)
  {
   if(!isMin || srcP==NULL || IsNa(y)) return false;
   double e=MathMax(0.3*atrV,_Point);
   //--- 2.70 والد و (برای ساب‌مینور) ماژور
   for(int lvl=0; lvl<2; lvl++)
     {
      CTsmcEngine *M=(lvl==0)?srcP:((srcP.isMin)?srcP.srcP:NULL);
      if(M==NULL) break;
      double v[3]; v[0]=M.idLvl; v[1]=M.idDoneLvl; v[2]=M.eOn?M.eLvl:NA_D;
      for(int k=0; k<3; k++) if(!IsNa(v[k]) && MathAbs(v[k]-y)<=e) return true;
     }
   return false;
  }
bool CTsmcEngine::SameMajBox(const double t,const double b)
  {
   if(!isMin || srcP==NULL) return false;
   double e=_Point*0.5;
   for(int lvl=0; lvl<2; lvl++)            // 2.70 والد و ماژور
     {
      CTsmcEngine *M=(lvl==0)?srcP:((srcP.isMin)?srcP.srcP:NULL);
      if(M==NULL) break;
      if(M.zOn && MathAbs(M.zTop-t)<=e && MathAbs(M.zBot-b)<=e) return true;
      if(M.dOn && MathAbs(M.dTop-t)<=e && MathAbs(M.dBot-b)<=e) return true;
     }
   return false;
  }
//--- 10.6 شروع مینور (فقط خلاف جهت ماژور، در پولبک لگ ماژور) — ماژور صعودی؛ نزولی قرینه:
//     E = اکستریم لگ ماژور (سقف) | H2 = آخرین سوینگ سقف مینور بعد از E | H1 = سوینگ سقف قبلی (یا خود E)
//     ① L = پایین‌ترین Low بین H1 و H2؛ Close زیر L → Ch.i  [L باید بالای IDM ماژور باشد]
//        3.14: لگ ماژور بدون IDM (فقط اکستریم) → ① بدون شرط IDM
//     ② اگر قبل از IDM ماژور Ch.i رخ نداد: Close زیر IDM ماژور (یا عمیق‌ترین سایه زیر آن) → Ch.i
//--- 14.242 کف اعتبار: مبدأ سطح آخرین CH ماشه‌دار ماژور ریشه (مینور: srcP | ساب‌مینور: srcP.srcP)
int CTsmcEngine::RootFloor()
  {
   if(!isMin || srcP==NULL) return NA_I;
   CTsmcEngine *R=srcP;
   if(R.isMin) R=R.srcP;
   if(R==NULL || R.isMin) return NA_I;
   return R.chFloorB;
  }
bool CTsmcEngine::MinorStart(const int i,const bool dry)
  {
   CTsmcEngine *M=srcP;
   int D=M.mTrend;
   if(D==0) return false;
   bool up=D==1;
   bool conf=up?M.mHOn:M.mLOn;
   double E=conf?(up?M.mH:M.mL):M.exLvl;
   int eB=conf?(up?M.mHBar:M.mLBar):M.exBar;
   //--- 2.13 سقف/کف تأییدشده ماژور با سایه گرب شده → اکستریم واقعی = عمیق‌ترین سایه گرب
   if(conf && up && M.mhPend && !IsNa(M.mhLvl) && M.mhLvl>E)  { E=M.mhLvl; eB=M.mhBar; }
   if(conf && !up && M.mlPend && !IsNa(M.mlLvl) && M.mlLvl<E) { E=M.mlLvl; eB=M.mlBar; }
   if(IsNa(E) || eB==NA_I || eB>i) return false;        // 2.19 خود کندل اکستریم هم می‌تواند Ch.i بدهد
   double idm=conf?M.idDoneLvl:M.idLvl;
   int idB=conf?M.idDoneBar:M.idBar;
   double close=C[i];
   double lv=NA_D,need=NA_D; int lvB=NA_I,ndB=NA_I; bool viaId=false;
   //--- ② Close پشت IDM مرجع (یا عمیق‌ترین سایه گرب آن).
   //44 On the reference IDM's FIRST touch candle, a valid CLOSE-through takes
   // priority over the earlier between-swings level. Wick-only/equal CLOSE does
   // not qualify; the existing deepest-prior-wick confirmation stays strict.
   if(!IsNa(idm) && idB!=NA_I)
     {
      double dp=NA_D; int dpB=NA_I;
      if(eB+1<=i-1) { if(up) LowRange(eB+1,i-1,dp,dpB); else HighRange(eB+1,i-1,dp,dpB); }
      double nd=idm; int nB=idB;
      if(!IsNa(dp) && (up?dp<nd:dp>nd)) { nd=dp; nB=dpB; }
      if(up?close<nd:close>nd) { lv=idm; lvB=idB; need=nd; ndB=nB; viaId=true; }
     }
   //--- ① سوینگ‌های مینور (با سایه) بعد از اکستریم
   const bool touchClose44=viaId && M.evIdmT;
   bool fresh=up?M.mhPend:M.mlPend;
   bool confPrev=conf && !M.evIDM;               // 2.63 تأیید در همین کندل = هنوز قبل از تاچ
   if(!touchClose44 && (IsNa(lv) || viaId) && (!confPrev || fresh)) //44 otherwise keep native swing-first priority
     {
      double q; int b2a,b2b;
      if(up) { LastSwing(sh,eB,i-1,q,b2a); LastSwing(rsh,eB,i-1,q,b2b); }
      else   { LastSwing(sl,eB,i-1,q,b2a); LastSwing(rsl,eB,i-1,q,b2b); }
      int b2=MathMax(b2a,b2b);
      if(b2!=NA_I)
        {
         //--- 2.61/2.62 H1/L1 از خود اکستریم ماژور تا آخرین سوینگ (بدون محدودیت 2.29)
         int b1=eB;
         double L1=NA_D; int L1b=NA_I;
         //--- 14.251 ترتیب زمانی داخل کندل: سطح Ch باید «بین دو سوینگ» باشد، نه سقف/کفِ خودِ کندل سوینگ دوم.
         //    ماژور صعودی (Ch.i نزولی: L = کف بین دو سقف): کف کندل اکستریم فقط اگر کندل نزولی باشد (سقف قبل از کف) و
         //    کف کندل سوینگ دوم فقط اگر کندل صعودی باشد (کف قبل از سقف) بین آن‌هاست. ماژور نزولی قرینه.
         //    (طلا M1، 20 نوامبر 20:37: Ch.ii روی سقف خودِ کندل سوینگ کف 20:36 [3509.81] ثبت شد به‌جای سقف بین دو کف)
         int rA=b1, rB=b2;
         if(up) { if(!(C[b1]<O[b1])) { if(C[b1]>O[b1]) rA=b1+1; } if(C[b2]<O[b2]) rB=b2-1; }
         else   { if(!(C[b1]>O[b1])) { if(C[b1]<O[b1]) rA=b1+1; } if(C[b2]>O[b2]) rB=b2-1; }
         if(rA<=rB) { if(up) LowRange(rA,rB,L1,L1b); else HighRange(rA,rB,L1,L1b); }
         else if(st.debug) /*P294*/{if(TsLogAllowed(2,24)) PrintFormat("%s[%s] 14.251 بین اکستریم (%s) و سوینگ (%s) کندلی با ترتیب معتبر برای سطح Ch نیست",st.tag,Tm(i),Tm(b1),Tm(b2));}
         double dp=NA_D; int dpB=NA_I;
         if(b2+1<=i-1) { if(up) LowRange(b2+1,i-1,dp,dpB); else HighRange(b2+1,i-1,dp,dpB); }
         double nd=L1; int nB=L1b;             // 2.30 ①: Close پشت L
         if(!IsNa(dp) && (up?dp<nd:dp>nd)) { nd=dp; nB=dpB; }   // 12.40 سایه L را گرب کرده → چاک فقط با Close پشت اکستریم همان سایه
         //--- 2.72 بدون IDM مرجع → شروع نیست | 3.14 استثنا: لگ ماژور (نه مینور) بدون IDM، فقط اکستریم
         bool aboveId=(IsNa(idm) && !conf && !M.isMin) || (!IsNa(idm) && (up?L1>idm:L1<idm));
         if(!IsNa(L1) && aboveId && (up?close<nd:close>nd)) { lv=L1; lvB=L1b; need=nd; ndB=nB; viaId=false; }   // 2.62 ① مقدم
        }
     }
   if(IsNa(lv)) return false;
   if(dry) return true;               // 14.242 فقط بررسی شرط: Close پشت سطح Ch.i خلاف جهت
   //--- Ch.i خلاف ماژور → ساختار مینور (COUNTER) با سقف/کف ساختار = اکستریم ماژور
   long n0=objN;
   //--- 13.66 ماشه ناحیه مرجع (DP/EX/MPL) که قبل از این Ch.i مسلح شده و Failed نشده، با شروع ساختار خلاف جهت از بین نمی‌رود:
   //     ناحیه فقط در کندل اولین تاچ دیده می‌شود؛ اگر Seed ماشه را پاک کند برگشت از همان ناحیه دیگر Ch.i هم‌جهت مرجع نمی‌دهد
   TTrg kT; bool kZ=(tDir==D && !IsNa(tFar) && (up?L[i]>=tFar:H[i]<=tFar));
   if(kZ) SaveT(kT);
   //--- 14.252 اکستریمی که قبل از آخرین شکست خلاف‌جهت همین موتور بوده «مصرف‌شده» است (ساختار قبلی با آن شکست خورد؛ نواحی‌اش تاچ‌نشده حذف شدند).
   //    ساختار تازه (Ch.i/Ch.ii نزولی ⇒ شکست صعودی قبلی؛ قرینه برای Ch صعودی) سقف/کفش را از «بالاترین/پایین‌ترین بعد از آن شکست» می‌گیرد،
   //    نه از اکستریم قدیمی؛ وگرنه EX/MPL همان سقف قدیمی دوباره کشیده می‌شود و ENG/DP روی سقف ساختار جدیدتر می‌افتد.
   //    (طلا M1، 20 نوامبر: MPL.i روی سقف 18:44 [3542] با اینکه Ch.i 19:35 آن ساختار را شکسته بود؛ ENG.i روی سقف 19:38 [3532.9] = سقف واقعی ساختار تازه)
   //    فقط خودِ ساختار تازه عوض می‌شود؛ شرط شروع Ch (L1/H2 بالاتر) همان اکستریم قبلی را می‌سنجد.
   double Es=E; int eBs=eB;
   int oppB=up?lbUpB:lbDnB;
   if(oppB!=NA_I && eB<oppB && oppB<=i)
     {
      double ev; int evb;
      if(up) HighRange(oppB,i,ev,evb); else LowRange(oppB,i,ev,evb);
      if(!IsNa(ev) && evb!=NA_I && evb>eB)
        {
         if(st.debug) /*P294*/{if(TsLogAllowed(2,25)) PrintFormat("%s[%s] 14.252 اکستریم %s (کندل %s) قبل از آخرین شکست %s (کندل %s) است → سقف/کف ساختار تازه از %s (کندل %s)",st.tag,Tm(i),
                                  DoubleToString(E,_Digits),Tm(eB),up?"صعودی":"نزولی",Tm(oppB),DoubleToString(ev,_Digits),Tm(evb));}
         Es=ev; eBs=evb;
        }
     }
   Seed(-D,Es,eBs);
   if(kZ)
     {
      LoadT(kT);
      if(st.debug) /*P294*/{if(TsLogAllowed(2,26)) PrintFormat("%s[%s] 13.66 ماشه %s مرجع بعد از %s خلاف جهت حفظ شد (ناحیه Failed نشده)",st.tag,Tm(i),tKind,st.txtCH);}
     }
   rst=true;                         // 2.79
   brkLv=need;                       // 2.90 سطح Ch.i شروع مینور (فلیپ کندل قبل)
   cntN=n0; cntIdB=M.idBar;            // 2.83
   dupOk=true;                       // Ch.i شروع مینور حتی روی سطح ماژور رسم می‌شود (رنگ/برچسب جدا)
   if(st.showMaj)
     {
      if(viaId)
        {
         //--- ② جدا از خط IDM ماژور: روی عمیق‌ترین سایه گرب IDM، از کندل همان سایه، برچسب سمت مقابل برچسب IDM
         int b0=(ndB!=idB)?ndB:MathMax(i-3,eB+1);
         //75 eB==i has NO later closed candle. Use the actual level-source candle,
         // not T[i+1], not an invented candle0 and not an invisible zero-length fallback.
         if(b0>i) b0=ndB;
         brkL=Level(b0,i,need,st.solid,st.chCol);
         brkT=Text(b0,i,need,st.txtCH,up,st.chCol);
        }
      else
        {
         //--- 14.243 خط سطح فقط تا «اولین تاچ» (سایه یا بدنه) امتداد دارد، نه تا کندل Close شکست (قانون 13.41)
         int tbL=i;
         for(int q=lvB+1; q<=i; q++) if(up?L[q]<=lv:H[q]>=lv) { tbL=q; break; }
         brkL=Level(lvB,tbL,lv,st.solid,st.chCol);
         brkT=Text(lvB,tbL,lv,st.txtCH,!up,st.chCol);
         if(need!=lv) HistoryKeep32(Level(ndB,i,need,STYLE_DOT,st.confCol));   // تأیید Close پشت عمیق‌ترین سایه
        }
     }
   HistoryKeep32(brkL);HistoryKeep32(brkT); //34 this COUNTER CH is ALREADY confirmed, even with no Layer2 CH event
   dupOk=false;
   if(st.debug) /*P294*/{if(TsLogAllowed(2,27)) PrintFormat("%s[%s] %s %s (COUNTER) ← سطح %s %s | اکستریم ماژور %s",st.tag,Tm(i),st.txtCH,up?"نزولی":"صعودی",
                            DoubleToString(lv,_Digits),(lv==idm && lvB==idB)?"(IDM ماژور)":"(کف/سقف بین دو سوینگ)",DoubleToString(E,_Digits));}
   return true;
  }
//--- 10.4 پاک کردن (یا در حالت تمرین کم‌رنگ کردن) اشیاء مینور با fromN < شماره ≤ toN (toN<0 = تا آخر)
void CTsmcEngine::Purge(const long fromN,const long toN)
  {
   HistoryCapture32(); //32 freeze touched drawings BEFORE active source/child identities are retired
   if(child!=NULL) child.OnParentPurge(fromN);   // 2.70 ساب‌مینورهای داخل این بازه (موتور مخفی هم: فقط تمام)
   ArrayResize(histPending24,0); //24 purge still invalidates unfinished history and all active sources
   if(!draw) return;
   int pl=StringLen(pfx);
   //--- 2.89 فلیپ فعالی که شیء آن در همین بازه است → دیگر وجود ندارد (پاک/کم‌رنگ می‌شود)
   for(int d=0; d<2; d++)
      if(fSt[d]!=0 && fBx[d].r!="")
        {
         long fn=StringToInteger(StringSubstr(fBx[d].r,pl));
         if(fn>fromN && (toN<0 || fn<=toN)) { fSt[d]=0; fPrv[d]=false; fBx[d].r=""; fBx[d].t=""; fLK[d]=NA_I; fLOrg[d]=NA_I; }
        }
   //32 Retire fixed-source arbitration identities in the same range, while names in
   // histDone24 remain DRAWING ONLY. Keeping a rectangle must not keep a live contender.
   for(int x32=ArraySize(fxR)-1;x32>=0;x32--)
     {
      long fn32=StringToInteger(StringSubstr(fxR[x32],pl));
      if(fn32>fromN && (toN<0 || fn32<=toN)) FixDel(x32);
     }
   if(Reg98Ok())
     {
      //98 same filter over OUR name index instead of every chart object (no synchronous ObjectName calls)
      ulong t98=GetMicrosecondCount();
      for(int j98=g_reg98N-1;j98>=0;j98--)
        {
         string n98=g_reg98[j98];
         if(StringFind(n98,pfx)!=0) continue;
         long num98=StringToInteger(StringSubstr(n98,pl));
         if(num98<=fromN || (toN>=0 && num98>toN)) continue;
         if(HistoryKept24(n98)) continue;
         if(n98==brkL || n98==brkT) continue;
         if(st.keepDel) ObjectSetInteger(0,n98,OBJPROP_COLOR,st.delCol);else {Reg98Drop(j98);ObjectDelete(0,n98);}
        }
      g_ld98ScanUs+=GetMicrosecondCount()-t98;
      return;
     }
   //76 Snapshot the native descending chart index, then mutate in that same order.
   string names76[];int count76=0;
   for(int k=ObjectsTotal(0,0,-1)-1; k>=0; k--)
     {
      string nm=ObjectName(0,k,0,-1);
      if(StringFind(nm,pfx)!=0) continue;
      long num=StringToInteger(StringSubstr(nm,pl));
      if(num<=fromN || (toN>=0 && num>toN)) continue;
      if(HistoryKept24(nm)) continue;
      if(nm==brkL || nm==brkT) continue;
      if(ArrayResize(names76,count76+1,256)!=count76+1)
        {
         Print("TrueSMC PURGE76_FALLBACK | minor snapshot allocation failed; native queue path retained");
         for(int j76=0;j76<count76;j76++)
           {if(st.keepDel) ObjectSetInteger(0,names76[j76],OBJPROP_COLOR,st.delCol);else ObjectDelete(0,names76[j76]);}
         if(st.keepDel) ObjectSetInteger(0,nm,OBJPROP_COLOR,st.delCol);else ObjectDelete(0,nm);
         for(int left76=k-1;left76>=0;left76--)
           {
            string name76=ObjectName(0,left76,0,-1);
            if(StringFind(name76,pfx)!=0) continue;
            long num76=StringToInteger(StringSubstr(name76,pl));
            if(num76<=fromN || (toN>=0 && num76>toN) || HistoryKept24(name76) || name76==brkL || name76==brkT) continue;
            if(st.keepDel) ObjectSetInteger(0,name76,OBJPROP_COLOR,st.delCol);else ObjectDelete(0,name76);
           }
         return;
        }
      names76[count76++]=nm;
     }
   for(int j76=0;j76<count76;j76++)
     {if(st.keepDel) ObjectSetInteger(0,names76[j76],OBJPROP_COLOR,st.delCol);else ObjectDelete(0,names76[j76]);}
  }

//--- 10.13 (2.70) والد (مینور) اشیاء با شماره > fromN را پاک کرد → ساب‌مینورهای رسم‌شده از همان کندل به بعد
//     هم پاک و ساب‌مینور تمام (ساختاری که درونش بود دیگر وجود ندارد)
void CTsmcEngine::OnParentPurge(const long fromN)
  {
   long cFrom=-1;
   for(int k=0; k<ArraySize(ckP); k++) if(ckP[k]>fromN) { cFrom=ckC[k]; break; }
   if(cFrom>=0)
     {
      brkL=""; brkT="";                    // شکست کندل قبل هم جزو همین ساختار است
      Purge(cFrom,-1);
     }
   cxOn=false;
   if(mTrend!=0) Terminate("ساختار مینور مرجع پاک شد");
  }
//+------------------------------------------------------------------+
//| ⑧ سویپ IDM (صعودی: سقف گرب‌شده + تاچ کف پولبک P → سقف به بالای سایه، IDM به P) |
//+------------------------------------------------------------------+
//94 User rule: after an IDM relocation the IDM exists ONLY at its new point. The touched old IDM line/label
// had been retained as history (32); it is removed from that set and deleted. The dotted Curve drawn just
// before shows where the IDM moved from. Drawings only: IDM/liquidity/receipts/finance unchanged.
void CTsmcEngine::HistoryForget94(const string name)
  {
   if(name=="") return;
   int lo=0,hi=ArraySize(histDone24)-1;
   while(lo<=hi)
     {
      int mid=lo+(hi-lo)/2;
      int cmp=StringCompare(histDone24[mid],name,true);
      if(cmp==0)
        {
         int n=ArraySize(histDone24);
         for(int k=mid;k<n-1;k++) histDone24[k]=histDone24[k+1];
         ArrayResize(histDone24,n-1,256);
         return;
        }
      if(cmp<0) lo=mid+1; else hi=mid-1;
     }
  }
void CTsmcEngine::IdmRelocDel94(string &ln,string &lb)
  {
   HistoryForget94(ln);HistoryForget94(lb);
   if(ln!="") ObjectDelete(0,ln);
   if(lb!="") ObjectDelete(0,lb);
   ln="";lb="";
  }
void CTsmcEngine::SweepUp(const int i)
        {
         double oldH=mH; int oldHB=mHBar;
         mH=mhLvl; mHBar=mhBar; mhPend=false; evIDM=true;
         if(st.showMaj)
           {
            Del(circHiLbl); circHiLbl=Circle(mHBar,mH); circHiBar=mHBar;
            Curve(oldHB,oldH,mHBar,mH,true);
            if(st.showIDM)
              {
               //134: after this downside sweep, liquidity relocates to THIS sweep candle's lowest wick,
               //not the earlier inducement (gHP). Future close/sweep checks use the new extreme.
               Curve(idDoneBar,idDoneLvl,i,L[i],false);
               IdmRelocDel94(idDoneLine,idDoneLbl);
               idDoneLine=Level(i-1,i,L[i],st.solid,st.majCol);
               idDoneLbl=Text(i-1,i,L[i],st.txtIDM,false,st.majCol);
              }
           }
         idDoneBar=i; idDoneLvl=L[i]; idSwept=true;
         if(TsLogAllowed(1,535)) PrintFormat("TrueSMC IDM134_RELOCATE | tf=%s sweep=DOWN direction=UP oldInducement=%.8f newWickExtreme=%.8f source=%s action=REBASE_FUTURE_CLOSE_OR_SWEEP_CHECKS",tfNm,gHP,L[i],Tm(i));
        }
void CTsmcEngine::SweepDn(const int i)
        {
         double oldL=mL; int oldLB=mLBar;
         mL=mlLvl; mLBar=mlBar; mlPend=false; evIDM=true;
         if(st.showMaj)
           {
            Del(circLoLbl); circLoLbl=Circle(mLBar,mL); circLoBar=mLBar;
            Curve(oldLB,oldL,mLBar,mL,false);
            if(st.showIDM)
              {
               //134: after this upside sweep, liquidity relocates to THIS sweep candle's highest wick,
               //not the earlier inducement (gLP). Future close/sweep checks use the new extreme.
               Curve(idDoneBar,idDoneLvl,i,H[i],true);
               IdmRelocDel94(idDoneLine,idDoneLbl);
               idDoneLine=Level(i-1,i,H[i],st.solid,st.majCol);
               idDoneLbl=Text(i-1,i,H[i],st.txtIDM,true,st.majCol);
              }
           }
         idDoneBar=i; idDoneLvl=H[i]; idSwept=true;
         if(TsLogAllowed(1,535)) PrintFormat("TrueSMC IDM134_RELOCATE | tf=%s sweep=UP direction=DOWN oldInducement=%.8f newWickExtreme=%.8f source=%s action=REBASE_FUTURE_CLOSE_OR_SWEEP_CHECKS",tfNm,gLP,H[i],Tm(i));
        }
