//47 Deterministic LOCAL scenario/source policy. No trading, account storage or drawing APIs.
#ifndef TSMC_SCENARIO_CORE47_MQH
#define TSMC_SCENARIO_CORE47_MQH
// Slots: IDM, DP, ENG, EX/MPL, CH boundary, bearish FLIP, bullish FLIP.
#define SC47_IDM 0
#define SC47_DP 1
#define SC47_ENG 2
#define SC47_EXTREME 3
#define SC47_BOUNDARY 4
#define SC47_D2S 5
#define SC47_S2D 6
#define SC47_SLOTS 7
struct TsScSource47
  {
   int context,slot,dir,epoch,nativeBreak;
   string key,kind,firstConfirmation;
   double top,bot,level,flipTarget54;
   datetime flipLocked54,flipHit54;
   datetime born,observed,touch,lastTouch,sweep,failedAt,firstConfirmedAt;
   bool poi,dead,active,obsolete;
   long confirmations;
  };
struct TsScContext47
  {
   int trend,epoch,stage,target,reacted,expect,parent;
   int source[SC47_SLOTS];
   bool correction,waiting;
   datetime bar,correctionSince;
   string reason;
  };
TsScSource47 g_scSources47[];
TsScContext47 g_scContexts47[];
bool TsScPrice47(const double p) {return MathIsValidNumber(p) && p>0 && p<1e100;}
void TsScContextEmpty47(TsScContext47 &s)
  {
   s.trend=0;s.epoch=0;s.stage=0;s.parent=-1;s.target=-1;s.reacted=-1;s.expect=0;
   s.correction=false;s.waiting=true;s.bar=0;s.correctionSince=0;s.reason="NO_STRUCTURE";
   for(int j=0;j<SC47_SLOTS;j++) s.source[j]=-1;
  }
bool TsScIndex47(const int id) {return id>=0 && id<ArraySize(g_scSources47);}
bool TsScLive47(const int id)
  {return TsScIndex47(id) && g_scSources47[id].active && !g_scSources47[id].obsolete && !g_scSources47[id].dead;}
void TsScResetContext47(const int context)
  {
   if(context<0 || context>=ArraySize(g_scContexts47)) return;
   for(int j=0;j<ArraySize(g_scSources47);j++) if(g_scSources47[j].context==context)
     {g_scSources47[j].obsolete=true;g_scSources47[j].active=false;}
   TsScContextEmpty47(g_scContexts47[context]);
  }
int TsScBind47(const int context,const int slot,const string key,const string kind,const int dir,
               const bool poi,const double top,const double bot,const double level,
               const datetime born,const datetime observed)
  {
   if(context<0 || context>=ArraySize(g_scContexts47) || slot<0 || slot>=SC47_SLOTS || key==""
      || (dir!=1 && dir!=-1) || observed<=0 || born<0 || born>observed) return -1;
   if(poi?(!TsScPrice47(top) || !TsScPrice47(bot) || top<=bot):!TsScPrice47(level)) return -1;
   int id=g_scContexts47[context].source[slot];
   if(TsScIndex47(id) && !g_scSources47[id].obsolete && g_scSources47[id].key==key)
     {g_scSources47[id].active=true;g_scSources47[id].epoch=g_scContexts47[context].epoch;return id;}
   // Identity tombstones survive refinds, lifecycle cuts, failed orders and new confirmations.
   if(TsScIndex47(id)) g_scSources47[id].active=false;
   id=-1;
   for(int k=ArraySize(g_scSources47)-1;k>=0;k--)
      if(g_scSources47[k].context==context && !g_scSources47[k].obsolete && g_scSources47[k].key==key) {id=k;break;}
   if(id<0)
     {
      id=ArraySize(g_scSources47);if(ArrayResize(g_scSources47,id+1)!=id+1) return -1;
      g_scSources47[id].context=context;g_scSources47[id].slot=slot;g_scSources47[id].dir=dir;g_scSources47[id].nativeBreak=-1;
      g_scSources47[id].key=key;g_scSources47[id].kind=kind;g_scSources47[id].poi=poi;
      g_scSources47[id].top=top;g_scSources47[id].bot=bot;g_scSources47[id].level=level;
      g_scSources47[id].born=born;g_scSources47[id].observed=observed;
      g_scSources47[id].flipTarget54=0;g_scSources47[id].flipLocked54=0;g_scSources47[id].flipHit54=0;
      g_scSources47[id].touch=0;g_scSources47[id].lastTouch=0;g_scSources47[id].sweep=0;g_scSources47[id].failedAt=0;
      g_scSources47[id].dead=false;g_scSources47[id].obsolete=false;
      g_scSources47[id].firstConfirmation="";g_scSources47[id].firstConfirmedAt=0;g_scSources47[id].confirmations=0;
     }
   g_scSources47[id].active=true;g_scSources47[id].epoch=g_scContexts47[context].epoch;
   g_scContexts47[context].source[slot]=id;return id;
  }
//54 Flip return target is the native departure extreme BEFORE its first contact.
// It is NOT a moving live-leg target. Hitting it spends the unfilled opportunity.
bool TsScFlip54(const int id)
  {return TsScIndex47(id) && (g_scSources47[id].slot==SC47_D2S || g_scSources47[id].slot==SC47_S2D);}
void TsScFlipQuote54(TsScSource47 &s,const double bid,const datetime when)
  {
   if((s.slot!=SC47_D2S && s.slot!=SC47_S2D) || !TsScPrice47(s.flipTarget54)) return;
   if(s.flipLocked54==0)
     {
      bool contact=bid>=s.bot && bid<=s.top;
      if(contact)
        {s.flipLocked54=when;if(s.dir>0?bid>=s.flipTarget54:bid<=s.flipTarget54) s.flipHit54=when;}
      else s.flipTarget54=s.dir>0?MathMax(s.flipTarget54,bid):MathMin(s.flipTarget54,bid);
      return;
     }
   if(s.flipHit54==0 && when>=s.flipLocked54 && (s.dir>0?bid>=s.flipTarget54:bid<=s.flipTarget54)) s.flipHit54=when;
  }
void TsScFlipBar54(TsScSource47 &s,const datetime open,const datetime closed,const double high,const double low)
  {
   if((s.slot!=SC47_D2S && s.slot!=SC47_S2D) || !TsScPrice47(s.flipTarget54)) return;
   double extreme=s.dir>0?high:low;
   if(s.flipLocked54==0)
     {
      if(high>=s.bot && low<=s.top)
        {
         s.flipLocked54=closed;
         // Historical OHLC cannot prove target-before-touch order within one bar.
         // Reject that ambiguous completed return, never manufacture fresh room.
         if(s.dir>0?high>=s.flipTarget54:low<=s.flipTarget54) s.flipHit54=closed;
        }
      else s.flipTarget54=s.dir>0?MathMax(s.flipTarget54,extreme):MathMin(s.flipTarget54,extreme);
      return;
     }
   // A live contact bar can contain a PRE-contact high/low. Quotes cover the
   // remainder; do not reuse that entire bar as post-contact price evidence.
   if(s.flipHit54==0 && open>=s.flipLocked54 && (s.dir>0?high>=s.flipTarget54:low<=s.flipTarget54)) s.flipHit54=closed;
  }
double TsScFlipTarget54(const int id)
  {return TsScFlip54(id) && g_scSources47[id].flipLocked54>0 && g_scSources47[id].flipHit54==0?g_scSources47[id].flipTarget54:0;}
void TsScFail47(TsScSource47 &s,const datetime when)
  {if(!s.dead) {s.dead=true;s.failedAt=when;}}
void TsScSourceQuote47(TsScSource47 &s,const double bid,const datetime when)
  {
   if(!s.active || s.obsolete || s.dead || when<s.observed || !TsScPrice47(bid)) return;
   TsScFlipQuote54(s,bid,when);
   if(s.poi)
     {
      if(s.dir>0?bid<s.bot:bid>s.top) {
/*R67_OBSERVER_BEGIN*/
TsR67Policy("SOURCE_INVALID",s.context,s.dir,when,s.key,"POI_DISTAL_QUOTE",s.top,s.bot,s.level,s.born);
/*R67_OBSERVER_END*/
TsScFail47(s,when);return;}
      if(bid>=s.bot && bid<=s.top) {if(s.touch==0) s.touch=when;s.lastTouch=when;}
     }
   else if(s.dir>0?bid<=s.level:bid>=s.level) {if(s.touch==0) s.touch=when;s.lastTouch=when;}
  }
void TsScSourceBar47(TsScSource47 &s,const datetime open,const datetime closeTime,
                     const double high,const double low,const double close)
  {
   // Sources bind AFTER formation. The same candle must never consume its own new source.
   if(!s.active || s.obsolete || s.dead || closeTime<=s.observed || open<s.observed
      || !TsScPrice47(high) || !TsScPrice47(low) || !TsScPrice47(close) || high<low || close<low || close>high) return;
   TsScFlipBar54(s,open,closeTime,high,low);
   if(s.poi)
     {
      if(s.dir>0?low<s.bot:high>s.top) {
/*R67_OBSERVER_BEGIN*/
TsR67Policy("SOURCE_INVALID",s.context,s.dir,closeTime,s.key,"POI_DISTAL_RAW_BAR",s.top,s.bot,s.level,s.born);
/*R67_OBSERVER_END*/
TsScFail47(s,closeTime);return;}
      if(high>=s.bot && low<=s.top) {if(s.touch==0) s.touch=closeTime;s.lastTouch=closeTime;}
     }
   else
     {
      if(s.dir>0?close<s.level:close>s.level) {
/*R67_OBSERVER_BEGIN*/
TsR67Policy("SOURCE_INVALID",s.context,s.dir,closeTime,s.key,"LIQUIDITY_OWN_TF_RAW_CLOSE",s.top,s.bot,s.level,s.born);
/*R67_OBSERVER_END*/
TsScFail47(s,closeTime);return;}
      bool crossed=s.dir>0?low<s.level:high>s.level;
      if(crossed) {s.sweep=closeTime;if(s.touch==0) s.touch=closeTime;s.lastTouch=closeTime;}
      else if(s.dir>0?low<=s.level:high>=s.level) {if(s.touch==0) s.touch=closeTime;s.lastTouch=closeTime;}
     }
  }
void TsScOwnBreak47(const int context,const int trend,const datetime bar)
  {

/*R67_OBSERVER_BEGIN*/
   TsR67Policy("OWNER_BREAK",context,trend,bar,"","OWN_STRUCTURAL_BREAK");
/*R67_OBSERVER_END*/
   TsScContext47 s=g_scContexts47[context];s.trend=trend;s.epoch++;s.stage=0;
   s.target=-1;s.reacted=-1;s.expect=trend;s.correction=false;s.correctionSince=bar;s.waiting=trend==0;s.bar=bar;
   s.reason=trend==0?"NO_STRUCTURE":"STRUCTURE_DIRECTION";
   //65 Own structural break ends the old liquidity identity, not merely its slot.
   // Keep a dead tombstone so refinding the pre-break candle cannot resurrect it.
   // POI consumption and unrelated owner/timeframe contexts remain unchanged.
   for(int k=0;k<ArraySize(g_scSources47);k++)
      if(g_scSources47[k].context==context && !g_scSources47[k].poi && !g_scSources47[k].obsolete
         && g_scSources47[k].observed<=bar && !g_scSources47[k].dead)
        {TsScFail47(g_scSources47[k],bar);g_scSources47[k].active=false;}
   for(int j=0;j<SC47_SLOTS;j++) {int id=s.source[j];if(TsScIndex47(id)) g_scSources47[id].active=false;s.source[j]=-1;}
   g_scContexts47[context]=s;
  }
void TsScChildCh47(TsScContext47 &s,const int childCH)
  {
   if(s.trend==0 || (childCH!=1 && childCH!=-1)) return;
   if(childCH==-s.trend) {s.correction=true;s.correctionSince=s.bar;s.reacted=-1;s.waiting=false;s.reason="CHILD_CH_COUNTER_PATH";}
   else if(childCH==s.trend) {s.correction=false;s.reacted=-1;s.waiting=false;s.reason="CHILD_CH_RETURN";}
  }
// Counter route follows the first still-valid priority, then NEAREST ENG/EX/MPL/CH boundary.
// A nearer structural CH boundary always caps the search: never forecast through a CH.
int TsScBaseDestination53(const TsScContext47 &s,const double price)
  {
   if(!s.correction || s.trend==0) return -1;
   for(int j=SC47_IDM;j<=SC47_DP;j++)
     {
      int id=s.source[j];
      if(TsScLive47(id) && g_scSources47[id].dir==s.trend) return id;
     }
   int best=-1;double distance=1e100;
   for(int j=SC47_ENG;j<=SC47_BOUNDARY;j++)
     {
      int id=s.source[j];if(!TsScLive47(id) || g_scSources47[id].dir!=s.trend) continue;
      double near=g_scSources47[id].poi?(s.trend<0?g_scSources47[id].bot:g_scSources47[id].top):g_scSources47[id].level;
      double d=(near-price)*(-s.trend);
      // A still-valid touched source remains a destination while price is within/around it.
      if(d<0) d=0;
      if(d<distance) {distance=d;best=id;}
     }
   return best;
  }
//53 A native same-owner flip is an INTERMEDIATE POI, not a replacement TP.
// The existing IDM->DP->same-structure nearest route remains the backbone.
int TsScDestination47(const TsScContext47 &s,const double price)
  {
   int base=TsScBaseDestination53(s,price);
   if(!s.correction || s.trend==0 || !TsScPrice47(price)) return base;
   int flip=s.source[s.trend<0?SC47_D2S:SC47_S2D];
   if(!TsScLive47(flip) || !g_scSources47[flip].poi || g_scSources47[flip].dir!=s.trend
      || g_scSources47[flip].observed>s.bar || g_scSources47[flip].firstConfirmation!="") return base;
   // Do not pull an arriving route backwards to a flip it has already passed.
   if(s.trend<0?price>g_scSources47[flip].top:price<g_scSources47[flip].bot) return base;
   // A valid contact of THIS correction pauses its arrivals until confirmation/failure,
   // even if price temporarily retreats out of the zone on the arrival side.
   bool touched=g_scSources47[flip].lastTouch>0 && g_scSources47[flip].lastTouch>=s.correctionSince;
   double near=s.trend<0?g_scSources47[flip].bot:g_scSources47[flip].top;
   double fd=(near-price)*(-s.trend);if(fd<0) fd=0;
   if((touched && s.target==flip) || base<0) return flip;
   double bn=g_scSources47[base].poi?(s.trend<0?g_scSources47[base].bot:g_scSources47[base].top):g_scSources47[base].level;
   double bd=(bn-price)*(-s.trend);if(bd<0) bd=0;
   return fd<bd?flip:base; // exact tie retains the native backbone destination
  }
void TsScEvaluate47(TsScContext47 &s,const double price)
  {
   //53 Preserve prior destination only until route selection can apply its local contact latch.
   s.waiting=false;
   if(s.trend==0) {s.target=-1;s.expect=0;s.waiting=true;s.reason="NO_STRUCTURE";return;}
   if(!s.correction) {s.target=-1;s.expect=s.trend;s.reason="STRUCTURE_DIRECTION";return;}
   // A confirmation never immunizes its source. Failure resumes the opposite route.
   if(TsScLive47(s.reacted)) {s.expect=s.trend;s.target=s.reacted;s.reason="CONFIRMED_RETURN";return;}
   s.reacted=-1;s.target=TsScDestination47(s,price);
   if(s.target<0) {s.expect=0;s.waiting=true;s.reason="NO_VALID_DESTINATION";return;}
   int id=s.target;
   if(!g_scSources47[id].poi && g_scSources47[id].sweep>0 && g_scSources47[id].sweep>=s.correctionSince)
     {s.reacted=id;s.expect=s.trend;s.reason="OWN_TF_SWEEP_RETURN";return;}
   if(g_scSources47[id].lastTouch>0 && g_scSources47[id].lastTouch>=s.correctionSince)
     {s.expect=0;s.waiting=true;s.reason=g_scSources47[id].poi?"POI_TOUCH_WAIT_CONFIRM_OR_FAIL":"LIQUIDITY_TOUCH_WAIT_OWN_TF_CLOSE";return;}
   s.expect=-s.trend;s.reason="COUNTER_PATH_TO_DESTINATION";
  }
// One POI CONFIRMATION, not one fill. Retries of that exact confirmation remain eligible.
// Liquidity remains reusable; every new native confirmation must have a valid own-TF sweep.
bool TsScConfirm47(const int id,const string event,const datetime confirmed)
  {
   if(!TsScLive47(id) || event=="" || confirmed<=0) return false;
   if(g_scSources47[id].observed>=confirmed || g_scSources47[id].touch<=0 || g_scSources47[id].touch>confirmed) return false;
   if(g_scSources47[id].poi)
     {
      if(g_scSources47[id].firstConfirmation!="" && g_scSources47[id].firstConfirmation!=event)
        {
         // Native A and B histories are replayed separately. Earliest CAUSAL confirmation
         // wins, not whichever chain's history happened to be scheduled first.
         if(g_scSources47[id].firstConfirmedAt<=0 || confirmed>=g_scSources47[id].firstConfirmedAt) return false;
         g_scSources47[id].firstConfirmation=event;g_scSources47[id].firstConfirmedAt=confirmed;
        }
      if(g_scSources47[id].firstConfirmation=="") {g_scSources47[id].firstConfirmation=event;g_scSources47[id].firstConfirmedAt=confirmed;g_scSources47[id].confirmations++;}
     }
   else
     {
      if(g_scSources47[id].sweep<=0 || g_scSources47[id].sweep>confirmed) return false;
      if(g_scSources47[id].firstConfirmation!=event) {g_scSources47[id].firstConfirmation=event;g_scSources47[id].confirmations++;}
     }
   int c=g_scSources47[id].context;
   if(c>=0 && c<ArraySize(g_scContexts47) && g_scContexts47[c].correction
      && g_scSources47[id].dir==g_scContexts47[c].trend && g_scContexts47[c].target==id)
     {g_scContexts47[c].reacted=id;g_scContexts47[c].expect=g_scContexts47[c].trend;g_scContexts47[c].waiting=false;}
   return true;
  }
bool TsScPermitCore47(const int context,const int source,const string event,const int dir,const double price)
  {
   if(context<0 || context>=ArraySize(g_scContexts47) || !TsScLive47(source) || (dir!=1 && dir!=-1)) return false;
   if(g_scSources47[source].context!=context || g_scSources47[source].dir!=dir || event=="" || (g_scSources47[source].poi && g_scSources47[source].firstConfirmation!=event)) return false;
   if(TsScFlip54(source) && g_scSources47[source].flipHit54>0) return false; //54 permanent unfilled expiry, no RR resurrection
   TsScEvaluate47(g_scContexts47[context],price);
   if(g_scContexts47[context].waiting || dir!=g_scContexts47[context].expect) return false;
   int parent=g_scContexts47[context].parent;
   if(parent>=0 && parent<ArraySize(g_scContexts47) && g_scContexts47[parent].correction
      && dir==-g_scContexts47[parent].trend)
     {
      // This is the immediate parent's arriving leg, NOT an unrelated scenario.
      // A grandparent never globally vetoes an independent nested opposite leg.
      TsScEvaluate47(g_scContexts47[parent],price);
      if(g_scContexts47[parent].waiting || g_scContexts47[parent].expect!=dir) return false;
     }
   return true;
  }
#endif
