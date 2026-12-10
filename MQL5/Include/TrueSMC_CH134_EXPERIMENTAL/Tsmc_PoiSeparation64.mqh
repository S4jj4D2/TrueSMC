//64/70 Final same-TF reconciliation: ENG separation only. DP retains native validity/lifetime, not EX/MPL-overlap invalidation.
#ifndef TSMC_POI_SEPARATION64_MQH
#define TSMC_POI_SEPARATION64_MQH
void TsPoiSeparate64(CTsmcEngine *a,CTsmcEngine *b,CTsmcEngine *c,const int i)
  {
   CTsmcEngine *owners[3];owners[0]=a;owners[1]=b;owners[2]=c;
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *owner=owners[q];if(owner==NULL || owner.cur!=i) continue;
      int context=TsScOwnerIndex47(owner);datetime at=owner.CloseTime(i);
      // Check registered first/frozen geometry too: refind cannot launder an old
      // pending source into the replacement selected by this bar's native scan.
      if(context>=0)
         for(int id=0;id<ArraySize(g_scSources47);id++)
           {
            if(g_scSources47[id].context!=context || g_scSources47[id].obsolete || g_scSources47[id].dead
               || g_scSources47[id].observed>at) continue;
            int slot=g_scSources47[id].slot;
            if(slot!=SC47_ENG) continue; //70 ONLY ENG: DP overlap with EX/MPL is allowed; do not kill its frozen source
            double top=g_scSources47[id].level;
            double bot=top;
            if(owner.PoiGapClear64(top,bot)) continue;
            g_scSources47[id].dead=true;g_scSources47[id].active=false;g_scSources47[id].failedAt=at;g_scMutation47++;
            if(TsLogAllowed(1)) PrintFormat("TrueSMC GAP64_RETIRE | tf=%s sourceID=%d slot=%d at=%I64d reason=EX_MPL_CONTACT_OR_OVERLAP pending=CANCEL openPositions=UNCHANGED",owner.tfNm,id,slot,(long)at);
           }
      owner.PoiGapRefresh64(i);
     }
  }
#endif
