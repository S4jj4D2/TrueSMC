//129 Same visible-chain touch scanner in indicator and EA; host adapters precede include.
//45 Touch-only one-line alerts. No creation/BOS/CH/HTF-wait notifications.
//132 (14.386.134) copy of TrueSMC_ALERT129_COMMON/Tsmc_TouchAlert129.mqh with two ALERT-ONLY fixes
//    (the 131 install keeps using the untouched 129 file):
//  A) DROPPED IDM ALERT: the bar path read the per-Step flag evIdmT. When more than one closed bar is
//     stepped between two scans (TC2 holdAt deferral, reconnect/catch-up), an IDM touch on an earlier bar
//     of the batch was lost. Now the engine latch (idmTouchSrc132/idmTouchAt132) is read; same key/origin.
//  B) DUPLICATE AFTER KEY EVICTION: zone/flip "touched" states are persistent, and the 1200-key ring
//     evicts the oldest 400 keys, so a still-live touched zone could alert again. The bar path now also
//     requires the touch bar to be NEWER than the chain's previous scan watermark (no stale re-fire).
//     Unknown touch bar -> previous (129) behavior. Tick path, texts, keys, on/off and layers unchanged.
//  No trade, order, risk or engine state is written here.
string A129_FaDigits40(string s)
  {
   string a="0123456789",b="۰۱۲۳۴۵۶۷۸۹";
   for(int i=0;i<10;i++) StringReplace(s,StringSubstr(a,i,1),StringSubstr(b,i,1));
   return s;
  }
string A129_Ltr40(const string s) { return ShortToString(0x202A)+s+ShortToString(0x202C); }
string A129_TfFa40(const ENUM_TIMEFRAMES tf)
  {
   int sec=PeriodSeconds(tf);
   if(tf==PERIOD_MN1) return "یک‌ماهه";
   if(sec<=0) return "نامشخص";
   if(sec==3600) return "یک‌ساعته";
   if(sec>=604800) return A129_FaDigits40(IntegerToString(sec/604800))+" هفته";
   if(sec>=86400) return A129_FaDigits40(IntegerToString(sec/86400))+" روز";
   if(sec>=3600) return A129_FaDigits40(IntegerToString(sec/3600))+" ساعته";
   return A129_FaDigits40(IntegerToString(sec/60))+" دقیقه";
  }
// Host filter admits only the configured structure and entry timeframes.
bool A129_AllowedTf(const ENUM_TIMEFRAMES tf);
// A129_ChainAt is supplied by the host: on M1 scan M15 and M1.
datetime A129_Stamp40(CTsmcEngine *X,const int bar)
  {
   if(X==NULL || bar<0 || bar>=ArraySize(X.T)) return 0;
   return X.T[bar];
  }
string A129_AlSuffix45(const int q) {return q==1?".i":q==2?".ii":"";}
string A129_AlTouchText45(const string type,const int q,const ENUM_TIMEFRAMES tf)
  {
   string sym=_Symbol;string upper=sym;StringToUpper(upper);
   if(StringFind(upper,"XAU")>=0 || StringFind(upper,"GOLD")>=0) sym="طلا";
   else if(StringFind(upper,"XAG")>=0 || StringFind(upper,"SILVER")>=0) sym="نقره";
   else sym=A129_Ltr40(sym);
   string what=(type=="IDM"?"نقدینگی ":(type=="EX" || type=="MPL" || type=="DP")?"اوردربلاک ":"ناحیه ");
   return ShortToString(0x202B)+what+A129_Ltr40(type+A129_AlSuffix45(q))+" در "+A129_TfFa40(tf)+" "+sym+" تاچ شد، در انتظار تاییدیه..."+ShortToString(0x202C);
  }
string A129_g_alKey[];
bool A129_g_alSeeded=false;
//132 per scanned chain slot: chain identity + last closed bar time already scanned (bar path watermark)
string   A129_g_cutPf132[2];   // chain identity = its object prefix (pf)
datetime A129_g_cut132[2];
datetime A129_g_curCut132=0;   // watermark of the chain being scanned right now (0 = unknown -> 129 behavior)
bool A129_AlHas(const string k)
  {
   for(int i=ArraySize(A129_g_alKey)-1;i>=0;i--) if(A129_g_alKey[i]==k) return true;
   return false;
  }
void A129_AlAdd(const string k)
  {
   if(A129_AlHas(k)) return;
   int n=ArraySize(A129_g_alKey);
   if(n>=1200) {ArrayRemove(A129_g_alKey,0,400);n=ArraySize(A129_g_alKey);}
   ArrayResize(A129_g_alKey,n+1);A129_g_alKey[n]=k;
  }
void A129_AlFire(const string k,const string msg)
  {
   if(A129_AlHas(k)) return;
   A129_AlAdd(k);
   if(A129_g_alSeeded && A129_MasterEnabled() && TerminalInfoInteger(TERMINAL_CONNECTED)) A129_Deliver(msg);
  }
bool A129_AlLevelOn(const int q) { return q>=0 && q<=2 && q<=A129_MaxLayer(); }
string A129_AlTouchKey45(const ENUM_TIMEFRAMES tf,const int q,const string type,const datetime origin)
  {return StringFormat("T|%d|%d|%s|%I64d",(int)tf,q,type,(long)origin);}
//132 bar-path freshness: a touch whose bar is not newer than the previous scan was already seen
bool A129_Fresh132(const datetime touchAt)
  {
   if(touchAt<=0 || A129_g_curCut132<=0) return true; // unknown -> 129 behavior (key dedupe only)
   return touchAt>A129_g_curCut132;
  }
void A129_AlZoneOne(const int q,const ENUM_TIMEFRAMES tf,const string type,const double top,const double bot,const bool touched,const bool bar,const datetime origin,const datetime touchAt)
  {
   if(!A129_AlLevelOn(q) || IsNa(top) || IsNa(bot) || !MathIsValidNumber(top) || !MathIsValidNumber(bot) || origin<=0) return;
   double hi=MathMax(top,bot),lo=MathMin(top,bot);
   if(hi<=lo || lo<=0) return;
   string key=A129_AlTouchKey45(tf,q,type,origin);
   MqlTick tick;bool quote=SymbolInfoTick(_Symbol,tick) && tick.time>0 && MathIsValidNumber(tick.bid) && tick.bid>0;
   bool inside=quote && tick.bid>=lo && tick.bid<=hi;
   // Attach/rebuild remains silent; a tick and the later closed bar share ONE key.
   if(!A129_g_alSeeded) {if(touched || inside) A129_AlAdd(key);return;}
   if(A129_EnterEnabled() && ((bar && touched && A129_Fresh132(touchAt)) || (!bar && !touched && inside))) A129_AlFire(key,A129_AlTouchText45(type,q,tf));
  }
void A129_AlEngineZones(CTsmcEngine *X,const int q,const bool bar)
  {
   if(X==NULL || !A129_AlLevelOn(q) || !A129_AllowedTf(X.tf)) return;
   if(X.zOn) A129_AlZoneOne(q,X.tf,X.zTyp==1?"EX":"MPL",X.zTop,X.zBot,X.zTch,bar,A129_Stamp40(X,X.zZB),X.zTch?A129_Stamp40(X,X.zTB):0);
   if(X.dOn) A129_AlZoneOne(q,X.tf,"DP",X.dTop,X.dBot,X.dTch,bar,A129_Stamp40(X,X.dX),X.dTch?A129_Stamp40(X,X.dTB):0);
   for(int d=0;d<2;d++)
      if(X.fSt[d]==1 || X.fSt[d]==2)
         A129_AlZoneOne(q,X.tf,d==0?"D2S":"S2D",X.fT[d],X.fB[d],X.fSt[d]==2,bar,A129_Stamp40(X,X.fBx[d].b1),X.fSt[d]==2?A129_Stamp40(X,X.fTB[d]):0);
  }
void A129_AlEngineIdm45(CTsmcEngine *X,const int q,const bool bar)
  {
   if(X==NULL || !A129_AlLevelOn(q) || !A129_AllowedTf(X.tf)) return;
   // Confirmed engine touch: use the touched IDM's own source identity, NOT a
   // replacement IDM or evIDM (which also marks non-touch minor confirmations).
   //132 latched evIdmT (same event set as 129) so a touch earlier in a multi-bar batch is not lost.
   if(bar && X.idmTouchSrc132!=NA_I && X.idmTouchSrc132==X.idDoneBar
      && !IsNa(X.idDoneLvl) && MathIsValidNumber(X.idDoneLvl) && X.idDoneLvl>0)
     {
      datetime origin=A129_Stamp40(X,X.idDoneBar);
      if(origin>0)
        {
         string key=A129_AlTouchKey45(X.tf,q,"IDM",origin);
         if(!A129_g_alSeeded) A129_AlAdd(key);
         else if(A129_EnterEnabled() && A129_Fresh132(X.idmTouchAt132)) A129_AlFire(key,A129_AlTouchText45("IDM",q,X.tf));
        }
     }
   // Live bid crossing of the engine's CURRENT active IDM. This is read-only:
   // no promotion/termination of engine state and no artificial tick tolerance.
   datetime liveOrigin=A129_Stamp40(X,X.idBar);
   if(liveOrigin<=0 || IsNa(X.idLvl) || !MathIsValidNumber(X.idLvl) || X.idLvl<=0 || (X.mTrend!=1 && X.mTrend!=-1)) return;
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick) || tick.time<=0 || !MathIsValidNumber(tick.bid) || tick.bid<=0) return;
   bool touched=X.mTrend==1?tick.bid<=X.idLvl:tick.bid>=X.idLvl;
   if(!touched) return;
   string key=A129_AlTouchKey45(X.tf,q,"IDM",liveOrigin);
   if(!A129_g_alSeeded) A129_AlAdd(key);
   else if(!bar && A129_EnterEnabled()) A129_AlFire(key,A129_AlTouchText45("IDM",q,X.tf));
  }
//132 latest CLOSED bar already stepped by this chain's visible engines
datetime A129_ChainNow132(CTsmcEngine *X0,CTsmcEngine *X1,CTsmcEngine *X2)
  {
   datetime t=0;
   CTsmcEngine *X[3];X[0]=X0;X[1]=X1;X[2]=X2;
   for(int q=0;q<3;q++)
      if(X[q]!=NULL && X[q].cur>=0 && X[q].cur<ArraySize(X[q].T) && X[q].T[X[q].cur]>t) t=X[q].T[X[q].cur];
   return t;
  }
void A129_AlScanBar()
  {
   if(!gReady) return;
   for(int c=0;c<2;c++)
     {
      CChain *ch=A129_ChainAt(c);if(ch==NULL) continue;
      CTsmcEngine *X[3];X[0]=ch.Maj();X[1]=ch.mi;X[2]=ch.si;
      //132 a different chain in this slot, or an unseeded/rebuilt state, has no valid watermark
      if(!A129_g_alSeeded || A129_g_cutPf132[c]!=ch.pf) A129_g_cut132[c]=0;
      A129_g_curCut132=A129_g_cut132[c];
      for(int q=0;q<3;q++) {A129_AlEngineZones(X[q],q,true);A129_AlEngineIdm45(X[q],q,true);}
      A129_g_cutPf132[c]=ch.pf;
      datetime now132=A129_ChainNow132(X[0],X[1],X[2]);
      if(now132>A129_g_cut132[c]) A129_g_cut132[c]=now132;
     }
   A129_g_curCut132=0;
   A129_g_alSeeded=true;
  }
void A129_AlScanTick()
  {
   if(!gReady || !A129_g_alSeeded || !A129_MasterEnabled() || !A129_EnterEnabled() || !TerminalInfoInteger(TERMINAL_CONNECTED)) return;
   A129_g_curCut132=0; // tick path never uses the bar watermark
   for(int c=0;c<2;c++)
     {
      CChain *ch=A129_ChainAt(c);if(ch==NULL) continue;
      CTsmcEngine *X[3];X[0]=ch.Maj();X[1]=ch.mi;X[2]=ch.si;
      for(int q=0;q<3;q++) {A129_AlEngineZones(X[q],q,false);A129_AlEngineIdm45(X[q],q,false);}
     }
  }
