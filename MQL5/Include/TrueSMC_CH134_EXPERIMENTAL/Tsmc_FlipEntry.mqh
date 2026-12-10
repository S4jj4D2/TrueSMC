// 14.289 direct flip-zone touch entry, independent of legacy CH/SCOB trigger wait.
#ifndef TSMC_FLIPENTRY_MQH
#define TSMC_FLIPENTRY_MQH
struct PeFlipState
  {
   PeState gate;
   string event;
   int kind,level,reason;
   long checked;
   bool present;
  };
PeFlipState g_peFl[]; // includes consumed/dead identities so refresh cannot rearm the exact event
long g_peFlBound=0,g_peFlTouch=0,g_peFlTry=0,g_peFlTaken=0,g_peFlInvalid=0;
void PeFlipInit()
  {
   ArrayResize(g_peFl,0);
   g_peFlBound=0;g_peFlTouch=0;g_peFlTry=0;g_peFlTaken=0;g_peFlInvalid=0;
  }
void PeFlipSource(CTsmcEngine *e,const int kind,const int level,const int side,
                  const int ob,const int broken,const double top,const double bot)
  {
   if(e==NULL || side<0 || side>1 || ob<0 || broken<0 || ob>=ArraySize(e.T) || broken>=ArraySize(e.T)) return;
   if(IsNa(top) || IsNa(bot) || !MathIsValidNumber(top) || !MathIsValidNumber(bot) || bot<=0 || top<=bot) return;
   long now=(long)TimeCurrent(),born=(long)e.T[ob],confirmed=(long)e.T[broken]+PeriodSeconds(e.tf);
   if(born<=0 || born>now || confirmed>now) return;
   int last=e.cur;
   if(last>=ArraySize(e.T)) last=ArraySize(e.T)-1;
   if(last>=ArraySize(e.H)) last=ArraySize(e.H)-1;
   if(last>=ArraySize(e.L)) last=ArraySize(e.L)-1;
   if(last<broken) return;
   int dir=side==1?1:-1;
   // Same timeframe/formation/box seen in several levels is ONE direct flip event.
   string event=IntegerToString((int)e.tf)+":"+IntegerToString(dir)+":"+IntegerToString(born)+":"+IntegerToString(confirmed)+":"+DoubleToString(top,_Digits)+":"+DoubleToString(bot,_Digits);
   //357 Do not let an equal-price BOS owner shadow a distinct CH owner.
   // OFF keeps the exact356 dedup key; ON separates source-origin identities.
   if(InpChOriginOnly) event+=":O"+IntegerToString(e.TradeOrigin357(broken));
   int n=-1;
   for(int k=0;k<ArraySize(g_peFl);k++) if(g_peFl[k].event==event) { n=k;break; }
   if(n<0)
     {
      n=ArraySize(g_peFl);
      if(ArrayResize(g_peFl,n+1)!=n+1) { /*P294*/{if(TsLogAllowed(0,267)) Print("TrueSMC PE_FLIP_ERROR | reason=ALLOCATION_FAILED");}return; }
      PeBind(g_peFl[n].gate,top,bot,dir,born,now);
      g_peFl[n].gate.origin357=e.TradeOrigin357(broken);
      ChObserve357(g_peFl[n].gate.origin357,"FLIP",kind,level,confirmed); // DO NOT import fTB/fxU or historical contacts
      g_peFl[n].event=event;g_peFl[n].kind=kind;g_peFl[n].level=level;g_peFl[n].reason=-1;g_peFl[n].checked=0;
      g_peFlBound++;
      /*P294*/{if(TsLogAllowed(2,268)) PrintFormat("TrueSMC PE_FLIP_BIND | event=%s typ=4 kind=%d a=%d d=%d born=%I64d confirmed=%I64d top=%.5f bot=%.5f | sym=%s",event,kind,level,dir,born,confirmed,top,bot,_Symbol);}
     }
   g_peFl[n].present=true;g_peFl[n].gate.live=true;
   // Fixed drawings may outlive a price failure. Historical CLOSED bars may reject a
   // failed source, but may NEVER provide its required live entry touch.
   if(!g_peFl[n].gate.dead && !g_peFl[n].gate.used)
     {
      for(int j=last;j>broken && (long)e.T[j]>g_peFl[n].checked;j--)
         if(dir>0?e.L[j]<bot:e.H[j]>top)
           {
            g_peFl[n].gate.dead=true;g_peFlInvalid++;
            /*P294*/{if(TsLogAllowed(2,269)) PrintFormat("TrueSMC PE_FLIP_INVALID | event=%s reason=CLOSED_BAR_FAR_EDGE_FAILED bar=%I64d | sym=%s",event,(long)e.T[j],_Symbol);}break;
           }
      g_peFl[n].checked=(long)e.T[last];
     }
  }
void PeFlipRefresh()
  {
   if(!InpPeOn || !InpPeFlip || !gReady) return;
   for(int n=0;n<ArraySize(g_peFl);n++) g_peFl[n].present=false;
   for(int kind=0;kind<2;kind++)
     {
      CChain *ch=kind==0?gChA:gChB;
      if(ch==NULL) continue;
      for(int level=0;level<3;level++)
        {
         CTsmcEngine *e=level==0?ch.Maj():(level==1?ch.mi:ch.si);
         if(e==NULL || e.noFlipTrade) continue;
         for(int side=0;side<2;side++)
            if(e.fSt[side]>0 && !e.fPrv[side]) PeFlipSource(e,kind,level,side,e.fK[side],e.fBrk[side],e.fT[side],e.fB[side]);
         // A reacted flip may move from fSt to the engine's fixed-but-retained source list.
         // Follow that lifecycle without losing OUR observed touch; never manufacture a past touch.
         int count=ArraySize(e.fxK);
         if(count>ArraySize(e.fxBk)) count=ArraySize(e.fxBk);
         if(count>ArraySize(e.fxD)) count=ArraySize(e.fxD);
         if(count>ArraySize(e.fxTp)) count=ArraySize(e.fxTp);
         if(count>ArraySize(e.fxBt)) count=ArraySize(e.fxBt);
         for(int x=0;x<count;x++) PeFlipSource(e,kind,level,e.fxD[x],e.fxK[x],e.fxBk[x],e.fxTp[x],e.fxBt[x]);
        }
     }
   for(int n=0;n<ArraySize(g_peFl);n++)
     {
      if(!g_peFl[n].present && g_peFl[n].gate.live)
        {
         if(!g_peFl[n].gate.dead && !g_peFl[n].gate.used)
           {
            g_peFl[n].gate.dead=true;g_peFlInvalid++;
            /*P294*/{if(TsLogAllowed(2,270)) PrintFormat("TrueSMC PE_FLIP_INVALID | event=%s reason=SOURCE_WITHDRAWN | sym=%s",g_peFl[n].event,_Symbol);}
           }
         g_peFl[n].gate.live=false;
        }
     }
  }
void PeFlipTick()
  {
   if(!InpPeOn || !InpPeFlip || !gReady) return;
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID),ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   if(bid<=0 || ask<bid) return;
   long now=(long)TimeCurrent();int direction=MtBigPictureDir();
   for(int n=0;n<ArraySize(g_peFl);n++)
     {
      if(!g_peFl[n].gate.live || g_peFl[n].gate.dead || g_peFl[n].gate.used) continue;
      CTsmcEngine *liveOwner71=ExactOwner377(g_peFl[n].kind,g_peFl[n].level);
      if(liveOwner71==NULL || !Ts71Live((int)liveOwner71.tf)) continue; //71
      long prior=g_peFl[n].gate.touch;
      PePrice(g_peFl[n].gate,bid,now);
      if(g_peFl[n].gate.dead)
        {
         g_peFlInvalid++;
         /*P294*/{if(TsLogAllowed(2,271)) PrintFormat("TrueSMC PE_FLIP_INVALID | event=%s reason=FAR_EDGE_FAILED bid=%.5f | sym=%s",g_peFl[n].event,bid,_Symbol);}continue;
        }
      if(prior==0 && g_peFl[n].gate.touch>0)
        {
         g_peFlTouch++;
         /*P294*/{if(TsLogAllowed(2,272)) PrintFormat("TrueSMC PE_FLIP_TOUCH | event=%s kind=%d a=%d d=%d bias=%d bid=%.5f | sym=%s",g_peFl[n].event,g_peFl[n].kind,g_peFl[n].level,g_peFl[n].gate.dir,direction,bid,_Symbol);}
        }
      if(g_peFl[n].gate.touch<=0) continue;
      int dir=g_peFl[n].gate.dir;double executable=dir>0?ask:bid;
      double distance=dir>0?executable-g_peFl[n].gate.top:g_peFl[n].gate.bot-executable;
      int reason=direction==0?1:(direction!=dir?2:(distance>InpPeMaxDistPrice?3:0));
      if(reason!=g_peFl[n].reason)
        {
         g_peFl[n].reason=reason;
         /*P294*/{if(TsLogAllowed(2,273)) PrintFormat("TrueSMC PE_FLIP_STATE | event=%s code=%d bias=%d distPrice=%.5f | sym=%s",g_peFl[n].event,reason,direction,distance,_Symbol);}
        }
      if(!ChOriginAllowed357(InpChOriginOnly,g_peFl[n].gate.origin357)) continue;
      if(!PeRoute(true,5,4,2)) continue; //366 no direct-flip entry
      if(!PeReady(g_peFl[n].gate,direction,executable,InpPeMaxDistPrice,(long)InpPeRetrySec,now)) continue;
      double sl=NormalizeDouble(dir>0?g_peFl[n].gate.bot-SlBuf():g_peFl[n].gate.top+SlBuf(),_Digits);
      g_peFl[n].gate.retry=now;g_peFlTry++;int before=g_mtId;
      g_chOrigin357=g_peFl[n].gate.origin357;g_pePermit=5;
      bool ok=MtCand(4,g_peFl[n].kind,g_peFl[n].level,dir,2,-1,g_peFl[n].gate.top,g_peFl[n].gate.bot,sl,sl);
      g_pePermit=0;g_chOrigin357=0;
      /*P294*/{if(TsLogAllowed(2,274)) PrintFormat("TrueSMC PE_FLIP_ORDER | event=%s id=%d typ=4 kind=%d a=%d d=%d src=2 bias=%d distPrice=%.5f ok=%d | sym=%s",g_peFl[n].event,g_mtId>before?g_mtId:0,g_peFl[n].kind,g_peFl[n].level,dir,direction,distance,(int)ok,_Symbol);}
      if(ok) { g_peFl[n].gate.used=true;g_peFlTaken++; }
     }
  }
void PeFlipFinish()
  {
   if(InpPeOn && InpPeFlip) /*P294*/{if(TsLogAllowed(1,275)) PrintFormat("TrueSMC PE_FLIP_SUMMARY | bound=%I64d touched=%I64d invalid=%I64d attempts=%I64d taken=%I64d | sym=%s",g_peFlBound,g_peFlTouch,g_peFlInvalid,g_peFlTry,g_peFlTaken,_Symbol);}
  }
#endif
