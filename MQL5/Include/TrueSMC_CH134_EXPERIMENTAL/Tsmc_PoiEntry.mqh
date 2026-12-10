// 14.291 actual direct POI routing. Included AFTER MtCand; core/globals precede it.
#ifndef TSMC_POIENTRY_MQH
#define TSMC_POIENTRY_MQH
PeState g_pe[6]; // level major/minor/subminor x EX/MPL,DP; structure chain only
long g_peIds[6],g_peSerial=0,g_peTry=0,g_peTaken=0,g_peTouch=0,g_peDead=0;
long g_peSweep=0,g_peZoneScSkip=0,g_pePoiScob=0,g_peMotherTry=0,g_peMotherTaken=0;
long g_peMotherSeen=0; int g_peMotherDir=0;
int g_peReason[6];
long g_peBoot=0;
void PeScobInit();
long g_peChTaken55=0;
void PeChInit55();
void PeChTick55();
bool PeChArm55(CTsmcEngine *trigger,CTsmcEngine *owner,const int layer,const int dir,const datetime confirmed,const double stop,const double target,const int source,const string event);
void PeFlipInit();
void PeFlipRefresh();
bool PeInit()
  {
   g_chOrigin357=0;g_chBlocked357=0;ArrayInitialize(g_chSeen357,0);
   TsEntryInit55();PeScobInit();PeChInit55();PeFlipInit();
   g_pePermit=0; g_peMotherSeen=0; g_peMotherDir=0;
   for(int i=0;i<6;i++) { PeReset(g_pe[i]); g_peIds[i]=0; g_peReason[i]=-1; }
   if(TsLogAllowed(1,371)) PrintFormat("TrueSMC CH_ORIGIN357_CFG | enabled=%d mode=SOURCE_ORIGIN levels=MAJOR_MINOR_SUB chains=STRUCTURE_ENTRY unknown=DENY laterBOS=KEEP_ORIGIN standaloneLiquiditySC=CONFIRMATION_LEG manual=UNCHANGED",(int)InpChOriginOnly);
   if(!InpPeOn) return true;
   if(InpAcMode!=2 || !MathIsValidNumber(InpPeMaxDistPrice) || InpPeMaxDistPrice<0 || InpPeRetrySec<1)
     { /*P294*/{if(TsLogAllowed(2,28)) Print("TrueSMC PE_CONFIG | invalid parameters: hybrid requires InpAcMode=2, priceDistance>=0, retry>=1");} return false; }
   long accountMode=AccountInfoInteger(ACCOUNT_MARGIN_MODE);
   bool hedging=accountMode==ACCOUNT_MARGIN_MODE_RETAIL_HEDGING;
   /*P294*/{if(TsLogAllowed(2,29)) PrintFormat("TrueSMC PE_ACCOUNT | mode=%d hedging=%d hedgeRequested=%d directionCloseDisabled=%d | sym=%s",(int)accountMode,(int)hedging,(int)InpPeHedge,(int)InpPeHedge,_Symbol);}
   if(InpPeHedge && !hedging) /*P294*/{if(TsLogAllowed(0,30)) Print("TrueSMC PE_ACCOUNT_WARNING | NETTING/EXCHANGE account cannot hold independent BUY and SELL on one symbol; opposite fills can reduce/close/reverse the existing position. Use a HEDGING test account. No software switch changes broker accounting.");}
   /*P294*/{if(TsLogAllowed(2,31)) PrintFormat("TrueSMC PE_CONFIG | v=14.294 ACTIVE direct=DISABLED366 structure major/minor/subminor | sweep=SCOB_ONLY | maxDistPrice=%.5f touchExpiry=NONE retrySec=%d | dedup=once_per_direct_zone_and_once_per_CH_or_SCOB_event | mother=POI_THEN_CH poiScob=ON transition=DIRECTIONAL_ONLY scobArm=CONFIRMATION scobWait=UNTIL_DIRECTION_NEAR_OR_FAILED scobExpiry=NONE oppositePositions=INDEPENDENT_IF_HEDGE_ENABLED flipDirect=DISABLED366 flipFreshBOSGate=NOT_APPLIED no_addons | sym=%s",InpPeMaxDistPrice,InpPeRetrySec,_Symbol);}
   return true;
  }
// Only engine state available NOW is bound. Never import historical zTch/dTch/zTB/dTB.
// A previously touched but currently distant zone does not acquire a retroactive touch.
void PeRefresh()
  {
   if(!InpPeOn || !gReady || gChA==NULL) return;
   if(g_peBoot==0) g_peBoot=(long)TimeCurrent();
   PeFlipRefresh(); // actual confirmed active/fixed flip sources, no historical touches
   for(int a=0;a<3;a++)
     {
      CTsmcEngine *e=(a==0)?gChA.Maj():((a==1)?gChA.mi:gChA.si);
      for(int z=0;z<2;z++)
        {
         int n=2*a+z;
         if(e==NULL) { g_pe[n].live=false; continue; }
         bool available=(z==0)?(e.zOn && !e.zProv && !e.zSrch && ((e.zTyp==1)?InpPeEX:InpPeMPL)):(e.dOn && !e.zSrch && InpPeDP);
         double top=(z==0)?e.zTop:e.dTop,bot=(z==0)?e.zBot:e.dBot;
         int b=(z==0)?e.zBorn:e.dBorn;
         if(!available || IsNa(top) || IsNa(bot) || !MathIsValidNumber(top) || !MathIsValidNumber(bot) || top<=bot || bot<=0 || b<0 || b>=ArraySize(e.T) || (e.zDir!=1 && e.zDir!=-1))
           { g_pe[n].live=false; continue; }
         long born=(long)e.T[b];
         if(!PeSame(g_pe[n],top,bot,e.zDir,born,_Point*0.1))
           {
            PeBind(g_pe[n],top,bot,e.zDir,born,(long)TimeCurrent());
            g_pe[n].origin357=e.TradeOrigin357(b);
            ChObserve357(g_pe[n].origin357,"POI",0,a,born);
            g_peSerial++;g_peIds[n]=g_peSerial;g_peReason[n]=-1;
            /*P294*/{if(TsLogAllowed(2,32)) PrintFormat("TrueSMC PE_BIND | zone=%I64d slot=%d typ=%d d=%d born=%I64d observed=%I64d bot=%.5f top=%.5f locked=%d | sym=%s",g_peIds[n],n,z==1?3:(e.zTyp==1?1:2),e.zDir,born,(long)TimeCurrent(),bot,top,(int)g_pe[n].used,_Symbol);}
           }
         g_pe[n].live=true;
        }
     }
   // Deduplicate only AFTER all slots refresh; an obsolete inactive box cannot lock a new source.
   for(int n=0;n<6;n++)
      if(g_pe[n].live && !g_pe[n].used)
         for(int k=0;k<6;k++)
            if(k!=n && g_pe[k].live && g_pe[k].used && g_pe[k].dir==g_pe[n].dir && MathAbs(g_pe[k].top-g_pe[n].top)<=_Point*0.1 && MathAbs(g_pe[k].bot-g_pe[n].bot)<=_Point*0.1)
              { g_pe[n].used=true; break; }
  }
// Runs AFTER new-bar engine/context updates and existing exit management on each quote.
void PeTick()
  {
   if(!Ts71Live((int)InpStructTF)) return; //71 defer touch/failure, do not consume quote
   if(!InpPeOn || !gReady || gChA==NULL) return;
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID),ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   if(bid<=0 || ask<bid) return;
   long now=(long)TimeCurrent();
   int direction=MtBigPictureDir();
   for(int n=0;n<6;n++)
     {
      if(!g_pe[n].live || g_pe[n].dead) continue;
      long previous=g_pe[n].touch;
      PePrice(g_pe[n],bid,now);
      if(g_pe[n].dead)
        {
         g_peDead++;
         /*P294*/{if(TsLogAllowed(2,33)) PrintFormat("TrueSMC PE_INVALID | zone=%I64d slot=%d bid=%.5f | sym=%s",g_peIds[n],n,bid,_Symbol);}
         continue;
        }
      if(previous==0 && g_pe[n].touch>0)
        {
         g_peTouch++;
         /*P294*/{if(TsLogAllowed(2,34)) PrintFormat("TrueSMC PE_TOUCH | zone=%I64d slot=%d d=%d bias=%d t=%I64d bid=%.5f | sym=%s",g_peIds[n],n,g_pe[n].dir,direction,now,bid,_Symbol);}
        }
      if(!ChOriginAllowed357(InpChOriginOnly,g_pe[n].origin357)) continue;
      if(g_pe[n].used) continue; // direct consumed; source still tracks failures for independent mother/SC
      double px=g_pe[n].dir>0?ask:bid;
      if(g_pe[n].touch>0)
        {
         double distance=g_pe[n].dir>0?px-g_pe[n].top:g_pe[n].bot-px;
         int reason=(direction!=g_pe[n].dir)?2:(distance>InpPeMaxDistPrice)?3:0;
         if(reason!=g_peReason[n])
           {
            g_peReason[n]=reason;
            /*P294*/{if(TsLogAllowed(2,35)) PrintFormat("TrueSMC PE_STATE | zone=%I64d code=%d bias=%d ageSec=%I64d distPrice=%.5f | sym=%s",g_peIds[n],reason,direction,now-g_pe[n].touch,distance,_Symbol);}
           }
        }
      if(!PeRoute(true,1,1,1)) continue; //366 direct touch is context ONLY
      if(!PeReady(g_pe[n],direction,px,InpPeMaxDistPrice,(long)InpPeRetrySec,now)) continue;
      int a=n/2,z=n%2;
      CTsmcEngine *e=(a==0)?gChA.Maj():((a==1)?gChA.mi:gChA.si);
      if(e==NULL) continue;
      int typ=z==1?3:(e.zTyp==1?1:2);
      double sl=NormalizeDouble(g_pe[n].dir>0?g_pe[n].bot-SlBuf():g_pe[n].top+SlBuf(),_Digits);
      g_pe[n].retry=now;g_peTry++;
      int beforeId=g_mtId;
      g_chOrigin357=g_pe[n].origin357;g_pePermit=1;
      bool ok=MtCand(typ,0,a,g_pe[n].dir,1,-1,g_pe[n].top,g_pe[n].bot,sl,sl);
      g_pePermit=0;g_chOrigin357=0;
      /*P294*/{if(TsLogAllowed(2,36)) PrintFormat("TrueSMC PE_ORDER | zone=%I64d slot=%d id=%d typ=%d d=%d ageSec=%I64d distPrice=%.5f slRequested=%.5f ok=%d | sym=%s",g_peIds[n],n,g_mtId>beforeId?g_mtId:0,typ,g_pe[n].dir,now-g_pe[n].touch,(g_pe[n].dir>0?px-g_pe[n].top:g_pe[n].bot-px),sl,(int)ok,_Symbol);}
      if(ok)
        {
         g_pe[n].used=true;g_peTaken++;
         for(int k=0;k<6;k++)
            if(g_pe[k].live && g_pe[k].dir==g_pe[n].dir && MathAbs(g_pe[k].top-g_pe[n].top)<=_Point*0.1 && MathAbs(g_pe[k].bot-g_pe[n].bot)<=_Point*0.1) g_pe[k].used=true;
        }
     }
  }
// Fresh MAJOR entry-TF CH after an actually observed valid POI touch.
// No liquidity-only trigger can enter here: a live touched POI is mandatory.
// Select ONE nearest source per major CH. Direct/SCOB use separate identities.
bool PeMotherBar()
  {
   if(!Ts71Live((int)InpStructTF) || !Ts71Live((int)InpEntryTF)) return false; //71
   if(InpStructuralSL) return false; // deny BEFORE consuming CH identity/watermark
   if(!InpPeOn || !gReady || gChB==NULL || gChB.ci<0) return false;
   CTsmcEngine *e=gChB.Maj();
   if(e==NULL || e.evBullCH==e.evBearCH) return false;
   int last=gChB.done[gChB.ci];
   if(last<0 || last>=ArraySize(e.T)) return false;
   long confirmed=(long)e.T[last]+PeriodSeconds(e.tf),now=(long)TimeCurrent();
   int dir=e.evBullCH?1:-1;
   if(confirmed<=g_peBoot || confirmed>now || now-confirmed>PeriodSeconds(InpEntryTF)) return false;
   if(g_peMotherSeen==confirmed && g_peMotherDir==dir) return false;
   g_peMotherSeen=confirmed;g_peMotherDir=dir;
   int bias=MtBigPictureDir();
   if(bias==0 || bias!=dir)
     {
      /*P294*/{if(TsLogAllowed(2,37)) PrintFormat("TrueSMC PE_MOTHER_SKIP | event=%I64d d=%d bias=%d reason=NEUTRAL_OR_OPPOSITE | sym=%s",confirmed,dir,bias,_Symbol);}
      return false;
     }
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID),ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   if(bid<=0 || ask<bid) return false;
   double px=dir>0?ask:bid,bestDist=0;
   int selected=-1;
   for(int n=0;n<6;n++)
     {
      if(!g_pe[n].live || g_pe[n].dead || g_pe[n].touch<=0 || g_pe[n].dir!=dir || !ChOriginAllowed357(InpChOriginOnly,g_pe[n].origin357)) continue;
      long priorTouch=g_pe[n].touch;
      PePrice(g_pe[n],bid,now);
      if(g_pe[n].dead)
        {
         g_peDead++;
         /*P294*/{if(TsLogAllowed(2,33)) PrintFormat("TrueSMC PE_INVALID | zone=%I64d slot=%d bid=%.5f | sym=%s",g_peIds[n],n,bid,_Symbol);}
         continue;
        }
      // Do not manufacture a pre-CH touch from the first quote AFTER confirmation.
      PeState source=g_pe[n];source.touch=priorTouch;
      if(!PeMotherReady(source,bias,px,InpPeMaxDistPrice,confirmed,now)) continue;
      double dist=dir>0?px-source.top:source.bot-px;
      if(dist<0) dist=0;
      if(selected<0 || dist<bestDist) { selected=n;bestDist=dist; }
     }
   if(selected<0)
     {
      /*P294*/{if(TsLogAllowed(2,39)) PrintFormat("TrueSMC PE_MOTHER_SKIP | event=%I64d d=%d bias=%d reason=NO_PRIOR_LIVE_NEAR_POI_TOUCH | sym=%s",confirmed,dir,bias,_Symbol);}
      return false;
     }
   int n=selected;
   double sl=NormalizeDouble(dir>0?g_pe[n].bot-SlBuf():g_pe[n].top+SlBuf(),_Digits);
   int beforeId=g_mtId;g_peMotherTry++;
   if(InpStructuralSL) return false;
   TsExactArm377(dir>0?g_pe[n].bot:g_pe[n].top,ExactStructureTarget377(ExactOwner377(0,n/2),dir>0));
   g_chOrigin357=g_pe[n].origin357;g_pePermit=3;
   bool ok=MtCand(7,1,0,dir,1,n/2,g_pe[n].top,g_pe[n].bot,sl,sl);
   TsExactClear377();
   g_pePermit=0;g_chOrigin357=0;
   if(ok) g_peMotherTaken++;
   /*P294*/{if(TsLogAllowed(2,40)) PrintFormat("TrueSMC PE_MOTHER_ORDER | event=%I64d zone=%I64d slot=%d id=%d typ=7 d=%d bias=%d distPrice=%.5f ok=%d | sym=%s",confirmed,g_peIds[n],n,g_mtId>beforeId?g_mtId:0,dir,bias,bestDist,(int)ok,_Symbol);}
   return ok;
  }
//366 Real engine-triggered major entry-TF CH (liquidity OR POI); no naked CH.
// Uses the engine's same-bar completed trigger flag, not current source-origin alone.
bool PeTriggeredCh366()
  {
   if(!InpPeOn || !gReady || gChB==NULL || gChB.ci<0) return false;
   CTsmcEngine *e=gChB.Maj();
   if(e==NULL || !e.trgAny || e.evBullCH==e.evBearCH) return false;
   int last=gChB.done[gChB.ci];if(last<0 || last>=ArraySize(e.T)) return false;
   long confirmed=(long)e.T[last]+PeriodSeconds(e.tf),now=(long)TimeCurrent();
   int dir=e.evBullCH?1:-1;
   if(confirmed<=g_peBoot || confirmed>now || now-confirmed>PeriodSeconds(InpEntryTF)) return false;
   if(g_peMotherSeen==confirmed && g_peMotherDir==dir) return false;
   g_peMotherSeen=confirmed;g_peMotherDir=dir;
   g_chStage377="QUOTE"; // CH4 native trigger is the strategy authorization; no daily direction veto
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID),ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   if(!TsExactPositive377(bid) || !TsExactPositive377(ask) || ask<bid) {PrintFormat("TrueSMC CH4_BLOCK | confirmed=%I64d dir=%d stage=INVALID_QUOTE",confirmed,dir);return false;}
   double cx[3],far[3];int cb[3];
   cx[0]=e.tX;cx[1]=e.trB.tX;cx[2]=e.trC.tX;
   cb[0]=e.tXB;cb[1]=e.trB.tXB;cb[2]=e.trC.tXB;
   far[0]=e.tFar;far[1]=e.trB.tFar;far[2]=e.trC.tFar;
   int selected=e.trgOwnerLayer6;
   CTsmcEngine *targetOwner6=e.trgOwner6;
   if(e.trgOwnerClose6!=(datetime)confirmed || selected<0 || selected>2 || targetOwner6==NULL
      || targetOwner6!=ExactOwner377(0,selected) || cb[selected]<0 || cb[selected]>last || !TsExactPositive377(cx[selected]))
     {PrintFormat("TrueSMC CH6_BLOCK | confirmed=%I64d dir=%d stage=EXACT_NATIVE_OWNER_RECEIPT_UNAVAILABLE sourceLayer=%d",confirmed,dir,selected);return false;}
   if(!e.trgProof9 || e.trgSourceCut9!=targetOwner6.tradeCut9 || e.trgTouch9<=e.trgSourceCut9 || e.trgTouch9>confirmed || e.trgKind9=="" || !TsExactPositive377(e.trgLevel9))
     {PrintFormat("TrueSMC L9_CH_BLOCK | confirmed=%I64d reason=NO_CURRENT_PRICE_CONTACT_RECEIPT",confirmed);return false;}
   PrintFormat("TrueSMC L9_CH_SOURCE | confirmed=%I64d targetTF=%s layer=%d touch=%I64d sourceCut=%I64d source=%s level=%.8f",confirmed,TfName(targetOwner6.tf),selected,(long)e.trgTouch9,(long)e.trgSourceCut9,e.trgKind9,e.trgLevel9);
   double extreme=cx[selected],sw=dir>0?e.mL:e.mH;
   if(!IsNa(sw) && sw>0) extreme=dir>0?MathMin(extreme,sw):MathMax(extreme,sw);
   double rawStop377=InpStructuralSL?ExactStructureStop377(e,dir>0):
                     ((!IsNa(far[selected]) && far[selected]>0)?far[selected]:cx[selected]);
   string targetMode6="";
   int owner47=TsScOwnerIndex47(e);
   int source47=owner47>=0 && g_scOwners47[owner47].chTime==(datetime)confirmed?g_scOwners47[owner47].chSource:-1;
   string event47=owner47>=0?g_scOwners47[owner47].chEvent:"";
   double rawTarget377=TsScFlip54(source47)?TsScFlipTarget54(source47):ChOwnerTarget6(targetOwner6,dir>0,(datetime)now,targetMode6);
   if(TsScFlip54(source47)) targetMode6="FROZEN_FLIP_DEPARTURE54_OR_EXPIRED";
   long taken55=g_peChTaken55;
   if(!PeChArm55(e,targetOwner6,selected,dir,(datetime)confirmed,rawStop377,rawTarget377,source47,event47)) return false;
   PeChTick55(); // immediate attempt on completed native CH, same registry remains if RR insufficient
   bool ok=g_peChTaken55>taken55;
   return ok;
  }
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_ChEntry55.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_ScobEntry.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_FlipEntry.mqh>
void PeFinish()
  {
   TsScenarioFinish47();
   PeScobFinish();PeFlipFinish();
   if(TsLogAllowed(1,372)) PrintFormat("TrueSMC CH_ORIGIN357_SUMMARY | enabled=%d sourcesCH=%I64d sourcesBOS=%I64d sourcesUnknown=%I64d boundaryBlocked=%I64d",(int)InpChOriginOnly,g_chSeen357[1],g_chSeen357[2],g_chSeen357[0],g_chBlocked357);
   if(InpPeOn) /*P294*/{if(TsLogAllowed(1,41)) PrintFormat("TrueSMC PE_SUMMARY | bound=%I64d touched=%I64d invalid=%I64d attempts=%I64d directTaken=%I64d sweepEvents=%I64d invalidScobSource=%I64d poiScobEvents=%I64d motherAttempts=%I64d motherTaken=%I64d legacyRoutesBlocked=%I64d | sym=%s",g_peSerial,g_peTouch,g_peDead,g_peTry,g_peTaken,g_peSweep,g_peZoneScSkip,g_pePoiScob,g_peMotherTry,g_peMotherTaken,g_peRouteBlocked,_Symbol);}
  }
#endif
