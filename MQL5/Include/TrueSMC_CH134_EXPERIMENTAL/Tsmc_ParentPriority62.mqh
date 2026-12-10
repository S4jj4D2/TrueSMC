//62 Parent break retires UNTOUCHED dependent regions, not unrelated same-TF owners.
#ifndef TSMC_PARENT_PRIORITY62_MQH
#define TSMC_PARENT_PRIORITY62_MQH
bool TsParentBreak62(CTsmcEngine *parent,CTsmcEngine *lower)
  {
   return parent!=NULL && lower!=NULL && parent!=lower && lower.isMin && lower.srcP==parent && lower.tf==parent.tf
      && (parent.evBullBOS || parent.evBearBOS || parent.evBullCH || parent.evBearCH
          || (parent.isMin && (parent.majBrk || parent.rst)));
  }
void TsParentDelete62(const string rectangle,const string label)
  {
   // Hard delete only the selected untouched region. keepDel/history guards must not
   // make an invalid parent-dependent region look tradable. Never chart-wide purge.
   if(rectangle!="") ObjectDelete(0,rectangle);
   if(label!="") ObjectDelete(0,label);
  }
void TsParentRetire62(CTsmcEngine *parent,CTsmcEngine *lower,const int i)
  {
   if(!TsParentBreak62(parent,lower) || i<0 || i>=ArraySize(lower.T)) return;
   datetime at=lower.CloseTime(i);int removed=0,retired=0;
   int context=TsScOwnerIndex47(lower);
   if(context>=0)
      for(int id=0;id<ArraySize(g_scSources47);id++)
        {
         // Native owner chain defines containment, NOT an overlap test or nine votes.
         // Tombstones remain non-obsolete so refind/rebind cannot launder identity.
         if(g_scSources47[id].context!=context || g_scSources47[id].obsolete || g_scSources47[id].dead
            || g_scSources47[id].observed>at || g_scSources47[id].touch>0
            || (!g_scSources47[id].poi && g_scSources47[id].slot!=SC47_ENG)) continue;
         g_scSources47[id].dead=true;g_scSources47[id].active=false;g_scSources47[id].failedAt=at;
         retired++;
        }
   if(!lower.zTch && (lower.zOn || lower.zBox.r!="" || lower.zBox.t!=""))
     {
      TsParentDelete62(lower.zBox.r,lower.zBox.t);lower.zBox.r="";lower.zBox.t="";
      lower.zOn=false;lower.zBorn=NA_I;removed++;
     }
   if(!lower.dTch && (lower.dOn || lower.dBox.r!="" || lower.dBox.t!=""))
     {
      TsParentDelete62(lower.dBox.r,lower.dBox.t);lower.dBox.r="";lower.dBox.t="";
      lower.dOn=false;lower.dBorn=NA_I;removed++;
     }
   if(!lower.eTch && (lower.eOn || lower.eLine!="" || lower.eLbl!=""))
     {
      TsParentDelete62(lower.eLine,lower.eLbl);lower.eLine="";lower.eLbl="";lower.eOn=false;removed++;
     }
   for(int d=0;d<2;d++) if(lower.fSt[d]==1)
     {
      lower.FlipMarkRetired57(lower.fK[d],d);
      TsParentDelete62(lower.fBx[d].r,lower.fBx[d].t);lower.fBx[d].r="";lower.fBx[d].t="";
      lower.fSt[d]=0;lower.fPrv[d]=false;lower.fSB[d]=false;
      lower.fLK[d]=NA_I;lower.fLOrg[d]=NA_I;removed++;
     }
   // The old continuation exception can store untouched FLIPs as fxU. Parent break
   // owns their lifetime too; touched fixed history (fxU=false) is preserved.
   for(int x=ArraySize(lower.fxR)-1;x>=0;x--) if(lower.fxU[x])
     {
      lower.FlipMarkRetired57(lower.fxK[x],lower.fxD[x]);
      TsParentDelete62(lower.fxR[x],lower.fxT[x]);lower.FixDel(x);removed++;
     }
   if(retired>0) g_scMutation47++;
   if((removed>0 || retired>0) && TsLogAllowed(2))
      PrintFormat("TrueSMC PARENT62_RETIRE | tf=%s parentMinor=%d lowerSub=%d confirmed=%I64d drawings=%d sources=%d scope=OWN_PARENT_CHAIN_UNTOUCHED pending=INVALIDATED openPositions=UNCHANGED",lower.tfNm,(int)parent.isMin,(int)parent.isMin,(long)at,removed,retired);
  }
#endif
