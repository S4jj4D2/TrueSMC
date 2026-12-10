// SC5 confirmed SCOB registry. Confirmation arms; no daily-direction/proximity strategy veto.
// This is an EA-side eligibility registry, NOT a broker pending order. No age/ATR expiry.
// Included after MtCand and POI globals. Sizing, SL snapshots and exits are not recalculated here.
#ifndef TSMC_SCOBENTRY_MQH
#define TSMC_SCOBENTRY_MQH
struct PeScobState
  {
   PeState gate;
   string event;
   int kind,level,src,q,permit,reason;
   double slO,slS,sourceTop,sourceBot,rawStop377,rawTarget377;
   CTsmcEngine *source9; datetime cut9,touch9; string sourceKind9; double sourceLevel9;
   bool hasSource;
   int receipt55;
   int source47;string event47;
   long confirmed;
  };
PeScobState g_peSc[];
// Each engine/level/side exposes at most one confirmation per bar. Timestamp watermarks
// prevent replay after success/removal, without retaining every historical closed entry.
long g_peScLast[12];
long g_peScArmed=0,g_peScTry=0,g_peScTaken=0,g_peScInvalid=0;
void PeScobInit()
  {
   ArrayResize(g_peSc,0);ArrayInitialize(g_peScLast,0);
   g_peScArmed=0;g_peScTry=0;g_peScTaken=0;g_peScInvalid=0;
  }
void PeScobRemove(const int n)
  {

/*R67_OBSERVER_BEGIN*/
   if(g_r67File!=INVALID_HANDLE) TsR67Row("ENTRY_REMOVE",g_r67TF,g_peSc[n].level,g_peSc[n].gate.dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,"SEE_NATIVE_CANCEL_OR_SUCCESS_LOG",n,0,g_peSc[n].receipt55,0,0,0,0,0,g_peSc[n].event47);
/*R67_OBSERVER_END*/
   TsEntryCancel55(g_peSc[n].receipt55);
   int count=ArraySize(g_peSc);
   for(int k=n;k<count-1;k++) g_peSc[k]=g_peSc[k+1];
   ArrayResize(g_peSc,count-1);
  }
datetime PeScobBreakCut11()
  {
   datetime cut=0;
   for(int level=0;level<3;level++)
     {
      CTsmcEngine *owner=ExactOwner377(1,level);
      if(owner!=NULL && owner.tf==InpEntryTF && owner.scobBreak11>cut) cut=owner.scobBreak11;
     }
   return cut;
  }
bool PeScobArm(const int kind,const int level,const int dir,const int src,const int q,
               const int permit,const long confirmed,const double top,const double bot,
               const double slO,const double slS,const double sourceTop,const double sourceBot,const int origin357,
               const double rawStop377,const double rawTarget377,
               CTsmcEngine *source9=NULL,const bool proof9=false,const long cut9=0,const long touch9=0,
               const string sourceKind9="",const double sourceLevel9=0,const int source47=-1,const string event47="",CTsmcScob *confirmation61=NULL)
  {
   if(!TsScLive47(source47) || event47=="") return false; //47 native-confirmation receipt required
   if(source9==NULL || !proof9 || source9!=ExactOwner377(1,level) || source9.tf!=InpEntryTF
      || cut9!=(long)source9.tradeCut9 || touch9<=cut9 || touch9>confirmed || confirmed<=cut9 || sourceKind9=="") return false;
   datetime break11=PeScobBreakCut11();
   if(touch9<=(long)break11 || confirmed<=(long)break11)
     {PrintFormat("TrueSMC S11_SCOB_BLOCK | confirmed=%I64d touch=%I64d break=%I64d reason=PRE_BREAK_OR_SAME_BAR_SETUP",confirmed,touch9,(long)break11);return false;}
   if(src==0 && (!TsExactPositive377(sourceLevel9) || IsNa(sourceLevel9))) return false;
   if(sourceKind9==source9.st.txtDP && source9.DpGapBlocked19(sourceTop,sourceBot)) return false; // I19 failed DP is not a source

   if(!InpPeOn || !gReady || kind!=1 || level<0 || level>2 || (dir!=1 && dir!=-1)) return false; // E8 registry entry-chain only
   if(!TsExactPositive377(rawStop377) || !TsExactPositive377(rawTarget377)) {PrintFormat("TrueSMC SC5_BLOCK | confirmed=%I64d stage=MISSING_CONFIRMED_SL_OR_TARGET rawSL=%.8f rawTarget=%.8f",confirmed,rawStop377,rawTarget377);return false;}
   if(src==2 && (!TsScFlip54(source47) || !TsScPrice47(TsScFlipTarget54(source47)) || rawTarget377!=TsScFlipTarget54(source47)))
     {PrintFormat("TrueSMC FLIP54_BLOCK | event=%s reason=TARGET_MISSING_OR_ALREADY_REACHED",event47);return false;}
   long now=(long)TimeCurrent();
   // Freshness applies to INITIAL DISCOVERY ONLY. Once armed, the event has no age expiry.
   if(confirmed<=g_peBoot || confirmed>now || now-confirmed>PeriodSeconds(InpEntryTF)) return false;
   if(!MathIsValidNumber(top) || !MathIsValidNumber(bot) || IsNa(top) || IsNa(bot) || top<=bot || bot<=0) return false;
   if(!MathIsValidNumber(slO) || !MathIsValidNumber(slS) || IsNa(slO) || IsNa(slS) || slO<=0 || slS<=0) return false;
   bool hasSource=MathIsValidNumber(sourceTop) && MathIsValidNumber(sourceBot) && !IsNa(sourceTop) && !IsNa(sourceBot) && sourceTop>sourceBot && sourceBot>0;
   if(PeScobPermit(src==0,src==2,hasSource)!=permit || !PeRoute(true,permit,kind==0?5:6,src)) return false;
   ChObserve357(origin357,"SCOB",kind,level,confirmed);
   // SC5: confirmed SCOB source provenance is retained for audit, not a CH-origin-only strategy veto.
   int slot=kind*6+level*2+(dir>0?1:0);
   if(confirmed<=g_peScLast[slot]) return false;
   int receipt55=TsEntryBind55(source47,event47,6,dir,rawStop377,rawTarget377,(datetime)confirmed,source9.tf,proof9);
   if(!TsEntryIndex55(receipt55) || g_entry55[receipt55].canceled || g_entry55[receipt55].filled) return false;
   if(!TsEntryAttachScob61(receipt55,confirmation61) || confirmation61.E!=source9)
     {TsEntryCancel55(receipt55);return false;} //61 exact original native confirmation, no unrelated SCOB
   int n=ArraySize(g_peSc);
   if(ArrayResize(g_peSc,n+1)!=n+1)
     {
      /*P294*/{if(TsLogAllowed(0,183)) Print("TrueSMC PE_SCOB_ERROR | reason=REGISTRY_ALLOCATION_FAILED");}return false;
     }
   PeBind(g_peSc[n].gate,top,bot,dir,confirmed,now);
   g_peSc[n].gate.origin357=origin357;
   g_peSc[n].gate.touch=confirmed; // confirmation IS the trigger; never require a subsequent retouch
   g_peSc[n].source9=source9;g_peSc[n].cut9=(datetime)cut9;g_peSc[n].touch9=(datetime)touch9;g_peSc[n].sourceKind9=sourceKind9;g_peSc[n].sourceLevel9=sourceLevel9;
   PrintFormat("TrueSMC L9_SCOB_ARM | tf=%s level=%d dir=%d confirmed=%I64d touch=%I64d resetCut=%I64d source=%s sourceLevel=%.8f sourceTop=%.8f sourceBot=%.8f",TfName(source9.tf),level,dir,confirmed,touch9,cut9,sourceKind9,sourceLevel9,sourceTop,sourceBot);
   g_peSc[n].receipt55=receipt55;
   g_peSc[n].source47=source47;g_peSc[n].event47=event47;
   g_peSc[n].event=StringFormat("%d:%d:%d:%I64d",kind,level,dir,confirmed);
   g_peSc[n].kind=kind;g_peSc[n].level=level;g_peSc[n].src=src;g_peSc[n].q=q;
   g_peSc[n].permit=permit;g_peSc[n].reason=-1;g_peSc[n].confirmed=confirmed;
   g_peSc[n].slO=slO;g_peSc[n].slS=slS;g_peSc[n].hasSource=hasSource;
   g_peSc[n].sourceTop=sourceTop;g_peSc[n].sourceBot=sourceBot;
   g_peSc[n].rawStop377=rawStop377;g_peSc[n].rawTarget377=rawTarget377;
   g_peScLast[slot]=confirmed;g_peScArmed++;
/*R67_OBSERVER_BEGIN*/
   if(TsR67Ready(source9.tf)) {TsR67Row("ENTRY_ARM",g_r67TF,level,dir,(datetime)confirmed,source47,g_peSc[n].event,sourceKind9,n,0,rawStop377,rawTarget377,top,bot,touch9,cut9,event47);TsR67Flush();}
/*R67_OBSERVER_END*/

   /*P294*/{if(TsLogAllowed(2,184)) PrintFormat("TrueSMC PE_SCOB_ARM | event=%s kind=%d a=%d d=%d src=%d confirmed=%I64d top=%.5f bot=%.5f expiry=NATIVE_SCOB_LIFETIME61 retouch=NOT_REQUIRED | sym=%s",g_peSc[n].event,kind,level,dir,src,confirmed,top,bot,_Symbol);}
   return true;
  }
void PeScobTick()
  {
   if(!Ts71Live((int)InpEntryTF)) return; //71 freeze price-driven queue while inside
   if(!InpPeOn || !gReady) return;
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID),ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   if(bid<=0 || ask<bid) return;
   long now=(long)TimeCurrent(); // SC5 no daily direction/proximity strategy veto
   for(int n=0;n<ArraySize(g_peSc);)
     {
      if(g_peSc[n].kind!=1) { PeScobRemove(n);continue; } // E8 never send a non-entry-chain registration
      bool targetLive55=TsEntryLive55(g_peSc[n].receipt55);
      if(!TsEntryIndex55(g_peSc[n].receipt55) || g_entry55[g_peSc[n].receipt55].canceled || g_entry55[g_peSc[n].receipt55].filled)
        {
/*R67_OBSERVER_BEGIN*/
if(g_r67File!=INVALID_HANDLE) TsR67Row("ENTRY_CANCEL",g_r67TF,g_peSc[n].level,g_peSc[n].gate.dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,"TARGET_REACHED_OR_SOURCE_INVALID");
/*R67_OBSERVER_END*/
PrintFormat("TrueSMC ENTRY55_CANCEL | event=%s reason=TARGET_REACHED_OR_SOURCE_INVALID pendingEntry=REMOVED",g_peSc[n].event47);g_peScInvalid++;PeScobRemove(n);continue;}
      if(!targetLive55) {n++;continue;} // missing raw history pauses, never grants permission
      datetime break11=PeScobBreakCut11();
      if(g_peSc[n].touch9<=break11 || g_peSc[n].confirmed<=(long)break11)
        {
         
/*R67_OBSERVER_BEGIN*/
if(g_r67File!=INVALID_HANDLE) TsR67Row("ENTRY_CANCEL",g_r67TF,g_peSc[n].level,g_peSc[n].gate.dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,"ANY_LAYER_BOS_CH");
/*R67_OBSERVER_END*/
PrintFormat("TrueSMC S11_SCOB_CANCEL | event=%s confirmed=%I64d break=%I64d reason=ANY_LAYER_BOS_CH pendingEntry=REMOVED",g_peSc[n].event,g_peSc[n].confirmed,(long)break11);
         g_peScInvalid++;PeScobRemove(n);continue;
        }
      if(!TsScLive47(g_peSc[n].source47)) {
/*R67_OBSERVER_BEGIN*/
if(g_r67File!=INVALID_HANDLE) TsR67Row("ENTRY_CANCEL",g_r67TF,g_peSc[n].level,g_peSc[n].gate.dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,"SOURCE_FAILED_OR_RETIRED");
/*R67_OBSERVER_END*/
if(TsLogAllowed(1)) PrintFormat("TrueSMC SOURCE47_CANCEL | event=%s reason=SOURCE_FAILED_OR_RETIRED",g_peSc[n].event47);g_peScInvalid++;PeScobRemove(n);continue;}
      if(g_peSc[n].src==2 && (!TsScPrice47(TsScFlipTarget54(g_peSc[n].source47)) || g_peSc[n].rawTarget377!=TsScFlipTarget54(g_peSc[n].source47)))
        {
/*R67_OBSERVER_BEGIN*/
if(g_r67File!=INVALID_HANDLE) TsR67Row("ENTRY_CANCEL",g_r67TF,g_peSc[n].level,g_peSc[n].gate.dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,"RETURN_TARGET_REACHED_BEFORE_FILL");
/*R67_OBSERVER_END*/
PrintFormat("TrueSMC FLIP54_CANCEL | event=%s target=%.8f reason=RETURN_TARGET_REACHED_BEFORE_FILL pendingEntry=REMOVED",g_peSc[n].event47,g_peSc[n].rawTarget377);g_peScInvalid++;PeScobRemove(n);continue;}
      CTsmcEngine *owner9=g_peSc[n].source9;
      if(owner9==NULL || owner9!=ExactOwner377(1,g_peSc[n].level) || owner9.tf!=InpEntryTF
         || g_peSc[n].cut9!=owner9.tradeCut9 || g_peSc[n].touch9<=owner9.tradeCut9 || g_peSc[n].confirmed<=owner9.tradeCut9)
        {
/*R67_OBSERVER_BEGIN*/
if(g_r67File!=INVALID_HANDLE) TsR67Row("ENTRY_CANCEL",g_r67TF,g_peSc[n].level,g_peSc[n].gate.dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,"SOURCE_LIFECYCLE_RESET");
/*R67_OBSERVER_END*/
PrintFormat("TrueSMC L9_SCOB_INVALID | event=%s reason=SOURCE_LIFECYCLE_RESET oldCut=%I64d",g_peSc[n].event,(long)g_peSc[n].cut9);g_peScInvalid++;PeScobRemove(n);continue;}
      if(g_peSc[n].sourceKind9==owner9.st.txtDP && owner9.DpGapBlocked19(g_peSc[n].sourceTop,g_peSc[n].sourceBot))
        { 
/*R67_OBSERVER_BEGIN*/
if(g_r67File!=INVALID_HANDLE) TsR67Row("ENTRY_CANCEL",g_r67TF,g_peSc[n].level,g_peSc[n].gate.dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,"IDM_DP_FAILED");
/*R67_OBSERVER_END*/
PrintFormat("TrueSMC I19_DP_ENTRY_CANCEL | event=%s reason=IDM_DP_FAILED",g_peSc[n].event);g_peScInvalid++;PeScobRemove(n);continue; }
      int dir=g_peSc[n].gate.dir;
      // Native confirmation is already established. No second box/source reaction or retouch gate.
      bool sourceFailed=!TsScLive47(g_peSc[n].source47); //47 source cannot survive its own strict failure
      double stop377=g_peSc[n].rawStop377+(dir>0?-(ask-bid):(ask-bid));
      bool stopPassed=(dir>0?bid<=stop377:ask>=stop377);
      if(stopPassed) // preserve actual protection-side failure, not strategy box/source invalidation
        {
         
/*R67_OBSERVER_BEGIN*/
if(g_r67File!=INVALID_HANDLE) TsR67Row("ENTRY_CANCEL",g_r67TF,g_peSc[n].level,g_peSc[n].gate.dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,"PHYSICAL_SL_ALREADY_CROSSED");
/*R67_OBSERVER_END*/
PrintFormat("TrueSMC SC5_BLOCK | event=%s stage=PHYSICAL_SL_ALREADY_CROSSED rawSL=%.8f bid=%.8f ask=%.8f",g_peSc[n].event,g_peSc[n].rawStop377,bid,ask);
         g_peScInvalid++;
         /*P294*/{if(TsLogAllowed(2,185)) PrintFormat("TrueSMC PE_SCOB_INVALID | event=%s boxFailed=%d sourceFailed=%d stopPassed=%d bid=%.5f | sym=%s",g_peSc[n].event,(int)g_peSc[n].gate.dead,(int)sourceFailed,(int)stopPassed,bid,_Symbol);}
         PeScobRemove(n);continue;
        }
      double executable=dir>0?ask:bid;
      double distance=dir>0?executable-g_peSc[n].gate.top:g_peSc[n].gate.bot-executable;
      // Keep one-per-event and retry pacing; remove daily bias, proximity, box-side and retouch filters.
      if(!g_peSc[n].gate.live || g_peSc[n].gate.used || now<g_peSc[n].confirmed
         || (g_peSc[n].gate.retry>0 && now-g_peSc[n].gate.retry<(long)InpPeRetrySec)) {n++;continue;}
      int beforeId=g_mtId;g_peScTry++;g_peSc[n].gate.retry=now;
      g_chOrigin357=g_peSc[n].gate.origin357;g_pePermit=g_peSc[n].permit;g_peSource367=g_peSc[n].src;
      g_chStage377="EXACT_SCOPE";
      g_peTouchProof9=true;
      TsExactArm377(g_peSc[n].rawStop377,g_peSc[n].rawTarget377);
      TsScScope47(g_peSc[n].source47,g_peSc[n].event47);TsEntryScope55(g_peSc[n].receipt55);
      bool ok=MtCand(g_peSc[n].kind==0?5:6,g_peSc[n].kind,g_peSc[n].level,dir,g_peSc[n].src,g_peSc[n].q,
                     g_peSc[n].gate.top,g_peSc[n].gate.bot,g_peSc[n].slO,g_peSc[n].slS);
      PrintFormat("TrueSMC SC5_RESULT | event=%s kind=%d level=%d dir=%d rawSL=%.8f rawTarget=%.8f bid=%.8f ask=%.8f ok=%d stage=%s minExecutableRR=%.4f strategyVeto=BYPASS financialAndExactStops=RETAINED",g_peSc[n].event,g_peSc[n].kind,g_peSc[n].level,dir,g_peSc[n].rawStop377,g_peSc[n].rawTarget377,bid,ask,(int)ok,g_chStage377,InpMinExecutableRR56);

/*R67_OBSERVER_BEGIN*/
      TsR67Attempt(g_peSc[n].level,dir,(datetime)g_peSc[n].confirmed,g_peSc[n].source47,g_peSc[n].event,g_peSc[n].event47,bid,ask,g_peSc[n].rawStop377,g_peSc[n].rawTarget377,ok,g_mtId>beforeId?g_mtId:0,g_chStage377);
/*R67_OBSERVER_END*/
      TsEntryClear55();TsScClearScope47();
      TsExactClear377();
      g_peTouchProof9=false;g_pePermit=0;g_peSource367=-1;g_chOrigin357=0;
      /*P294*/{if(TsLogAllowed(2,187)) PrintFormat("TrueSMC %s | event=%s id=%d kind=%d a=%d d=%d src=%d confirmed=%I64d ageSec=%I64d distPrice=%.5f ok=%d | sym=%s",g_peSc[n].permit==2?"PE_SWEEP_ORDER":"PE_POI_SCOB_ORDER",g_peSc[n].event,g_mtId>beforeId?g_mtId:0,g_peSc[n].kind,g_peSc[n].level,dir,g_peSc[n].src,g_peSc[n].confirmed,now-g_peSc[n].confirmed,distance,(int)ok,_Symbol);}
      if(ok) { TsEntryFill55(g_peSc[n].receipt55);g_peScTaken++;PeScobRemove(n);continue; }
      n++;
     }
  }
void PeScobFinish()
  {
   if(InpPeOn) /*P294*/{if(TsLogAllowed(1,188)) PrintFormat("TrueSMC PE_SCOB_SUMMARY | armed=%I64d attempts=%I64d taken=%I64d invalid=%I64d waiting=%d | sym=%s",g_peScArmed,g_peScTry,g_peScTaken,g_peScInvalid,ArraySize(g_peSc),_Symbol);}
  }
#endif
