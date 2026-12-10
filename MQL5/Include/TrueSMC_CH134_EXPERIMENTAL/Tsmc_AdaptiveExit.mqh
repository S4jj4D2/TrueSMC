// 14.291 closed-bar snapshot; per-position state is stored in MtPosRec.
#ifndef TSMC_ADAPTIVE_EXIT_MQH
#define TSMC_ADAPTIVE_EXIT_MQH
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_AdaptiveExitCore.mqh>
AxFeature g_axFeature;
datetime g_axChecked=0,g_axObserved=0;
void AxRefresh()
  {
   datetime b=iTime(_Symbol,InpEntryTF,1);
   if(b<=0) { g_axFeature.valid=false;return; }
   if(b==g_axChecked) return;
   g_axChecked=b;g_axObserved=TimeCurrent();g_axFeature.valid=false;g_axFeature.bar=(long)b;
   MqlRates r[];ArraySetAsSeries(r,true);
   if(CopyRates(_Symbol,InpEntryTF,1,64,r)!=64 || !AcRatesOk(r,64) || r[0].time!=b) return;
   for(int k=0;k<64;k++)
      if(!MathIsValidNumber(r[k].open) || !MathIsValidNumber(r[k].high) || !MathIsValidNumber(r[k].low)
         || r[k].open<r[k].low || r[k].open>r[k].high) return;
   g_axFeature.atr=AcAtr(r,14);g_axFeature.atrLong=AcAtr(r,50);
   if(!MathIsValidNumber(g_axFeature.atr) || !MathIsValidNumber(g_axFeature.atrLong)
      || g_axFeature.atr<=0.0 || g_axFeature.atrLong<=0.0) return;
   g_axFeature.close=r[0].close;g_axFeature.previousClose=r[1].close;
   g_axFeature.impulse=(r[0].close-r[3].close)/g_axFeature.atr;
   g_axFeature.low=r[1].low;g_axFeature.high=r[1].high;
   for(int k=2;k<=6;k++) { g_axFeature.low=MathMin(g_axFeature.low,r[k].low);g_axFeature.high=MathMax(g_axFeature.high,r[k].high); }
   g_axFeature.valid=true;
  }
bool AxFresh()
  {
   long age=(long)TimeCurrent()-g_axFeature.bar;
   return g_axFeature.valid && g_axObserved>0 && TimeCurrent()>=g_axObserved
          && TimeCurrent()-g_axObserved<=3*PeriodSeconds(InpEntryTF)
          && age>=PeriodSeconds(InpEntryTF) && age<=4*PeriodSeconds(InpEntryTF);
  }
int AxEntryWhy(const double distance)
  {
   if(!InpAxStopOn) return 0;
   AxRefresh();
   return AxStopWhy(true,AxFresh(),distance,g_axFeature.atr,g_axFeature.atrLong,InpAxMaxStopAtr);
  }
bool AxInit()
  {
   g_axChecked=0;g_axObserved=0;g_axFeature.valid=false;
   if(!MathIsValidNumber(InpFrictionMax) || InpFrictionMax<=0.0
      || !MathIsValidNumber(InpRkCommLot) || InpRkCommLot<0.0
      || !MathIsValidNumber(InpAxReactionR) || InpAxReactionR<=0.0
      || InpMajorChRetrySec<1)
     { /*P294*/{if(TsLogAllowed(0,179)) Print("TrueSMC 291_CONFIG_ERROR | invalid friction/reaction/major retry input");}return false; }
   if(!MathIsValidNumber(InpAxMaxStopAtr) || InpAxMaxStopAtr<=0.0
      || !MathIsValidNumber(InpAxArmAtr) || InpAxArmAtr<=0.0
      || !MathIsValidNumber(InpAxGiveAtr) || InpAxGiveAtr<=0.0
      || !MathIsValidNumber(InpAxHardAtr) || InpAxHardAtr<InpAxGiveAtr
      || !MathIsValidNumber(InpAxHardFrac) || InpAxHardFrac<=0.0 || InpAxHardFrac>=1.0
      || !MathIsValidNumber(InpAxTrailAtr) || InpAxTrailAtr<=0.0
      || !MathIsValidNumber(InpAxTrailFrac) || InpAxTrailFrac<=0.0 || InpAxTrailFrac>=1.0
      || InpAxTrailFrac>InpAxHardFrac
      || !MathIsValidNumber(InpAxBufferAtr) || InpAxBufferAtr<0.0
      || !MathIsValidNumber(InpCtArmR) || InpCtArmR<=0.0
      || !MathIsValidNumber(InpCtGiveR) || InpCtGiveR<=0.0
      || !MathIsValidNumber(InpTrLockStartR) || InpTrLockStartR<0.0
      || !MathIsValidNumber(InpTrStepR) || InpTrStepR<0.0)
     { /*P294*/{if(TsLogAllowed(0,180)) Print("TrueSMC AX_ERROR | invalid adaptive stop/exit configuration");}return false; }
   /*P294*/{if(TsLogAllowed(1,181)) PrintFormat("TrueSMC AX_CFG | version=14.294 adaptiveExit=%d maxStopATR=%.2f stopFilter=%d unlimitedEntries=%d disableDDBrakes=%d giveATR=%.2f hardATR=%.2f hardFraction=%.2f | legacyArmGiveAreFloors=1 | sym=%s",
               (int)InpAxOn,InpAxMaxStopAtr,(int)InpAxStopOn,(int)InpUnlimitedEntries,(int)InpDisableDdBrakes,InpAxGiveAtr,InpAxHardAtr,InpAxHardFrac,_Symbol);}
   if(InpUnlimitedEntries || InpDisableDdBrakes)
      /*P294*/{if(TsLogAllowed(0,182)) Print("TrueSMC AX_RISK_WARNING | no aggregate entry/risk cap and/or drawdown sizing brake requested; simultaneous correlated losses and margin stop-out remain possible; no growth guarantee");}
   return true;
  }
#endif
