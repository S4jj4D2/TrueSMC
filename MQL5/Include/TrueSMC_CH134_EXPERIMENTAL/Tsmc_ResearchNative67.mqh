//67 Read-only access to native ledger/engine. Included AFTER ScenarioSources47.
#ifndef TSMC_RESEARCH_NATIVE67_MQH
#define TSMC_RESEARCH_NATIVE67_MQH
int TsR67Layer(CTsmcEngine *e)
  {int c=TsScOwnerIndex47(e);return c>=0?g_scOwners47[c].layer:-1;}
void TsR67Bar(CTsmcEngine *e,const int dir,const datetime anchor,const int source,const string event,const string role,const int b)
  {
   if(e==NULL || !TsR67Ready(e.tf)) return;
   int layer=TsR67Layer(e);
   if(b<0 || b>e.cur || b>=ArraySize(e.T) || b>=ArraySize(e.O) || b>=ArraySize(e.H) || b>=ArraySize(e.L) || b>=ArraySize(e.C))
     {TsR67Row("BAR_MISSING",g_r67TF,layer,dir,anchor,source,event,role,b);return;}
   datetime closed=e.T[b]+PeriodSeconds(e.tf);
   if(closed>anchor)
     {TsR67Row("BAR_REJECT_FUTURE",g_r67TF,layer,dir,anchor,source,event,role,b,e.T[b]);return;}
   TsR67Row("BAR_ENGINE",g_r67TF,layer,dir,anchor,source,event,role,b,e.T[b],e.O[b],e.H[b],e.L[b],e.C[b],closed,0,"native_engine_arrays_may_be_TC2_synthetic");
   MqlRates raw[1];int n=CopyRates(_Symbol,e.tf,e.T[b],1,raw);
   if(n==1 && raw[0].time==e.T[b])
      TsR67Row("BAR_RAW",g_r67TF,layer,dir,anchor,source,event,role,b,raw[0].time,raw[0].open,raw[0].high,raw[0].low,raw[0].close,(double)raw[0].tick_volume,(double)raw[0].spread,"broker_raw_OHLC_not_tick_path");
   else TsR67Row("RAW_MISSING",g_r67TF,layer,dir,anchor,source,event,role,b,e.T[b],n);
  }
void TsR67Source(CTsmcEngine *e,const int id,const int dir,const datetime anchor,const string event)
  {
   if(e==NULL || !TsR67Ready(e.tf)) return;
   int layer=TsR67Layer(e);
   if(!TsScIndex47(id)) {TsR67Row("SOURCE_MISSING",g_r67TF,layer,dir,anchor,id,event,"native_ledger");return;}
   // Local copy only. No mutation to g_scSources47.
   TsScSource47 s=g_scSources47[id];
   TsR67Row("SOURCE_STATE",g_r67TF,layer,dir,anchor,id,event,s.kind,s.context,s.born,s.level,s.top,s.bot,(int)s.poi,(int)s.dead,(double)s.confirmations,s.key);
   TsR67Row("SOURCE_CLOCKS",g_r67TF,layer,dir,anchor,id,event,"observed_touch_lastTouch_sweep_failed_firstConfirm",s.epoch,s.born,s.observed,s.touch,s.lastTouch,s.sweep,s.failedAt,s.firstConfirmedAt,s.firstConfirmation);
   TsR67Row("SOURCE_FLAGS",g_r67TF,layer,dir,anchor,id,event,"active_obsolete_flipTarget_flipLock_flipHit",s.nativeBreak,s.born,(int)s.active,(int)s.obsolete,s.flipTarget54,s.flipLocked54,s.flipHit54,0,s.poi?"ONE_POI_CONFIRMATION":"REUSABLE_LIQUIDITY");
   int born=-1;for(int k=(int)MathMin(e.cur,ArraySize(e.T)-1);k>=0;k--) if(e.T[k]==s.born) {born=k;break;}
   TsR67Bar(e,dir,anchor,id,event,"SOURCE_BORN",born);
  }
#endif
