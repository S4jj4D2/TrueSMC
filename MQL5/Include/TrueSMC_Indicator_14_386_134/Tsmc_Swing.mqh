//+------------------------------------------------------------------+
//| Tsmc_Swing.mqh — بخشی از TrueSMC_Engine.mqh (v3.17)
//| Copyright © S4jj4D_Finance
//| لایه ۱: سوینگ‌ها و استخرها (Layer1، Done*)
//| مستقل کامپایل نمی‌شود: فقط از طریق TrueSMC_Engine.mqh (#include) 
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| [5] لایه ۱ — موتور مینور (ماژول 01 نسخه 1.5)                      |
//+------------------------------------------------------------------+
void CTsmcEngine::Layer1(const int i)
  {
   double high=H[i],low=L[i],close=C[i];
   bullBreak=false; bearBreak=false;
   rSLp=NA_D; rSLb=NA_I; rSHp=NA_D; rSHb=NA_I;

   //--- 5.1 شکل ۷ و ۸ نسبت به کندل مرجع
   bool isInside=high<=rHi && low>=rLo;
   if(!isMin) IdmMajorReceipts17(i); // observe prior reference; never mutate native swing pools/state
   //--- 5.0 (2.10) مینور: سوینگ با سایه = پیوت → اولین کندل غیرداخلی بعدی که اکستریم را تمدید نکند، سوینگ را کامل می‌کند
   if(isMin && !isInside)
     {
      if(pSH  && i>pSHbar  && high<=pSHtop)  DoneSH(i);
      if(pSL  && i>pSLbar  && low>=pSLbot)   DoneSL(i);
      if(rwSH && i>rwSHbar && high<=rwSHtop) DoneRSH(i);
      if(rwSL && i>rwSLbar && low>=rwSLbot)  DoneRSL(i);
     }
   if(!isInside)
     {
      if(low<rLo && trend!=-1 && (IsNa(hiLvl) || hiBroken) && !hgPend)
        {
         bool twoBar7=close>rHi;
         hiLvl=twoBar7?rHi:MathMax(rHi,high);
         hiBar=(!twoBar7 && high>rHi)?i:rBar;
         hiBroken=false;
        }
      if(high>rHi && trend!=1 && (IsNa(loLvl) || loBroken) && !lgPend)
        {
         bool twoBar8=close<rLo;
         loLvl=twoBar8?rLo:MathMin(rLo,low);
         loBar=(!twoBar8 && low<rLo)?i:rBar;
         loBroken=false;
        }
      //--- 5.1.1 لایه ۱.۵: شکل جدید فقط اگر عمیق‌تر از سوینگ معلق باشد
      if(high>rHi && (!pSH || high>pSHtop || pSHext))
        {
         bool keepO=pSH && !pSHext;
         double oldO=pSHorig;
         pSH=true; pSHext=false; pSHtop=high; pSHbar=i; pSHbase=rLo; pSHout=low<rLo;
         double so1; int sob1;
         LowRange(lastSHt==NA_I?i-1:lastSHt,i,so1,sob1);
         pSHorig=(keepO && !IsNa(oldO))?MathMin(oldO,so1):so1;
/*DP68_BEGIN*/
         pSHbaseBar68=rBar;
         if(!keepO || IsNa(oldO) || so1<oldO) pSHstart68=sob1;
/*DP68_END*/


/*DP69_BEGIN*/
         double base69=IsNa(pSHorig)?pSHbase:pSHorig;
         DpLegAdd69(true,true,i,pSHbase<=base69?pSHbaseBar68:pSHstart68,MathMin(pSHbase,base69),pSHtop);
/*DP69_END*/
         lastSHt=i;
        }
      if(low<rLo && (!pSL || low<pSLbot || pSLext))
        {
         bool keepO=pSL && !pSLext;
         double oldO=pSLorig;
         pSL=true; pSLext=false; pSLbot=low; pSLbar=i; pSLbase=rHi; pSLout=high>rHi;
         double lo1x; int lob1;
         HighRange(lastSLt==NA_I?i-1:lastSLt,i,lo1x,lob1);
         pSLorig=(keepO && !IsNa(oldO))?MathMax(oldO,lo1x):lo1x;
/*DP68_BEGIN*/
         pSLbaseBar68=rBar;
         if(!keepO || IsNa(oldO) || lo1x>oldO) pSLstart68=lob1;
/*DP68_END*/


/*DP69_BEGIN*/
         double base69=IsNa(pSLorig)?pSLbase:pSLorig;
         DpLegAdd69(false,true,i,pSLbase>=base69?pSLbaseBar68:pSLstart68,MathMax(pSLbase,base69),pSLbot);
/*DP69_END*/
         lastSLt=i;
        }
      //--- 5.1.4 سوینگ خام: هر شکل جایگزین شکل معلق قبلی
      if(high>rHi) {
/*DP68_BEGIN*/
rwSHstart68=rBar;
/*DP68_END*/
 rwSH=true; rwSHtop=high; rwSHbar=i; rwSHbase=rLo; rwSHout=low<rLo;
/*DP69_BEGIN*/
 DpRawLeg69(true,i);
/*DP69_END*/
 }
      if(low<rLo)  {
/*DP68_BEGIN*/
rwSLstart68=rBar;
/*DP68_END*/
 rwSL=true; rwSLbot=low;  rwSLbar=i; rwSLbase=rHi; rwSLout=high>rHi;
/*DP69_BEGIN*/
 DpRawLeg69(false,i);
/*DP69_END*/
 }
      rHi=high; rLo=low; rBar=i;
     }

   //--- 5.1.2 تکمیل سوینگ با Close → استخر ۱.۵
   if(pSH && close<pSHbase) DoneSH(i);
   if(pSL && close>pSLbase) DoneSL(i);
   //--- 5.1.5 تکمیل سوینگ خام با Close → استخر خام
   if(rwSH && close<rwSHbase) DoneRSH(i);
   if(rwSL && close>rwSLbase) DoneRSL(i);
   //--- 5.1.3 اکستریم جدید طرف مقابل فراتر از مبدأ سوینگ معلق
   if(pSH && i>pSHbar && low<pSHorig) pSHext=true;
   if(pSL && i>pSLbar && high>pSLorig) pSLext=true;

   //--- 5.2 حمله به سقف مینور
   if(hgPend)
     {
      if(close>hgLvl)
        {
         double lv; int lb; Lowest(hiBar,lv,lb);
         loLvl=lv; loBar=lb; loBroken=false; hgPend=false; hiBroken=true; trend=1;
         bullBreak=true; rSLp=lv; rSLb=lb;
        }
      else if(high>hgLvl) { hgLvl=high; hgBar=i; }
     }
   else if(!IsNa(hiLvl) && !hiBroken)
     {
      if(close>hiLvl)
        {
         double lv; int lb; Lowest(hiBar,lv,lb);
         loLvl=lv; loBar=lb; loBroken=false; hiBroken=true; trend=1;
         bullBreak=true; rSLp=lv; rSLb=lb;
        }
      else if(high>hiLvl)
        {
         hgPend=true; hgLvl=high; hgBar=i;
         double lv; int lb; Lowest(hiBar,lv,lb);
         loLvl=lv; loBar=lb; loBroken=false;
        }
     }
   //--- 5.3 حمله به کف مینور
   if(lgPend)
     {
      if(close<lgLvl)
        {
         double hv; int hb; Highest(loBar,hv,hb);
         hiLvl=hv; hiBar=hb; hiBroken=false; lgPend=false; loBroken=true; trend=-1;
         bearBreak=true; rSHp=hv; rSHb=hb;
        }
      else if(low<lgLvl) { lgLvl=low; lgBar=i; }
     }
   else if(!IsNa(loLvl) && !loBroken)
     {
      if(close<loLvl)
        {
         double hv; int hb; Highest(loBar,hv,hb);
         hiLvl=hv; hiBar=hb; hiBroken=false; loBroken=true; trend=-1;
         bearBreak=true; rSHp=hv; rSHb=hb;
        }
      else if(low<loLvl)
        {
         lgPend=true; lgLvl=low; lgBar=i;
         double hv; int hb; Highest(loBar,hv,hb);
         hiLvl=hv; hiBar=hb; hiBroken=false;
        }
     }
   //--- 5.4 لغو گرب طرف مقابل
   if(bullBreak && lgPend) lgPend=false;
   if(bearBreak && hgPend) hgPend=false;
   DpSwingClose72(i); // completed full native swing, not the opposite rising/falling leg
  }
//--- 5.5 تکمیل سوینگ → استخر (ماژور: با Close | مینور: با Close یا پیوت سایه)
void CTsmcEngine::DoneSH(const int i)
  {
   if(InOneCandle(pSHbar,pSHtop,true,i)) { pSH=false; return; }
   sh.Push(pSHtop,pSHbar,i);   // 2.91
   double rl1; int rlb1; LowRange(pSHbar,i,rl1,rlb1);
   double o=IsNa(pSHorig)?pSHbase:pSHorig, r=IsNa(rl1)?pSHbase:rl1;
   sh.PushZ(MathMin(pSHbase,MathMin(o,r)));
/*DP68_BEGIN*/
   sh.Span68(pSHbase<=o?pSHbaseBar68:pSHstart68,MathMin(pSHbase,o));
/*DP68_END*/

   pSH=false;
  }
void CTsmcEngine::DoneSL(const int i)
  {
   if(InOneCandle(pSLbar,pSLbot,false,i)) { pSL=false; return; }
   sl.Push(pSLbot,pSLbar,i);   // 2.91
   double rh1; int rhb1; HighRange(pSLbar,i,rh1,rhb1);
   double o=IsNa(pSLorig)?pSLbase:pSLorig, r=IsNa(rh1)?pSLbase:rh1;
   sl.PushZ(MathMax(pSLbase,MathMax(o,r)));
/*DP68_BEGIN*/
   sl.Span68(pSLbase>=o?pSLbaseBar68:pSLstart68,MathMax(pSLbase,o));
/*DP68_END*/

   pSL=false;
  }
void CTsmcEngine::DoneRSH(const int i)
  {
   if(InOneCandle(rwSHbar,rwSHtop,true,i)) { rwSH=false; return; }
   rsh.Push(rwSHtop,rwSHbar,i);   // 2.91
   int from=rsl.Size()>0?MathMax(rsl.b[rsl.Size()-1],rwSHbar-100):rwSHbar-20;
   double ro1; int rob1; LowRange(from,rwSHbar,ro1,rob1);
   double rl2; int rlb2; LowRange(rwSHbar,i,rl2,rlb2);
   rsh.PushZ(MathMin(rwSHbase,MathMin(IsNa(ro1)?rwSHbase:ro1,IsNa(rl2)?rwSHbase:rl2)));
/*DP68_BEGIN*/
   rsh.Span68(IsNa(ro1) || rwSHbase<=ro1?rwSHstart68:rob1,MathMin(rwSHbase,IsNa(ro1)?rwSHbase:ro1));
/*DP68_END*/

   rwSH=false;
  }
void CTsmcEngine::DoneRSL(const int i)
  {
   if(InOneCandle(rwSLbar,rwSLbot,false,i)) { rwSL=false; return; }
   rsl.Push(rwSLbot,rwSLbar,i);   // 2.91
   int from=rsh.Size()>0?MathMax(rsh.b[rsh.Size()-1],rwSLbar-100):rwSLbar-20;
   double ro2; int rob2; HighRange(from,rwSLbar,ro2,rob2);
   double rh2; int rhb2; HighRange(rwSLbar,i,rh2,rhb2);
   rsl.PushZ(MathMax(rwSLbase,MathMax(IsNa(ro2)?rwSLbase:ro2,IsNa(rh2)?rwSLbase:rh2)));
/*DP68_BEGIN*/
   rsl.Span68(IsNa(ro2) || rwSLbase>=ro2?rwSLstart68:rob2,MathMax(rwSLbase,IsNa(ro2)?rwSLbase:ro2));
/*DP68_END*/

   rwSL=false;
  }

/*DP69_BEGIN*/

void CTsmcEngine::DpLegAdd69(const bool high,const bool primary,const int pivot,const int origin,const double base,const double peak)
  {
   if(pivot<0 || pivot!=cur || InOneCandle(pivot,peak,high,cur)) return;
   // Derived receipts only. Retain 5000bars: wider than native FindDP's <1500bar source domain.
   int n=ArraySize(dpLeg69),drop=0;
   while(drop<n && dpLeg69[drop].pivot<cur-5000) drop++;
   if(drop>0) {ArrayRemove(dpLeg69,0,drop);n-=drop;/*PERF78_DROP*/dpOpenReady78=false;}
   //81 Reserve physical storage only: logical size/order and all receipts unchanged.
   // If reserve cannot be obtained, retry the exact old logical allocation.
   if(ArrayResize(dpLeg69,n+1,512)!=n+1 && ArrayResize(dpLeg69,n+1)!=n+1) return;
   /*PERF79_ORDER_BEGIN*/
   if(n==0) dpSorted79=true;
   else if(dpLeg69[n-1].pivot>pivot) dpSorted79=false;
   /*PERF79_ORDER_END*/
   // A native pending primary may merge several turns in pSHorig/pSLorig. Temporal ownership
   // starts at the most recent FORMED opposite native pivot, even if not completed yet.
   int from69=origin,op69=NA_I;double base69=base;
   for(int k=n-1;k>=0;k--)
     {
      /*PERF79_STOP*/if(dpSorted79 && op69!=NA_I && dpLeg69[k].pivot<dpLeg69[op69].pivot) break;
      if(dpLeg69[k].high==high || dpLeg69[k].pivot>=pivot || dpLeg69[k].seen>cur) continue;
      if(op69==NA_I || dpLeg69[k].pivot>dpLeg69[op69].pivot || (dpLeg69[k].pivot==dpLeg69[op69].pivot && dpLeg69[k].primary && !dpLeg69[op69].primary)) op69=k;
     }
   if(op69!=NA_I) {from69=dpLeg69[op69].pivot;base69=dpLeg69[op69].peak;}
   TDpLeg69 leg;leg.high=high;leg.primary=primary;leg.pivot=pivot;leg.seen=cur;
   //72 Keep the original native LEFT provenance separately from69's opposite-leg receipt.
   // Completion is the FIRST strict close beyond that left boundary, observed forward only.
   leg.nativeLeft72=origin;leg.nativeBase72=base;leg.fullClose72=NA_I;leg.superseded72=false;
   /*PERF79_SUPER_BEGIN*/
   int scan79=dpOpenReady78?dpOpenCount78:n;
   for(int q79=scan79-1;q79>=0;q79--)
     {
      int k=dpOpenReady78?dpOpen78[q79]:q79;
      /*PERF79_SUPER_END*/
      if(dpLeg69[k].high!=high || dpLeg69[k].primary!=primary || dpLeg69[k].fullClose72!=NA_I || dpLeg69[k].superseded72) continue;
      if(dpLeg69[k].nativeLeft72==origin && (high?peak>=dpLeg69[k].peak:peak<=dpLeg69[k].peak)) dpLeg69[k].superseded72=true;
     }
   leg.origin=from69;leg.base=base69;leg.peak=peak;dpLeg69[n]=leg;dpLegVer69++;
   /*PERF78_APPEND_BEGIN*/
   if(dpOpenReady78)
     {
      if(dpOpenCount78>=ArraySize(dpOpen78) && ArrayResize(dpOpen78,dpOpenCount78+1,512)!=dpOpenCount78+1) dpOpenReady78=false;
      else dpOpen78[dpOpenCount78++]=n;
     }
   /*PERF78_APPEND_END*/
  }
void CTsmcEngine::DpRawLeg69(const bool high,const int i)
  {
   // Same native LEFT-range formula as DoneRSH/RSL, frozen NOW, never a future return leg.
   if(high)
     {
      int from=rsl.Size()>0?MathMax(rsl.b[rsl.Size()-1],rwSHbar-100):rwSHbar-20;
      double v;int b;LowRange(from,rwSHbar,v,b);
      DpLegAdd69(true,false,i,IsNa(v) || rwSHbase<=v?rwSHstart68:b,MathMin(rwSHbase,IsNa(v)?rwSHbase:v),rwSHtop);
     }
   else
     {
      int from=rsh.Size()>0?MathMax(rsh.b[rsh.Size()-1],rwSLbar-100):rwSLbar-20;
      double v;int b;HighRange(from,rwSLbar,v,b);
      DpLegAdd69(false,false,i,IsNa(v) || rwSLbase>=v?rwSLstart68:b,MathMax(rwSLbase,IsNa(v)?rwSLbase:v),rwSLbot);
     }
  }

/*DP69_END*/

//72 Pure observer: never changes native pools, pending swings, liquidity or trading state.
//78 Derived open-receipt index ONLY. Closed/superseded receipts remain in dpLeg69.
// No history limit, swing rule, close boundary or trading-state change.
void CTsmcEngine::DpSwingClose72(const int i)
  {
   if(!dpOpenReady78)
     {
      int n78=ArraySize(dpLeg69);
      if(ArrayResize(dpOpen78,n78,512)!=n78) {DpSwingCloseSlow78(i);return;}
      dpOpenCount78=0;
      for(int k78=0;k78<n78;k78++)
         if(dpLeg69[k78].fullClose72==NA_I && !dpLeg69[k78].superseded72) dpOpen78[dpOpenCount78++]=k78;
      dpOpenReady78=true;
     }
   int kept78=0;
   for(int q78=0;q78<dpOpenCount78;q78++)
     {
      int k=dpOpen78[q78];
      if(dpLeg69[k].fullClose72!=NA_I || dpLeg69[k].superseded72) continue;
      if(dpLeg69[k].pivot<i && dpLeg69[k].nativeLeft72>=0 && dpLeg69[k].nativeLeft72<=dpLeg69[k].pivot && !IsNa(dpLeg69[k].nativeBase72))
         if(dpLeg69[k].high?C[i]<dpLeg69[k].nativeBase72:C[i]>dpLeg69[k].nativeBase72)
           {dpLeg69[k].fullClose72=i;dpLegVer69++;continue;}
      dpOpen78[kept78++]=k;
     }
   dpOpenCount78=kept78;
  }
void CTsmcEngine::DpSwingCloseSlow78(const int i)
  {
   for(int k=ArraySize(dpLeg69)-1;k>=0;k--)
     {
      if(dpLeg69[k].fullClose72!=NA_I || dpLeg69[k].superseded72 || dpLeg69[k].pivot>=i) continue;
      if(dpLeg69[k].nativeLeft72<0 || dpLeg69[k].nativeLeft72>dpLeg69[k].pivot || IsNa(dpLeg69[k].nativeBase72)) continue;
      if(dpLeg69[k].high?C[i]<dpLeg69[k].nativeBase72:C[i]>dpLeg69[k].nativeBase72)
        {dpLeg69[k].fullClose72=i;dpLegVer69++;}
     }
  }
