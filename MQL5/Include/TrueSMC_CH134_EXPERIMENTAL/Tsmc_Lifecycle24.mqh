//14.377.24: derived chart history and causal ENG source validity only.
// No finance/account persistence, structural events, swing ranking or protection math.
void CTsmcEngine::HistoryAdd24(const string name)
  {
   if(name=="") return;
   for(int k=0;k<ArraySize(histPending24);k++) if(histPending24[k]==name) return;
   ArrPushS(histPending24,name);
  }
bool CTsmcEngine::HistoryKept24(const string name)
  {
   if(name=="") return false; //32 ALL3 confirmed/touched drawing history
   //76 Exact sorted DRAWING-name set. No history cap, expiry or POI state.
   int lo76=0,hi76=ArraySize(histDone24)-1;
   while(lo76<=hi76)
     {
      int mid76=lo76+(hi76-lo76)/2;
      int cmp76=StringCompare(histDone24[mid76],name,true);
      if(cmp76==0) return true;
      if(cmp76<0) lo76=mid76+1; else hi76=mid76-1;
     }
   return false;
  }
//32 Native confirmed breaks and swept IDM are already history; a later BOS is NOT required.
void CTsmcEngine::HistoryKeep32(const string name)
  {
   if(name=="" || name=="~v") return;
   int lo76=0,hi76=ArraySize(histDone24)-1;
   while(lo76<=hi76)
     {
      int mid76=lo76+(hi76-lo76)/2;
      int cmp76=StringCompare(histDone24[mid76],name,true);
      if(cmp76==0) return;
      if(cmp76<0) lo76=mid76+1; else hi76=mid76-1;
     }
   // The order was never observed outside membership/reset in75. Inserting here
   // preserves every exact name (case sensitive), including nonnumeric names.
   int n76=ArraySize(histDone24);
   if(ArrayResize(histDone24,n76+1,256)!=n76+1)
     {Print("TrueSMC HISTORY76_ERROR | cannot grow retained drawing-name set; memory allocation failed");return;}
   for(int k76=n76;k76>lo76;k76--) histDone24[k76]=histDone24[k76-1];
   histDone24[lo76]=name;
  }
void CTsmcEngine::HistoryStep24()
  {
   if(!draw) return;
   if(evBullCH || evBearCH || evBullBOS || evBearBOS) { HistoryKeep32(brkL);HistoryKeep32(brkT); }
   if(evIdmT) { HistoryKeep32(idDoneLine);HistoryKeep32(idDoneLbl); }
   ArrayResize(histPending24,0); // unfinished candidates are never promoted
  }
//32 Only drawing names, no new price/receipt/trade state. Called BEFORE destructive lifecycle paths
// and after current-candle POI/flip work, so retired history survives later range/prefix purges.
void CTsmcEngine::HistoryCapture32()
  {
   if(!draw) return;
   if(zOn && zTch) {HistoryKeep32(zBox.r);HistoryKeep32(zBox.t);}
   if(dOn && dTch) {HistoryKeep32(dBox.r);HistoryKeep32(dBox.t);}
   if(eOn && eTch) {HistoryKeep32(eLine);HistoryKeep32(eLbl);}
   for(int d32=0;d32<2;d32++)
      if(fSt[d32]==2) {HistoryKeep32(fBx[d32].r);HistoryKeep32(fBx[d32].t);}
   for(int x32=0;x32<ArraySize(fxR);x32++)
      if(!fxU[x32]) {HistoryKeep32(fxR[x32]);HistoryKeep32(fxT[x32]);}
   for(int x32=0;x32<ArraySize(fHistR31);x32++) {HistoryKeep32(fHistR31[x32]);HistoryKeep32(fHistT31[x32]);}
  }
//32 Prefix reset keeps the old engine/child timing: OWN objects only, no recursive state calls.
void CTsmcEngine::HistoryPurge32(const bool hard34)
  {
   if(hard34)
     {
      //34 Explicit structural drawing boundary, NOT an account/persistence reset.
      ArrayResize(histDone24,0);ArrayResize(histPending24,0);
      if(draw) {ObjectsDeleteAll(0,pfx);Reg98Prune(pfx);} //98
      return;
     }
   HistoryCapture32();
   if(!draw) return;
   if(Reg98Ok())
     {
      //98 same filter over OUR name index instead of every chart object (no synchronous ObjectName calls)
      ulong t98=GetMicrosecondCount();
      for(int j98=g_reg98N-1;j98>=0;j98--)
        {
         string n98=g_reg98[j98];
         if(StringFind(n98,pfx)!=0 || HistoryKept24(n98)) continue;
         Reg98Drop(j98);ObjectDelete(0,n98);
        }
      g_ld98ScanUs+=GetMicrosecondCount()-t98;
      return;
     }
   //76 Read the chart index BEFORE enqueueing deletions. ObjectName is
   // synchronous; interleaving each delete with the next read drained the queue.
   string remove76[];int count76=0;
   for(int k32=ObjectsTotal(0,0,-1)-1;k32>=0;k32--)
     {
      string n32=ObjectName(0,k32,0,-1);
      if(StringFind(n32,pfx)!=0 || HistoryKept24(n32)) continue;
      // Allocation failure: apply what was gathered, then retain the native
      // one-at-a-time behavior for the remaining lower chart indexes.
      if(ArrayResize(remove76,count76+1,256)!=count76+1)
        {
         Print("TrueSMC PURGE76_FALLBACK | history snapshot allocation failed; native queue path retained");
         for(int j76=0;j76<count76;j76++) ObjectDelete(0,remove76[j76]);
         ObjectDelete(0,n32);
         for(int left76=k32-1;left76>=0;left76--)
           {string nm76=ObjectName(0,left76,0,-1);if(StringFind(nm76,pfx)==0 && !HistoryKept24(nm76)) ObjectDelete(0,nm76);}
         return;
        }
      remove76[count76++]=n32;
     }
   for(int j76=0;j76<count76;j76++) ObjectDelete(0,remove76[j76]);
  }
bool CTsmcEngine::EngSourceTouched24(const int i)
  {
   if(!zOn || zZB<0 || zZB>i || zDir==0 || IsNa(zTop) || IsNa(zBot)) return false;
   //121 MPL edge is derived from historical candles; freeze first publication and
   // original near edge per source. Pre-publication contacts form the geometry;
   // post-publication contacts still consume it, even on later geometry refinds.
   // EX behavior is unchanged.
   double near29=zDir==-1?zBot:zTop;
   int form29=NA_I;
   int mplBorn121=NA_I; // first publication of this exact MPL source, frozen across refinds
   if(zTyp==2)
     {
      int at29=NA_I;
      for(int k=0;k<ArraySize(egMplSrc29);k++)
         if(egMplSrc29[k]==zZB && egMplDir29[k]==zDir && egMplSeen29[k]<=i
            && (at29==NA_I || egMplSeen29[k]<egMplSeen29[at29])) at29=k;
      if(at29==NA_I)
        {
         double body29=zDir==-1?MathMax(O[zZB],C[zZB]):MathMin(O[zZB],C[zZB]);
         bool trimmed29=zDir==-1?near29>body29:near29<body29;
         if(trimmed29)
            for(int k=zZB+1;k<=i;k++)
               if((zDir==-1?H[k]:L[k])==near29) { form29=k;break; }
         at29=ArraySize(egMplSrc29);
         ArrPushI(egMplSrc29,zZB);ArrPushI(egMplDir29,zDir);ArrPushI(egMplForm29,form29);
         ArrPushI(egMplSeen29,i);ArrPushD(egMplEdge29,near29);
        }
      near29=egMplEdge29[at29];form29=egMplForm29[at29];
      mplBorn121=egMplSeen29[at29];
     }
   if(egSrc24!=zZB || egDir24!=zDir || egTop24!=zTop || egBot24!=zBot || egChecked24>i)
     {
      egSrc24=zZB;egDir24=zDir;egTop24=zTop;egBot24=zBot;
      egChecked24=zZB-1;egTB24=NA_I;egExited24=false;
      //121 MPL's wick geometry is finalized using earlier candles. Historical
      // contacts before the first native publication are formation, not a
      // retest of a level that did not yet exist. Freeze the first publication
      // and original edge across refinds; subsequent contacts still retire it.
      // EX keeps the original scan unchanged. Do not inspect beyond i.
      if(mplBorn121>=zZB && mplBorn121<=i)
        {
         bool bear121=zDir==-1;
         for(int k=zZB;k<=mplBorn121;k++)
            if(bear121?C[k]<near29:C[k]>near29) {egExited24=true;break;}
         egChecked24=mplBorn121;
        }
     }
   bool bear=zDir==-1;
   // Once a directional BODY exit exists, a later wick contact consumes the source.
   // EX scans from source; MPL scans from its first publication (above).
   for(int k=egChecked24+1;k<=i && egTB24==NA_I;k++)
     {
      if(egExited24)
        { if(k!=form29 && (bear?H[k]>=near29:L[k]<=near29)) egTB24=k; }
      else if(bear?C[k]<near29:C[k]>near29) egExited24=true;
     }
   egChecked24=i;
   if(egTB24==NA_I && zTch && zTB>=zZB && zTB<=i && (mplBorn121==NA_I || zTB>mplBorn121)) egTB24=zTB;
   return egTB24!=NA_I;
  }
bool CTsmcEngine::EngRetire24(const int at)
  {
   if(!eOn || at<0) return false;
   int end=at;
   if(eTch && eTB>=0 && eTB<end) end=eTB; // never extend past ENG's own earlier first touch
   if(eLine!="")
     {
      SetX2(eLine,end,eLvl);
      TextSetBar(eLbl,(int)MathRound((eLineB1+end)/2.0),eLvl);
     }
   // Keep the historical line regardless of keepDel; withdraw the ACTIVE ENG only.
   // No consumed source can publish/arm another ENG after a refind or IDM/pool change.
   //95 The consumed ENG drawing is HISTORY (its source edge was reached, so the ENG level was traded through):
   // retain it like a touched EX/DP, otherwise the next own HistoryPurge32 deletes it (user H1: EX.i kept, ENG.i gone).
   if(draw) {HistoryKeep32(eLine);HistoryKeep32(eLbl);}
   eOn=false;eLine="";eLbl="";
   return true;
  }
