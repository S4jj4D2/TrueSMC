//+------------------------------------------------------------------+
//| Tsmc_Struct.mqh — بخشی از TrueSMC_Engine.mqh (v3.19)
//| Copyright © S4jj4D_Finance
//| لایه ۲: ساختار ماژور (BOS/CH/IDM) + Debug
//| مستقل کامپایل نمی‌شود: فقط از طریق TrueSMC_Engine.mqh (#include) 
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| [6] لایه ۲ — ساختار ماژور (IDM)                                   |
//+------------------------------------------------------------------+
// I20 minor/subminor: a PREVIOUSLY SELECTED, already multi-candle IDM remains
// consumable when its later touch candle also extends the open extreme. Confirm the
// CURRENT extreme, never emit BOS retrospectively in that touch candle; native next-bar
// break checks handle BOS. Major and same-candle/newly-promoted IDM are excluded.
bool TsMinorPriorIdmTouch20(const bool minor,const bool bull,const int i,const int born,
                          const int idB,const int oldExB,const double idm,const double oldEx,
                          const double high,const double low)
  {
   if(!minor || born<0 || born>=i || idB<0 || idB>=oldExB || oldExB>=i
      || IsNa(idm) || IsNa(oldEx)) return false;
   return bull?(high>oldEx && low<=idm):(low<oldEx && high>=idm);
  }
void CTsmcEngine::Layer2(const int i)
  {
   double high=H[i],low=L[i],close=C[i];
   //--- 6.1 شروع: اولین شکست خام جهت اولیه (مینور: فقط از MinorStart)
   if(mTrend==0)
     {
      if(isMin) return;
      if(bearBreak)
        {
         mTrend=-1; mH=rSHp; mHBar=rSHb; mHOn=true; mLOn=false;
         Lowest(mHBar,exLvl,exBar);
         idMode=0; aBar=exBar; aLvl=exLvl;
         IdmBegin17(i); // START_BEAR
         if(st.showMaj && st.showIDM && !IsNa(idLvl)) IdmLive(idLine,idLbl,idBar,idLvl,true);
         idDoneLine=""; idDoneLbl=""; idDoneBar=NA_I; idDoneLvl=NA_D; idSwept=false;
        }
      else if(bullBreak)
        {
         mTrend=1; mL=rSLp; mLBar=rSLb; mLOn=true; mHOn=false;
         Highest(mLBar,exLvl,exBar);
         idMode=0; aBar=exBar; aLvl=exLvl;
         IdmBegin17(i); // START_BULL
         if(st.showMaj && st.showIDM && !IsNa(idLvl)) IdmLive(idLine,idLbl,idBar,idLvl,false);
         idDoneLine=""; idDoneLbl=""; idDoneBar=NA_I; idDoneLvl=NA_D; idSwept=false;
        }
      return;
     }

   bool mUp=false,mDn=false;
   bool upGrabNow=false,dnGrabNow=false;   // 1.11 گرب در همین کندل

   //=== 6.2 حمله به سقف ساختار ===
   //--- 13.41 قانون خط: هر خط سطح (سقف ساختار / سطح گرب) فقط تا «اولین تاچ» امتداد دارد؛ همان کندلی که
   //    سایه یا بدنه‌اش به سطح رسید (گرب، کلوز یا فقط تاچ). بعد از تاچ خط هرگز جلو نمی‌رود.
   //    (نسخه‌های قبل خط گرب را تا «برگشت دوباره قیمت به سطح» امتداد می‌دادند.)
   double upLv=mhPend?mhLvl:(mHOn?mH:NA_D);
   int    upB =mhPend?mhBar:mHBar;
   if(mhTB!=NA_I && (IsNa(upLv) || upLv!=mhTLv))              // سطح بدون مصرف عوض شد → خط تاچ قدیمی حذف
     { Del(mhTL); mhTB=NA_I; mhTL=""; mhTLv=NA_D; }
   if(!IsNa(upLv) && upB!=NA_I && mhTB==NA_I && i>upB && high==upLv)   // تاچ دقیق (بدون گرب/کلوز) → خط همین‌جا تمام
     { mhTB=i; mhTLv=upLv; mhTL=st.showMaj?Level(upB,i,upLv,st.grabSty,st.majCol):"";HistoryKeep32(mhTL); }
   if(mhPend && mLOn && low<=mL && ArraySize(mhSegL)>0) { ClearMhSeg(); mhOpen=false; }
   if(mhPend)
     {
      if(close>mhLvl)
        {
         bool isCH=mTrend!=1;
         brkLv=mhLvl;                     // 2.90
         if(isMin) dupOk=isCH && !majBrk; // 2.20/2.30 Ch.i پیدا، مگر هم‌تراز شکست ماژور همین کندل
         int tb=(mhTB!=NA_I)?mhTB:i;      // 13.41 خط سطح تا اولین تاچ
         if(st.showMaj)
           {
            int nSeg=ArraySize(mhSegL);
            if(nSeg>0)
              {
               for(int k=0; k<nSeg; k++)
                 {
                  if(k==0)
                    {
                     brkL=mhSegL[k]; brkT=mhSegT[k];
                     if(draw) { ObjectSetInteger(0,mhSegL[k],OBJPROP_STYLE,st.solid); ObjectSetInteger(0,mhSegL[k],OBJPROP_COLOR,isCH?st.chCol:st.majCol); ObjectSetInteger(0,mhSegT[k],OBJPROP_COLOR,isCH?st.chCol:st.majCol); ObjectSetString(0,mhSegT[k],OBJPROP_TEXT,isCH?st.txtCH:st.txtBOS); }
                     if(circHiBar==NA_I || mhSegB[k]!=circHiBar)
                       { Del(circHiLbl); circHiLbl=Circle(mhSegB[k],mhSegY[k]); circHiBar=mhSegB[k]; }
                    }
                  else if(draw)
                    {
                     ObjectSetInteger(0,mhSegL[k],OBJPROP_STYLE,STYLE_DOT);
                     ObjectSetInteger(0,mhSegL[k],OBJPROP_COLOR,st.confCol);
                     Del(mhSegT[k]);
                    }
                 }
               //127 Confirmation line is a completed drawing: keep it through
               // ordinary history purges and render above filled zones/candles.
               string confirm127=mhTL;
               if(confirm127!="")
                 { if(draw) { ObjectSetInteger(0,confirm127,OBJPROP_STYLE,STYLE_DOT); ObjectSetInteger(0,confirm127,OBJPROP_COLOR,st.confCol); } }
               else confirm127=Level(mhBar,tb,mhLvl,STYLE_DOT,st.confCol);
               if(draw && confirm127!="") ObjectSetInteger(0,confirm127,OBJPROP_BACK,false);
               HistoryKeep32(confirm127);
              }
            else
              {
               if(mhTL!="")
                 { brkL=mhTL; if(draw) { ObjectSetInteger(0,mhTL,OBJPROP_STYLE,st.solid); ObjectSetInteger(0,mhTL,OBJPROP_COLOR,isCH?st.chCol:st.majCol); } }
               else brkL=Level(mhBar,tb,mhLvl,st.solid,isCH?st.chCol:st.majCol);
               brkT=Text(mhBar,tb,mhLvl,isCH?st.txtCH:st.txtBOS,true,isCH?st.chCol:st.majCol);
               Del(circHiLbl); circHiLbl=Circle(mhBar,mhLvl); circHiBar=mhBar;
              }
            ClearMhSeg();
           }
         mhTB=NA_I; mhTL=""; mhTLv=NA_D;
         mhOpen=false; mhPend=false; mUp=true; evBullCH=isCH; evBullBOS=!isCH;
        }
      else if(high>mhLvl)
        {
         if(st.showMaj)
           {
            //--- 13.41 سطح گرب‌شده: خط از کندل سطح تا همین کندل (اولین تاچ) — یا تا تاچ دقیق قبلی؛ دیگر امتداد ندارد
            if(mhTL!="") { mhLine=mhTL; mhLbl=Text(mhBar,mhTB,mhLvl,st.txtGrab,true,st.majCol); }
            else         { mhLine=Level(mhBar,i,mhLvl,st.grabSty,st.majCol); mhLbl=Text(mhBar,i,mhLvl,st.txtGrab,true,st.majCol); }
            HistoryKeep32(mhLine);HistoryKeep32(mhLbl); //34 native wick-grab drawing only
            mhLineB1=mhBar;
            ArrPushS(mhSegL,mhLine); ArrPushS(mhSegT,mhLbl); ArrPushI(mhSegB,mhBar); ArrPushD(mhSegY,mhLvl);
           }
         mhTB=NA_I; mhTL=""; mhTLv=NA_D;
         mhOpen=true; mhLvl=high; mhBar=i;
         LowRange(mHBar,i-1,gHP,gHPBar); upGrabNow=true;
         if(C[i]>=O[i] && (IsNa(gHP) || L[i]<gHP)) { gHP=L[i]; gHPBar=i; }   // 2.78 کندل گرب صعودی: کفش قبل از گرب
        }
      //--- ⑧ سویپ IDM
      else if(mTrend==1 && i>mhBar && !IsNa(gHP) && low<=gHP && !idSwept && idDoneBar!=NA_I && mLOn && gHP>mL)
         SweepUp(i);
     }
   else if(mHOn)
     {
      //--- 2.13 مینور صعودی: سقف تأییدشده با سایه هم شکسته می‌شود (BOS.i) | سطح CH فقط با Close
      if(close>mH || (isMin && mTrend==1 && high>mH))
        {
         bool isCH=mTrend!=1;
         brkLv=mH;                        // 2.90
         if(isMin) dupOk=isCH && !majBrk; // 2.20/2.30
         if(st.showMaj)
           {
            int tb=(mhTB!=NA_I)?mhTB:i;   // 13.41
            if(mhTL!="")
              { brkL=mhTL; if(draw) { ObjectSetInteger(0,mhTL,OBJPROP_STYLE,st.solid); ObjectSetInteger(0,mhTL,OBJPROP_COLOR,isCH?st.chCol:st.majCol); } }
            else brkL=Level(mHBar,tb,mH,st.solid,isCH?st.chCol:st.majCol);
            brkT=Text(mHBar,tb,mH,isCH?st.txtCH:st.txtBOS,true,isCH?st.chCol:st.majCol);
           }
         mhTB=NA_I; mhTL=""; mhTLv=NA_D;
         mUp=true; evBullCH=isCH; evBullBOS=!isCH;
        }
      else if(high>mH)
        {
         mhPend=true; mhOpen=true; mhLvl=high; mhBar=i;
         LowRange(mHBar,i-1,gHP,gHPBar); upGrabNow=true;
         if(C[i]>=O[i] && (IsNa(gHP) || L[i]<gHP)) { gHP=L[i]; gHPBar=i; }   // 2.78
         if(st.showMaj)
           {
            //--- 13.41 خط سقف ساختار تا کندل گرب (اولین تاچ) یا تاچ دقیق قبلی
            if(mhTL!="") { mhLine=mhTL; mhLbl=Text(mHBar,mhTB,mH,st.txtGrab,true,st.majCol); }
            else         { mhLine=Level(mHBar,i,mH,st.grabSty,st.majCol); mhLbl=Text(mHBar,i,mH,st.txtGrab,true,st.majCol); }
            HistoryKeep32(mhLine);HistoryKeep32(mhLbl); //34 freeze first-touch endpoint, no source/event change
            mhLineB1=mHBar;
            ClearMhSeg();
            ArrPushS(mhSegL,mhLine); ArrPushS(mhSegT,mhLbl); ArrPushI(mhSegB,mHBar); ArrPushD(mhSegY,mH);
           }
         else { mhLine=""; mhLbl=""; }
         mhTB=NA_I; mhTL=""; mhTLv=NA_D;
        }
     }

   //--- 1.11 کندل گرب سقف همان‌جا برگشت و کف پولبک P را زد → سویپ در همین کندل
   if(upGrabNow && mhPend && mTrend==1 && !IsNa(gHP) && gHPBar!=i && low<=gHP && !idSwept && idDoneBar!=NA_I && mLOn && gHP>mL)
      SweepUp(i);

   //=== 6.3 حمله به کف ساختار ===
   //--- 13.41 قانون خط: هر خط سطح (سقف ساختار / سطح گرب) فقط تا «اولین تاچ» امتداد دارد؛ همان کندلی که
   //    سایه یا بدنه‌اش به سطح رسید (گرب، کلوز یا فقط تاچ). بعد از تاچ خط هرگز جلو نمی‌رود.
   //    (نسخه‌های قبل خط گرب را تا «برگشت دوباره قیمت به سطح» امتداد می‌دادند.)
   double dnLv=mlPend?mlLvl:(mLOn?mL:NA_D);
   int    dnB =mlPend?mlBar:mLBar;
   if(mlTB!=NA_I && (IsNa(dnLv) || dnLv!=mlTLv))              // سطح بدون مصرف عوض شد → خط تاچ قدیمی حذف
     { Del(mlTL); mlTB=NA_I; mlTL=""; mlTLv=NA_D; }
   if(!IsNa(dnLv) && dnB!=NA_I && mlTB==NA_I && i>dnB && low==dnLv)   // تاچ دقیق (بدون گرب/کلوز) → خط همین‌جا تمام
     { mlTB=i; mlTLv=dnLv; mlTL=st.showMaj?Level(dnB,i,dnLv,st.grabSty,st.majCol):"";HistoryKeep32(mlTL); }
   if(mlPend && mHOn && high>=mH && ArraySize(mlSegL)>0) { ClearMlSeg(); mlOpen=false; }
   if(mlPend)
     {
      if(close<mlLvl)
        {
         bool isCH=mTrend!=-1;
         brkLv=mlLvl;                     // 2.90
         if(isMin) dupOk=isCH && !majBrk; // 2.30
         int tb=(mlTB!=NA_I)?mlTB:i;      // 13.41 خط سطح تا اولین تاچ
         if(st.showMaj)
           {
            int nSeg=ArraySize(mlSegL);
            if(nSeg>0)
              {
               for(int k=0; k<nSeg; k++)
                 {
                  if(k==0)
                    {
                     brkL=mlSegL[k]; brkT=mlSegT[k];
                     if(draw) { ObjectSetInteger(0,mlSegL[k],OBJPROP_STYLE,st.solid); ObjectSetInteger(0,mlSegL[k],OBJPROP_COLOR,isCH?st.chCol:st.majCol); ObjectSetInteger(0,mlSegT[k],OBJPROP_COLOR,isCH?st.chCol:st.majCol); ObjectSetString(0,mlSegT[k],OBJPROP_TEXT,isCH?st.txtCH:st.txtBOS); }
                     if(circLoBar==NA_I || mlSegB[k]!=circLoBar)
                       { Del(circLoLbl); circLoLbl=Circle(mlSegB[k],mlSegY[k]); circLoBar=mlSegB[k]; }
                    }
                  else if(draw)
                    {
                     ObjectSetInteger(0,mlSegL[k],OBJPROP_STYLE,STYLE_DOT);
                     ObjectSetInteger(0,mlSegL[k],OBJPROP_COLOR,st.confCol);
                     Del(mlSegT[k]);
                    }
                 }
               //127 Confirmation line is a completed drawing: keep it through
               // ordinary history purges and render above filled zones/candles.
               string confirm127=mlTL;
               if(confirm127!="")
                 { if(draw) { ObjectSetInteger(0,confirm127,OBJPROP_STYLE,STYLE_DOT); ObjectSetInteger(0,confirm127,OBJPROP_COLOR,st.confCol); } }
               else confirm127=Level(mlBar,tb,mlLvl,STYLE_DOT,st.confCol);
               if(draw && confirm127!="") ObjectSetInteger(0,confirm127,OBJPROP_BACK,false);
               HistoryKeep32(confirm127);
              }
            else
              {
               if(mlTL!="")
                 { brkL=mlTL; if(draw) { ObjectSetInteger(0,mlTL,OBJPROP_STYLE,st.solid); ObjectSetInteger(0,mlTL,OBJPROP_COLOR,isCH?st.chCol:st.majCol); } }
               else brkL=Level(mlBar,tb,mlLvl,st.solid,isCH?st.chCol:st.majCol);
               brkT=Text(mlBar,tb,mlLvl,isCH?st.txtCH:st.txtBOS,false,isCH?st.chCol:st.majCol);
               Del(circLoLbl); circLoLbl=Circle(mlBar,mlLvl); circLoBar=mlBar;
              }
            ClearMlSeg();
           }
         mlTB=NA_I; mlTL=""; mlTLv=NA_D;
         mlOpen=false; mlPend=false; mDn=true; evBearCH=isCH; evBearBOS=!isCH;
        }
      else if(low<mlLvl)
        {
         if(st.showMaj)
           {
            //--- 13.41 سطح گرب‌شده: خط از کندل سطح تا همین کندل (اولین تاچ) — یا تا تاچ دقیق قبلی؛ دیگر امتداد ندارد
            if(mlTL!="") { mlLine=mlTL; mlLbl=Text(mlBar,mlTB,mlLvl,st.txtGrab,false,st.majCol); }
            else         { mlLine=Level(mlBar,i,mlLvl,st.grabSty,st.majCol); mlLbl=Text(mlBar,i,mlLvl,st.txtGrab,false,st.majCol); }
            HistoryKeep32(mlLine);HistoryKeep32(mlLbl); //34 native wick-grab drawing only
            mlLineB1=mlBar;
            ArrPushS(mlSegL,mlLine); ArrPushS(mlSegT,mlLbl); ArrPushI(mlSegB,mlBar); ArrPushD(mlSegY,mlLvl);
           }
         mlTB=NA_I; mlTL=""; mlTLv=NA_D;
         mlOpen=true; mlLvl=low; mlBar=i;
         HighRange(mLBar,i-1,gLP,gLPBar); dnGrabNow=true;
         if(C[i]<=O[i] && (IsNa(gLP) || H[i]>gLP)) { gLP=H[i]; gLPBar=i; }   // 2.78 کندل گرب نزولی: سقفش قبل از گرب
        }
      //--- ⑧ سویپ IDM
      else if(mTrend==-1 && i>mlBar && !IsNa(gLP) && high>=gLP && !idSwept && idDoneBar!=NA_I && mHOn && gLP<mH)
         SweepDn(i);
     }
   else if(mLOn)
     {
      //--- 2.13 مینور نزولی: کف تأییدشده با سایه هم شکسته می‌شود (BOS.i) | سطح CH فقط با Close
      if(close<mL || (isMin && mTrend==-1 && low<mL))
        {
         bool isCH=mTrend!=-1;
         brkLv=mL;                        // 2.90
         if(isMin) dupOk=isCH && !majBrk; // 2.20/2.30
         if(st.showMaj)
           {
            int tb=(mlTB!=NA_I)?mlTB:i;   // 13.41
            if(mlTL!="")
              { brkL=mlTL; if(draw) { ObjectSetInteger(0,mlTL,OBJPROP_STYLE,st.solid); ObjectSetInteger(0,mlTL,OBJPROP_COLOR,isCH?st.chCol:st.majCol); } }
            else brkL=Level(mLBar,tb,mL,st.solid,isCH?st.chCol:st.majCol);
            brkT=Text(mLBar,tb,mL,isCH?st.txtCH:st.txtBOS,false,isCH?st.chCol:st.majCol);
           }
         mlTB=NA_I; mlTL=""; mlTLv=NA_D;
         mDn=true; evBearCH=isCH; evBearBOS=!isCH;
        }
      else if(low<mL)
        {
         mlPend=true; mlOpen=true; mlLvl=low; mlBar=i;
         HighRange(mLBar,i-1,gLP,gLPBar); dnGrabNow=true;
         if(C[i]<=O[i] && (IsNa(gLP) || H[i]>gLP)) { gLP=H[i]; gLPBar=i; }   // 2.78
         if(st.showMaj)
           {
            //--- 13.41 خط کف ساختار تا کندل گرب (اولین تاچ) یا تاچ دقیق قبلی
            if(mlTL!="") { mlLine=mlTL; mlLbl=Text(mLBar,mlTB,mL,st.txtGrab,false,st.majCol); }
            else         { mlLine=Level(mLBar,i,mL,st.grabSty,st.majCol); mlLbl=Text(mLBar,i,mL,st.txtGrab,false,st.majCol); }
            HistoryKeep32(mlLine);HistoryKeep32(mlLbl); //34 freeze first-touch endpoint, no source/event change
            mlLineB1=mLBar;
            ClearMlSeg();
            ArrPushS(mlSegL,mlLine); ArrPushS(mlSegT,mlLbl); ArrPushI(mlSegB,mLBar); ArrPushD(mlSegY,mL);
           }
         else { mlLine=""; mlLbl=""; }
         mlTB=NA_I; mlTL=""; mlTLv=NA_D;
        }
     }

   //--- 1.11 کندل گرب کف همان‌جا برگشت و سقف پولبک P را زد → سویپ در همین کندل
   if(dnGrabNow && mlPend && mTrend==-1 && !IsNa(gLP) && gLPBar!=i && high>=gLP && !idSwept && idDoneBar!=NA_I && mHOn && gLP<mH)
      SweepDn(i);

   if(isMin) dupOk=false;
   //--- IDM تاچ‌نشده با شکست ماژور اعتبار ندارد → حذف
   if((mUp || mDn) && idLine!="") { Del(idLine); Del(idLbl); idLine=""; idLbl=""; }

   //=== 6.4 شکست صعودی ماژور ===
   if(mUp)
     {
      mlPend=false;
      double lv2; int lb2; Lowest((isMin && trgFrom!=NA_I)?MathMin(mHBar,trgFrom):mHBar,lv2,lb2);   // 2.25
      mL=lv2; mLBar=lb2; mLOn=true;
      if(st.showMaj && (circLoBar==NA_I || lb2!=circLoBar)) { circLoLbl=Circle(lb2,lv2); circLoBar=lb2; }
      mHOn=false; mTrend=1;
      Highest(mLBar,exLvl,exBar);
      idMode=0; aBar=exBar; aLvl=exLvl;
      IdmBegin17(i); // initial may be internal to a larger swing in ALL layers // BREAK_BULL
      if(st.showMaj && st.showIDM && !IsNa(idLvl)) IdmLive(idLine,idLbl,idBar,idLvl,false);
      idDoneLine=""; idDoneLbl=""; idDoneBar=NA_I; idDoneLvl=NA_D; idSwept=false;
     }
   //=== 6.5 شکست نزولی ماژور ===
   else if(mDn)
     {
      mhPend=false;
      double hv3; int hb3; Highest((isMin && trgFrom!=NA_I)?MathMin(mLBar,trgFrom):mLBar,hv3,hb3);   // 2.25
      mH=hv3; mHBar=hb3; mHOn=true;
      if(st.showMaj && (circHiBar==NA_I || hb3!=circHiBar)) { circHiLbl=Circle(hb3,hv3); circHiBar=hb3; }
      mLOn=false; mTrend=-1;
      Lowest(mHBar,exLvl,exBar);
      idMode=0; aBar=exBar; aLvl=exLvl;
      IdmBegin17(i); // initial may be internal to a larger swing in ALL layers // BREAK_BEAR
      if(st.showMaj && st.showIDM && !IsNa(idLvl)) IdmLive(idLine,idLbl,idBar,idLvl,true);
      idDoneLine=""; idDoneLbl=""; idDoneBar=NA_I; idDoneLvl=NA_D; idSwept=false;
     }
   //=== 6.6 لگ صعودی: سقف تأییدنشده + IDM ===
   else if(mTrend==1 && !mHOn)
     {
      bool priorTouch20=TsMinorPriorIdmTouch20(isMin,true,i,idmBorn17,idBar,exBar,idLvl,exLvl,high,low);
      if(high>exLvl) { exLvl=high; exBar=i; }
      if(!priorTouch20) IdmUpdate17(i); // consume prior valid IDM before any current-bar replacement
      if(st.showMaj && st.showIDM && !IsNa(idLvl)) IdmLive(idLine,idLbl,idBar,idLvl,false);
      bool gConf=isMin && mLOn && !IsNa(mL) && i>exBar && low<mL;   // 2.56 گرب کف ساختار
      //--- 2.86 سوینگ حداقل دو کندل: IDM روی همان کندل اکستریم تاچ شد → سوینگ نیست → IDM قبلی لگ
      if(isMin && !gConf && idBar!=NA_I && idBar==exBar && i>exBar && !IsNa(idLvl) && low<=idLvl
         && !(C[idBar]>O[idBar] && MinIdmFull355(idBar,idLvl,false,i))) //25 later-completed shared-extreme swing is NOT a single-candle fake
        {
         if(st.debug) /*P294*/{if(TsLogAllowed(2,278)) PrintFormat("%s[%s] 2.86 IDM %s روی همان کندل اکستریم (%s) → سوینگ تک‌کندلی، IDM قبلی %s",st.tag,Tm(i),DoubleToString(idLvl,_Digits),Tm(exBar),IsNa(prvIdL)?"-":DoubleToString(prvIdL,_Digits));}
         idLvl=prvIdL; idBar=prvIdB; prvIdL=NA_D; prvIdB=NA_I;
         if(IsNa(idLvl) || idBar==NA_I) { if(idLine!="") { Del(idLine); Del(idLbl); } idLine=""; idLbl=""; idLvl=NA_D; idBar=NA_I; }
         else if(st.showMaj && st.showIDM) IdmLive(idLine,idLbl,idBar,idLvl,false);
        }
      if(gConf && st.debug) /*P294*/{if(TsLogAllowed(2,279)) PrintFormat("%s[%s] گرب کف ساختار %s → سقف ساختار تأیید شد",st.tag,Tm(i),DoubleToString(mL,_Digits));}
      if(((!IsNa(idLvl) && low<=idLvl) || gConf) && (i>exBar || priorTouch20))
        {
         mH=exLvl; mHBar=exBar; mHOn=true; evIDM=true; evIdmT=true;
         if(priorTouch20 && TsLogAllowed(1,526)) PrintFormat("TrueSMC I20_MINOR_IDM_CONFIRM | tf=%s bull=1 bar=%d IDM=%.8f idBar=%d confirmedExtreme=%.8f extremeBar=%d rule=PRIOR_MULTICANDLE_IDM_TOUCH_CONFIRM_CURRENT_EXTREME_BOS_FROM_NEXT_BAR",tfNm,i,idLvl,idBar,mH,mHBar);
         idDoneLine=idLine; idDoneLbl=idLbl; idDoneBar=idBar; idDoneLvl=idLvl;
         idLine=""; idLbl="";
         if(st.showMaj && (circHiBar==NA_I || exBar!=circHiBar)) { circHiLbl=Circle(exBar,exLvl); circHiBar=exBar; }
        }
     }
   //=== 6.7 لگ نزولی: کف تأییدنشده + IDM ===
   else if(mTrend==-1 && !mLOn)
     {
      bool priorTouch20=TsMinorPriorIdmTouch20(isMin,false,i,idmBorn17,idBar,exBar,idLvl,exLvl,high,low);
      if(low<exLvl) { exLvl=low; exBar=i; }
      if(!priorTouch20) IdmUpdate17(i); // preserve the exact IDM that existed before this touch
      if(st.showMaj && st.showIDM && !IsNa(idLvl)) IdmLive(idLine,idLbl,idBar,idLvl,true);
      bool gConf=isMin && mHOn && !IsNa(mH) && i>exBar && high>mH;   // 2.56 گرب سقف ساختار
      //--- 2.86 قرینه: IDM روی همان کندل اکستریم تاچ شد → سوینگ تک‌کندلی → IDM قبلی لگ
      if(isMin && !gConf && idBar!=NA_I && idBar==exBar && i>exBar && !IsNa(idLvl) && high>=idLvl
         && !(C[idBar]<O[idBar] && MinIdmFull355(idBar,idLvl,true,i))) //25 retain completed same-extreme-candle high until its actual touch
        {
         if(st.debug) /*P294*/{if(TsLogAllowed(2,278)) PrintFormat("%s[%s] 2.86 IDM %s روی همان کندل اکستریم (%s) → سوینگ تک‌کندلی، IDM قبلی %s",st.tag,Tm(i),DoubleToString(idLvl,_Digits),Tm(exBar),IsNa(prvIdL)?"-":DoubleToString(prvIdL,_Digits));}
         idLvl=prvIdL; idBar=prvIdB; prvIdL=NA_D; prvIdB=NA_I;
         if(IsNa(idLvl) || idBar==NA_I) { if(idLine!="") { Del(idLine); Del(idLbl); } idLine=""; idLbl=""; idLvl=NA_D; idBar=NA_I; }
         else if(st.showMaj && st.showIDM) IdmLive(idLine,idLbl,idBar,idLvl,true);
        }
      if(gConf && st.debug) /*P294*/{if(TsLogAllowed(2,283)) PrintFormat("%s[%s] گرب سقف ساختار %s → کف ساختار تأیید شد",st.tag,Tm(i),DoubleToString(mH,_Digits));}
      if(((!IsNa(idLvl) && high>=idLvl) || gConf) && (i>exBar || priorTouch20))
        {
         mL=exLvl; mLBar=exBar; mLOn=true; evIDM=true; evIdmT=true;
         if(priorTouch20 && TsLogAllowed(1,526)) PrintFormat("TrueSMC I20_MINOR_IDM_CONFIRM | tf=%s bull=0 bar=%d IDM=%.8f idBar=%d confirmedExtreme=%.8f extremeBar=%d rule=PRIOR_MULTICANDLE_IDM_TOUCH_CONFIRM_CURRENT_EXTREME_BOS_FROM_NEXT_BAR",tfNm,i,idLvl,idBar,mL,mLBar);
         idDoneLine=idLine; idDoneLbl=idLbl; idDoneBar=idBar; idDoneLvl=idLvl;
         idLine=""; idLbl="";
         if(st.showMaj && (circLoBar==NA_I || exBar!=circLoBar)) { circLoLbl=Circle(exBar,exLvl); circLoBar=exBar; }
        }
     }
  }

//+------------------------------------------------------------------+
//| [6.9] عیب‌یابی — همان قالب Pine Logs (تب Experts)                 |
//+------------------------------------------------------------------+
void CTsmcEngine::Debug(const int i)
  {
   string tNow=Tm(i);
   if(!IsNa(idLvl) && idBar!=NA_I && (IsNa(dbgPrevId) || idLvl!=dbgPrevId))
     {
      /*P294*/{if(TsLogAllowed(2,284)) PrintFormat("%s[%s] IDM ← %s  (سوینگ %s)  نوع: %s",st.tag,tNow,DoubleToString(idLvl,_Digits),Tm(idBar),idMode==0?"اولیه":"کامل و غیرداخلی");}
      dbgPrevId=idLvl;
     }
   if(evIDM) /*P294*/{if(TsLogAllowed(2,285)) PrintFormat("%s[%s] IDM تاچ شد → %s ساختار تأیید شد",st.tag,tNow,mTrend==1?"سقف":"کف");}
   if(evBullBOS || evBullCH || evBearBOS || evBearCH)
      /*P294*/{if(TsLogAllowed(2,286)) PrintFormat("%s[%s] %s %s %s",st.tag,tNow,(evBullCH||evBearCH)?"CH":"BOS",(evBullBOS||evBullCH)?"صعودی":"نزولی",isMin?"مینور":"ماژور");}
  }
//+------------------------------------------------------------------+
