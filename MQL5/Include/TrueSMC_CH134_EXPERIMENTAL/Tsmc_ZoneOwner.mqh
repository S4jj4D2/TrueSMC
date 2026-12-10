// 14.291 live-touch ownership. Included after MtCost and before MtSend.
#ifndef TSMC_ZONE_OWNER_MQH
#define TSMC_ZONE_OWNER_MQH
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_ZoneOwnerCore.mqh>
struct ZoRecord { ZoBox box; string key; int tf71; };
ZoRecord g_zo[];
int g_zoOwner=-1;
void ZoInit() { ArrayResize(g_zo,0);g_zoOwner=-1; }
// Only a confirmed, currently available source may acquire ownership. No historical touch import.
void ZoConsider(CTsmcEngine *e,const int typ,const int dir,const int born,const int confirmed,
                const double top,const double bot,const double bid,const int bias)
  {
   if(e==NULL || born<0 || confirmed<0 || born>=ArraySize(e.T) || confirmed>=ArraySize(e.T)) return;
   if(!MathIsValidNumber(top) || !MathIsValidNumber(bot) || IsNa(top) || IsNa(bot)) return;
   ZoBox z;z.dir=dir;z.born=(long)e.T[born];z.top=top;z.bot=bot;z.dead=false;
   long available=(long)e.T[confirmed]+PeriodSeconds(e.tf);
   if(!ZoValid(z) || z.born>(long)TimeCurrent() || available>(long)TimeCurrent()) return;
   if(dir!=bias || !ZoInside(z,bid) || g_zoOwner>=0) return;
   string key=IntegerToString((int)e.tf)+":"+IntegerToString(typ)+":"+IntegerToString(dir)+":"+IntegerToString(z.born)+":"+IntegerToString(available)+":"+DoubleToString(top,_Digits)+":"+DoubleToString(bot,_Digits);
   for(int i=0;i<ArraySize(g_zo);i++) if(g_zo[i].key==key) return; // failed identities cannot resurrect
   int n=ArraySize(g_zo);if(ArrayResize(g_zo,n+1)!=n+1) return;
   g_zo[n].box=z;g_zo[n].key=key;g_zo[n].tf71=(int)e.tf;g_zoOwner=n;
   /*P294*/{if(TsLogAllowed(2,15)) PrintFormat("TrueSMC ZO_ACQUIRE | source=%s d=%d top=%.5f bot=%.5f touch=%I64d | sym=%s",key,dir,top,bot,(long)TimeCurrent(),_Symbol);}
  }
void ZoScanEngine(CTsmcEngine *e,const double bid,const int bias)
  {
   if(e==NULL || g_zoOwner>=0 || !Ts71Live((int)e.tf)) return; //71
   // Source choice: structure chain before entry chain; major before minor before subminor.
   if(e.zOn && !e.zProv && !e.zSrch) ZoConsider(e,e.zTyp==1?1:2,e.zDir,e.zBorn,e.zBorn,e.zTop,e.zBot,bid,bias);
   if(e.dOn && !e.zSrch) ZoConsider(e,3,e.zDir,e.dBorn,e.dBorn,e.dTop,e.dBot,bid,bias);
   if(e.noFlipTrade) return;
   for(int d=0;d<2;d++)
      if(e.fSt[d]>0 && !e.fPrv[d]) ZoConsider(e,4,d==1?1:-1,e.fK[d],e.fBrk[d],e.fT[d],e.fB[d],bid,bias);
   // A reacted D2S/S2D may remain a valid FIXED source after fSt clears.
   // Closed history may REJECT a failed box, never manufacture its required live touch.
   int count=ArraySize(e.fxK);
   if(count>ArraySize(e.fxBk)) count=ArraySize(e.fxBk);
   if(count>ArraySize(e.fxD)) count=ArraySize(e.fxD);
   if(count>ArraySize(e.fxTp)) count=ArraySize(e.fxTp);
   if(count>ArraySize(e.fxBt)) count=ArraySize(e.fxBt);
   int last=e.cur;
   if(last>=ArraySize(e.T)) last=ArraySize(e.T)-1;
   if(last>=ArraySize(e.H)) last=ArraySize(e.H)-1;
   if(last>=ArraySize(e.L)) last=ArraySize(e.L)-1;
   for(int x=0;x<count && g_zoOwner<0;x++)
     {
      int broken=e.fxBk[x],side=e.fxD[x];
      if((side!=0 && side!=1) || broken<0 || last<broken) continue;
      int dir=side==1?1:-1;
      double top=e.fxTp[x],bot=e.fxBt[x];
      if(dir!=bias || bid<bot || bid>top) continue;
      bool failed=false;
      for(int j=last;j>broken;j--)
         if(!MathIsValidNumber(e.L[j]) || !MathIsValidNumber(e.H[j]) || e.L[j]<=0.0 || e.H[j]<e.L[j]
            || (dir>0?e.L[j]<bot:e.H[j]>top)) { failed=true;break; }
      if(!failed) ZoConsider(e,4,dir,e.fxK[x],broken,top,bot,bid,bias);
     }
  }
void ZoRefresh(const int bias)
  {
   if(!InpZoneOwnerOn || !InpPeOn || !gReady) return;
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(!MathIsValidNumber(bid) || bid<=0.0) return;
   if(g_zoOwner>=0)
     {
      if(!Ts71Live(g_zo[g_zoOwner].tf71) || !ZoFailed(g_zo[g_zoOwner].box,bid)) return; //71
      g_zo[g_zoOwner].box.dead=true;
      /*P294*/{if(TsLogAllowed(2,16)) PrintFormat("TrueSMC ZO_RELEASE | source=%s reason=FAR_EDGE_FAILED bid=%.5f | sym=%s",g_zo[g_zoOwner].key,bid,_Symbol);}
      g_zoOwner=-1; // only live far-edge failure releases; favorable-side exit does NOT
     }
   for(int kind=0;kind<2 && g_zoOwner<0;kind++)
     {
      CChain *ch=kind==0?gChA:gChB;if(ch==NULL) continue;
      for(int a=0;a<3 && g_zoOwner<0;a++)
        { CTsmcEngine *e=a==0?ch.Maj():(a==1?ch.mi:ch.si);ZoScanEngine(e,bid,bias); }
     }
  }
int ZoEntryWhy(const int dir,const int bias)
  {
   if(!InpZoneOwnerOn || !InpPeOn) return 0;
   if(!gReady) return 64;
   ZoRefresh(bias);
   return g_zoOwner>=0 && ZoBlocks(g_zo[g_zoOwner].box,dir) ? 65:0;
  }
#endif
