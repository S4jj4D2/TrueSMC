//+------------------------------------------------------------------+
//| Tsmc_IdmResweep134.mqh — part of TrueSMC_Engine.mqh (14.386.134)  |
//| Repeat sweep of live touched IDM; rebase to actual sweep wick     |
//+------------------------------------------------------------------+
// A valid repeat sweep is drawn at the level that was swept. Then the
// live IDM reference moves to THIS candle's extreme wick. The next
// close/sweep decision therefore cannot keep using the old inducement.
// This state update feeds the existing Snapshot/SCOB/close-invalidation
// path; no order/risk state is accessed here.
void CTsmcEngine::IdmResweep134(const int i,const int dir0,const double lv0,const int src0)
  {
   if(IsNa(idDoneLvl) || idDoneBar==NA_I)
     { IdmRelocDel94(idRsLine134,idRsLbl134); idRsLv134=NA_D; idRsSrc134=NA_I; idRsB134=NA_I; return; }
   if(IsNa(idRsLv134) || idRsSrc134!=idDoneBar)
     { IdmRelocDel94(idRsLine134,idRsLbl134); idRsLv134=idDoneLvl; idRsSrc134=idDoneBar; idRsB134=i; return; }
   if(IsNa(lv0) || src0!=idDoneBar || (dir0!=1 && dir0!=-1) || mTrend!=dir0) return;
   if(evBullBOS || evBullCH || evBearBOS || evBearCH || rst || trgMaj || trgCH) return;
   bool bear=(dir0==-1);
   // The original inducement (idDoneLvl/idDoneBar and its drawing) remains immutable.
   // Resweeps are measured from the most recent sweep candle's wick reference.
   double ref=idRsLv134;
   bool closeBeyond=(bear?C[i]>ref:C[i]<ref);
   if(i>idRsB134 && closeBeyond)
     {
      idDead=true;
      if(TsLogAllowed(1,533)) PrintFormat("TrueSMC IDM135_FAILED | tf=%s layer=%d dir=%d original=%.8f referenceWick=%.8f source=%s failedBar=%s close=%.8f reason=CLOSE_BEYOND_SWEEP_WICK originalDrawing=KEEP tradeConfirmation=DENY",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,dir0,idDoneLvl,ref,Tm(idDoneBar),Tm(i),C[i]);
      return;
     }
   bool contact=bear?H[i]>=ref:L[i]<=ref;
   bool beyond=bear?H[i]>ref:L[i]<ref;
   bool back=bear?C[i]<=ref:C[i]>=ref;
   if(contact && beyond && back && idRsB134<i)
     {
      // Draw only the CURRENT active sweep reference. Replace its previous marker rather than
      // preserving every intermediate candle as another apparent resweep.
      IdmRelocDel94(idRsLine134,idRsLbl134);
      if(draw && st.showMaj && st.showIDM)
        { idRsLine134=Level(idRsB134,i,ref,st.grabSty,st.majCol); if(idRsLine134!="") idRsLbl134=Text(idRsB134,i,ref,st.txtGrab,bear,st.majCol); }
      // Keep original inducement level/source/drawing. A wick breach with close back creates the next reference.
      idRsLv134=bear?H[i]:L[i]; idRsB134=i; idSwept=true;
      if(TsLogAllowed(1,532)) PrintFormat("TrueSMC IDM135_RESWEEP | tf=%s layer=%d dir=%d original=%.8f sweepReference=%.8f newWick=%.8f source=%s sweep=%s close=%.8f originalDrawing=KEEP",tfNm,isMin?((srcP!=NULL && srcP.isMin)?2:1):0,dir0,idDoneLvl,ref,idRsLv134,Tm(idDoneBar),Tm(i),C[i]);
     }
  }
//+------------------------------------------------------------------+
