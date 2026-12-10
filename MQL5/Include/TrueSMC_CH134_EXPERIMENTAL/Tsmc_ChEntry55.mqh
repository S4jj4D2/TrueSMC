//55 Native triggered entry-TF CH, frozen and retried like a confirmed SCOB.
#ifndef TSMC_CHENTRY55_MQH
#define TSMC_CHENTRY55_MQH
struct PeChState55
  {
   int receipt,dir,layer,source;
   string event;
   CTsmcEngine *owner,*trigger;
   datetime ownerCut,triggerCut,confirmed;
   long retry;
   double stop,target;
  };
PeChState55 g_peCh55[];
void PeChInit55() {ArrayResize(g_peCh55,0);g_peChTaken55=0;}
void PeChRemove55(const int n)
  {int size=ArraySize(g_peCh55);for(int j=n;j<size-1;j++) g_peCh55[j]=g_peCh55[j+1];ArrayResize(g_peCh55,size-1);}
bool PeChArm55(CTsmcEngine *trigger,CTsmcEngine *owner,const int layer,const int dir,const datetime confirmed,
                const double stop,const double target,const int source,const string event)
  {
   if(trigger==NULL || owner==NULL || gChB==NULL || trigger!=gChB.Maj() || trigger.tf!=InpEntryTF
      || trigger.evBullCH==trigger.evBearCH || trigger.trgOwnerLayer6!=layer
      || owner!=ExactOwner377(0,layer) || !trigger.trgProof9 || !trigger.trgAny || trigger.trgOwner6!=owner
      || trigger.trgOwnerClose6!=confirmed || trigger.trgSourceCut9!=owner.tradeCut9
      || trigger.trgTouch9<=owner.tradeCut9 || trigger.trgTouch9>confirmed
      || (dir>0?!trigger.evBullCH:!trigger.evBearCH)) return false;
   int receipt=TsEntryBind55(source,event,7,dir,stop,target,confirmed,trigger.tf,true);
   if(!TsEntryIndex55(receipt) || g_entry55[receipt].canceled || g_entry55[receipt].filled) return false;
   if(!TsEntryAttachCh61(receipt,trigger)) {TsEntryCancel55(receipt);return false;} //61 native own-CH lifetime
   for(int k=0;k<ArraySize(g_peCh55);k++) if(g_peCh55[k].receipt==receipt) return false;
   int n=ArraySize(g_peCh55);if(ArrayResize(g_peCh55,n+1)!=n+1) return false;
   g_peCh55[n].receipt=receipt;g_peCh55[n].dir=dir;g_peCh55[n].layer=layer;g_peCh55[n].source=source;g_peCh55[n].event=event;
   g_peCh55[n].owner=owner;g_peCh55[n].trigger=trigger;g_peCh55[n].ownerCut=owner.tradeCut9;g_peCh55[n].triggerCut=trigger.tradeCut9;
   g_peCh55[n].confirmed=confirmed;g_peCh55[n].retry=0;g_peCh55[n].stop=stop;g_peCh55[n].target=target;
   PrintFormat("TrueSMC CH55_ARM | event=%s layer=%d dir=%d rawSL=%.8f rawTarget=%.8f confirmation=ENTRY_TF_TRIGGERED_CH delay=UNTIL_RR_OR_INVALID noRetouch=1",event,layer,dir,stop,target);
   return true;
  }
void PeChTick55()
  {
   static datetime ch126Last=0; // diagnostics only, throttled while a CH is queued
   if(!Ts71Live((int)InpEntryTF))
     {
      if(ArraySize(g_peCh55)>0 && TimeCurrent()-ch126Last>=10)
        { ch126Last=TimeCurrent(); PrintFormat("TrueSMC CH126_WAIT | event=%s reason=INSIDE_OR_71_HISTORY_NOT_READY",g_peCh55[0].event); }
      return; //71 freeze price-driven queue while inside
     }
   if(!InpPeOn || !gReady)
     {
      if(ArraySize(g_peCh55)>0 && TimeCurrent()-ch126Last>=10)
        { ch126Last=TimeCurrent(); PrintFormat("TrueSMC CH126_WAIT | event=%s reason=PE_OR_READY pe=%d ready=%d",g_peCh55[0].event,(int)InpPeOn,(int)gReady); }
      return;
     }
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID),ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);if(!TsScPrice47(bid) || ask<bid) return;
   long now=(long)TimeCurrent();
   for(int n=0;n<ArraySize(g_peCh55);)
     {
      CTsmcEngine *owner=g_peCh55[n].owner,*trigger=g_peCh55[n].trigger;int receipt=g_peCh55[n].receipt,dir=g_peCh55[n].dir;
      bool live=TsEntryLive55(receipt);
      bool reset=owner==NULL || trigger==NULL || owner!=ExactOwner377(0,g_peCh55[n].layer) || gChB==NULL || trigger!=gChB.Maj();
      if(!reset) reset=owner.tradeCut9!=g_peCh55[n].ownerCut || trigger.tradeCut9!=g_peCh55[n].triggerCut;
      double sl=g_peCh55[n].stop+(dir>0?-(ask-bid):(ask-bid));
      if(reset || !TsEntryIndex55(receipt) || g_entry55[receipt].canceled || g_entry55[receipt].filled || (dir>0?bid<=sl:ask>=sl))
        {
         PrintFormat("TrueSMC CH55_CANCEL | event=%s reason=TARGET_REACHED_SOURCE_FAILED_RESET_OR_STOP pendingEntry=REMOVED",g_peCh55[n].event);
         TsEntryCancel55(receipt);PeChRemove55(n);continue;
        }
      if(!live || (g_peCh55[n].retry>0 && now-g_peCh55[n].retry<(long)InpPeRetrySec))
        {
         if(!live && TsEntryIndex55(receipt) && TimeCurrent()-ch126Last>=10)
           { ch126Last=TimeCurrent(); PrintFormat("TrueSMC CH126_WAIT | event=%s reason=RECEIPT_NOT_LIVE bound=%d historyReady=%d detail=%s",g_peCh55[n].event,(int)g_entry55[receipt].bound61,(int)g_entry55[receipt].historyReady,g_entry55[receipt].invalid61); }
         n++;continue;
        }
      g_peCh55[n].retry=now;
      TsExactArm377(g_peCh55[n].stop,g_peCh55[n].target);TsScScope47(g_peCh55[n].source,g_peCh55[n].event);TsEntryScope55(receipt);
      g_peTouchProof9=true;g_chOrigin357=1;g_pePermit=6;g_peSource367=0;
      bool ok=MtCand(7,1,0,dir,0,g_peCh55[n].layer,0,0,g_peCh55[n].stop,g_peCh55[n].stop);
      PrintFormat("TrueSMC CH55_RESULT | event=%s dir=%d rawSL=%.8f rawTarget=%.8f ok=%d stage=%s minExecutableRR=%.4f",g_peCh55[n].event,dir,g_peCh55[n].stop,g_peCh55[n].target,(int)ok,g_chStage377,InpMinExecutableRR56);
      g_peTouchProof9=false;g_chOrigin357=0;g_pePermit=0;g_peSource367=-1;TsEntryClear55();TsScClearScope47();TsExactClear377();
      if(ok) {TsEntryFill55(receipt);g_peChTaken55++;PeChRemove55(n);continue;}n++;
     }
  }
#endif
