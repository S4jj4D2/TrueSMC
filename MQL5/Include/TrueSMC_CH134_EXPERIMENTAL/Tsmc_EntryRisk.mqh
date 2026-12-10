// 14.299 Per-entry STRUCTURAL-REFERENCE sizing budget, NOT a loss guarantee or aggregate cap.
#ifndef TSMC_ENTRY_RISK_MQH
#define TSMC_ENTRY_RISK_MQH
// Pure budget arithmetic, shared by normal sizing and the last automatic send boundary.
// NEVER force minimum lot, borrow rounding carry, bank risk, or round UP over budget.
double TsRiskBudgetVolume(const double requested,const double budget,const double perLot,
                          const double step,const double minimum,const double maximum)
  {
   if(!MathIsValidNumber(requested) || !MathIsValidNumber(budget) || !MathIsValidNumber(perLot) ||
      !MathIsValidNumber(step) || !MathIsValidNumber(minimum) || !MathIsValidNumber(maximum) ||
      requested<=0 || budget<=0 || perLot<=0 || step<=0 || minimum<=0 || maximum<minimum) return 0;
   double v=NormalizeDouble(MathFloor(MathMin(requested,MathMin(maximum,budget/perLot))/step+1e-10)*step,8);
   if(v*perLot>budget+1e-8 || v>requested+1e-10 || v>maximum+1e-10) v=NormalizeDouble(v-step,8);
   if(v<minimum-1e-10 || v<=0 || v*perLot>budget+1e-8) return 0;
   return v;
  }
// R7: current BALANCE only, not equity, initial base, staircase or stored cycle count.
// Existing persistent cycle state remains a permission/accounting concern, never rewritten here.
double TsEntryBudget7()
  {
   double balance=AccountInfoDouble(ACCOUNT_BALANCE);
   if(!MathIsValidNumber(balance) || balance<=0 || !MathIsValidNumber(InpMtRisk) || InpMtRisk<=0) return 0;
   double budget=balance*InpMtRisk/100.0;
   return (MathIsValidNumber(budget) && budget>0)?budget:0;
  }
double TsEntryRiskLot(const double requested,const double entry,const double reference)
  {
   // Uniform selected percentage for ALL automatic entries; no risk multiplier.
   // Strict reference cap stays mandatory; gaps/slippage may still change loss.
   double budget=TsEntryBudget7();
   double tick=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   // Conservative conversion: don't use a profit-side tick value smaller than loss-side value.
   double tv=MathMax(SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE),SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE_LOSS));
   double per=(tick>0 && tv>0)?MathAbs(entry-reference)/tick*tv+MathMax(0.0,InpRkCommLot):0;
   double mn=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN),step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP),mx=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double v=TsRiskBudgetVolume(requested,budget,per,step,mn,mx);
   if(v<=0)
     {if(TsLogAllowed(0,361)) PrintFormat("TrueSMC ENTRY_RISK_BLOCK | basePct=%.4f budget=%.4f requestedLot=%.8f minLot=%.8f perLotReference=%.4f noMinimumLotOverride=1 | sym=%s",InpMtRisk,budget,requested,mn,per,_Symbol);return 0;}
   if(TsLogAllowed(2,362)) PrintFormat("TrueSMC ENTRY_RISK | basePct=%.4f budget=%.4f requestedLot=%.8f candidateLot=%.8f referenceRisk=%.4f referenceSL=%.5f CURRENT_BALANCE_FIXED_PERCENT_R7=1 GAP_SLIPPAGE_RISK_REMAINS=1 | sym=%s",InpMtRisk,budget,requested,v,v*per,reference,_Symbol);
   return v;
  }
// Each actual AUTO wire retry checks the unchanged lot at the fresh quote.
// Never silently resize on retry: other serialized guards received the original lot.
bool Ts117WireRisk(const bool buy,const double lot,const double reference)
  {
   double quote=SymbolInfoDouble(_Symbol,buy?SYMBOL_ASK:SYMBOL_BID);
   if(!MathIsValidNumber(quote) || !MathIsValidNumber(reference) || quote<=0 || reference<=0 || (quote-reference)*(buy?1:-1)<=0) return false;
   double capped=TsEntryRiskLot(lot,quote,reference);bool ok=capped>0 && capped+1e-10>=lot;
   if(TsLogAllowed(1)) PrintFormat("TrueSMC SCENARIO117_WIRE_RISK | entry=%d quote=%.8f reference=%.8f factor=%.2f lot=%.8f capped=%.8f allow=%d",g_entryScope55,quote,reference,1.0,lot,capped,(int)ok);
   return ok;
  }
#endif
