//376 experimental ENTRY permission ONLY. Does not size, close, hedge, or reset state.
// Raw lots summed across managed AUTO baseMagic+11 on ALL account symbols.
// Must run under the existing shared account/magic lease before every physical send.
#ifndef TSMC_ENTRY_CAPACITY376_MQH
#define TSMC_ENTRY_CAPACITY376_MQH
#define TSMC_ENTRY376_BUILD "14.377"
long g_entryBlocked376=0,g_entryCapBlocked376=0,g_entryRRBlocked376=0;
datetime g_entryNotice376=0;
string g_entryReason376="",g_entryNoticeReason376="";
double g_entryUsed376=0,g_entryRR376=0;
bool TsEntryInputs376()
  {
   return MathIsValidNumber(InpMaxGrossLots376) && InpMaxGrossLots376>0.0
       && MathIsValidNumber(InpMinReferenceRR376) && InpMinReferenceRR376>0.0;
  }
// Reference RR deliberately matches geometric planRR: no commission adjustment.
// CH3: broker SL/TP are mandatory under EXACT2. Only scoped triggered CH may waive minimum RR; geometry and gross cap remain.
bool TsEntryRR376(const bool buy,const double reference,const double target,
                  const double bid,const double ask,double &rr,string &reason,const bool waiveMinimumRR=false,const bool scobOneR=false)
  {
   rr=0;reason="";
   if(!TsEntryInputs376()) {reason="INVALID_INPUT";return false;}
   if(!MathIsValidNumber(bid) || !MathIsValidNumber(ask) || bid<=0 || ask<bid)
     {reason="INVALID_QUOTE";return false;}
   if(!MathIsValidNumber(reference) || reference<=0)
     {reason="INVALID_REFERENCE";return false;}
   if(!MathIsValidNumber(target) || target<=0)
     {reason="UNKNOWN_TARGET";return false;}
   double entry=buy?ask:bid;
   double risk=buy?entry-reference:reference-entry;
   double reward=buy?target-entry:entry-target;
   if(!MathIsValidNumber(risk) || risk<=0) {reason="REFERENCE_WRONG_SIDE";return false;}
   if(!MathIsValidNumber(reward) || reward<=0) {reason="TARGET_WRONG_SIDE";return false;}
   rr=reward/risk;
   if(!MathIsValidNumber(rr) || rr<=0) {reason="INVALID_RR";return false;}
   double minimumRR5=scobOneR?1.0:InpMinReferenceRR376; // SC5 exactly 1R for confirmed SCOB, independent of legacy higher threshold
   if(!waiveMinimumRR && rr+1e-10<minimumRR5) {reason="RR_BELOW_MINIMUM";return false;}
   return true;
  }
bool TsEntryGross376(double &used,string &reason)
  {
   used=0;reason="";
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      if(PositionGetTicket(i)==0) {reason="POSITION_SNAPSHOT_UNAVAILABLE";return false;}
      if(PositionGetInteger(POSITION_MAGIC)!=(long)(InpMagic+11)) continue;
      double volume=PositionGetDouble(POSITION_VOLUME);
      if(!MathIsValidNumber(volume) || volume<=0) {reason="POSITION_VOLUME_INVALID";return false;}
      used+=volume;
     }
   // Remaining active order volume is reserved too. No live pending order is
   // created by this policy. Existing receipts still reconcile ambiguous fills.
   for(int i=OrdersTotal()-1;i>=0;i--)
     {
      if(OrderGetTicket(i)==0) {reason="ORDER_SNAPSHOT_UNAVAILABLE";return false;}
      if(OrderGetInteger(ORDER_MAGIC)!=(long)(InpMagic+11)) continue;
      double volume=OrderGetDouble(ORDER_VOLUME_CURRENT);
      if(!MathIsValidNumber(volume) || volume<0) {reason="ORDER_VOLUME_INVALID";return false;}
      used+=volume;
     }
   if(!MathIsValidNumber(used)) {reason="GROSS_VOLUME_INVALID";return false;}
   return true;
  }
bool TsEntryBlock376(const string reason,const double requested,const double used,const double rr)
  {
   g_entryReason376=reason;g_entryUsed376=used;g_entryRR376=rr;g_entryBlocked376++;
   if(reason=="GROSS_CAP") g_entryCapBlocked376++;else g_entryRRBlocked376++;
   datetime now=TimeCurrent();
   if(reason!=g_entryNoticeReason376 || g_entryNotice376==0 || now<g_entryNotice376 || now-g_entryNotice376>=60)
     {
      g_entryNotice376=now;g_entryNoticeReason376=reason;
      if(TsLogAllowed(1,501)) PrintFormat("TrueSMC ENTRY376_BLOCK | reason=%s usedGrossLots=%.8f requestedLots=%.8f cap=%.8f referenceRR=%.8f configuredMinRR=%.8f scopedPolicy=TRIGGERED_CH_NO_MIN_CONFIRMED_SCOB_1R_OTHER_INPUT noSend=1 noClip=1 noForcedClose=1 persistentStateUntouched=1",reason,used,requested,InpMaxGrossLots376,rr,InpMinReferenceRR376);
     }
   return false;
  }
bool TsEntryPermit376(const bool buy,const double requested,const double reference,const double target,
                      const double bid,const double ask,const bool waiveMinimumRR=false,const bool scobOneR=false)
  {
   g_entryReason376="";g_entryUsed376=0;g_entryRR376=0;
   if(!MathIsValidNumber(requested) || requested<=0) return TsEntryBlock376("INVALID_REQUEST_VOLUME",requested,0,0);
   string reason;double rr=0;
   if(!TsEntryRR376(buy,reference,target,bid,ask,rr,reason,waiveMinimumRR,scobOneR)) return TsEntryBlock376(reason,requested,0,rr);
   double used=0;
   if(!TsEntryGross376(used,reason)) return TsEntryBlock376(reason,requested,used,rr);
   if(used+requested>InpMaxGrossLots376+1e-8) return TsEntryBlock376("GROSS_CAP",requested,used,rr);
   g_entryUsed376=used;g_entryRR376=rr;return true;
  }
#endif
