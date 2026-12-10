//375 Step-risk basis and balance5%/current-multiplier basket target; NEW LOSS disabled.
// Retain370 state/anchors and monotone historical count for compatible, fail-closed migration.
// Legacy count is bookkeeping only; never sets the375 risk multiplier. No segregation.
#ifndef TSMC_RISK_CYCLE370_MQH
#define TSMC_RISK_CYCLE370_MQH
bool TsCycleCountValid370(const double n)
  {return MathIsValidNumber(n) && n>=0 && n<=1000000000.0 && MathFloor(n)==n;}
// Pure preview: below2x full balance; each observed complete extra initial block is excluded.
// A decline NEVER decreases a previously committed count.
double TsCycleCandidate370(const double base,const double balance,const double held)
  {
   if(!MathIsValidNumber(base) || !MathIsValidNumber(balance) || base<=0 || balance<=0 || !TsCycleCountValid370(held)) return -1;
   double n=MathMax(held,MathMax(0.0,MathFloor(balance/base)-1.0));
   return TsCycleCountValid370(n) && MathIsValidNumber(n*base)?n:-1;
  }
//375 Current-balance integer growth steps; below initial use fractional decline.
// This is NOT a peak latch and NOT the persistent legacy receipt/count ledger.
double TsCycleMultiplier375(const double base,const double balance)
  {
   if(!MathIsValidNumber(base) || !MathIsValidNumber(balance) || base<=0 || balance<=0) return 0;
   double ratio=balance/base;
   if(!MathIsValidNumber(ratio) || ratio<=0) return 0;
   double k=ratio<1.0?ratio:MathFloor(ratio);
   return MathIsValidNumber(k) && k>0?k:0;
  }
// Legacy accessor retained so EVERY sizing lane/retry uses the same policy.
double TsCycleActive370(const double base,const double balance,const double held)
  {
   if(!TsCycleCountValid370(held)) return 0;
   double k=TsCycleMultiplier375(base,balance);
   if(k<=0) return 0;
   double basis=balance<base?balance:base*k;
   return MathIsValidNumber(basis) && basis>0?basis:0;
  }
double TsCycleProfitTarget375(const double base,const double balance)
  {
   double k=TsCycleMultiplier375(base,balance);
   if(k<=0) return 0;
   double target=(balance*0.05)/k;
   return MathIsValidNumber(target) && target>0?target:0;
  }
double TsCycleBasis370()
  {
   string s=TsSepKey368();
   if(GlobalVariableGet(s+"cy370.v")!=370 || !GlobalVariableCheck(s+"cy370.n")) return 0;
   return TsCycleActive370(TsSepBase368(),AccountInfoDouble(ACCOUNT_BALANCE),GlobalVariableGet(s+"cy370.n"));
  }
// Wrapper fails closed on missing/corrupt original-base or legacy state.
double TsCycleTarget375()
  {
   if(TsCycleBasis370()<=0) return 0;
   return TsCycleProfitTarget375(TsSepBase368(),AccountInfoDouble(ACCOUNT_BALANCE));
  }
// Permanent marker prevents missing/expired cycle GVs from silently releasing old blocks.
// Actual count lives in one atomic GV; back up that GV AND both permanent anchor files.
bool TsCycleAnchor370(const double base,const bool create)
  {
   if(MQLInfoInteger(MQL_TESTER)) return true;
   string name=TsBasketKey()+"CY370.anchor";
   if(create && FileIsExist(name,FILE_COMMON)) return TsSepFail368("CYCLE_ANCHOR_EXISTS_RESTORE_STATE");
   int f=FileOpen(name,(create?FILE_WRITE:FILE_READ)|FILE_BIN|FILE_COMMON);
   if(f==INVALID_HANDLE) return TsSepFail368("CYCLE_ANCHOR_UNAVAILABLE");
   bool ok=false;
   if(create)
     {FileWriteDouble(f,370);FileWriteDouble(f,base);FileWriteDouble(f,base);FileFlush(f);ok=FileSize(f)==24;}
   else if(FileSize(f)==24)
     {double v=FileReadDouble(f),a=FileReadDouble(f),b=FileReadDouble(f);ok=v==370 && a==base && b==base;}
   FileClose(f);return ok || TsSepFail368("CYCLE_ANCHOR_CORRUPT");
  }
bool TsCycleEnsure370(const string key,double &lease)
  {
   string s=TsSepKey368();double base=TsSepBase368();if(base<=0) return false;
   if(GlobalVariableCheck(s+"cy370.v"))
     {
      if(GlobalVariableGet(s+"cy370.v")!=370 || !GlobalVariableCheck(s+"cy370.n") || !TsCycleCountValid370(GlobalVariableGet(s+"cy370.n"))) return TsSepFail368("INVALID_CYCLE_STATE_RESTORE_BACKUP");
      return TsCycleAnchor370(base,false);
     }
   if(GlobalVariableCheck(s+"cy370.n") || (!MQLInfoInteger(MQL_TESTER) && FileIsExist(TsBasketKey()+"CY370.anchor",FILE_COMMON))) return TsSepFail368("CYCLE_STATE_MISSING_NO_SILENT_RELEASE");
   // First370 activation has no reliable record of older historical peaks.
   // Existing settlements must finish before their net result advances the count.
   int state=(int)GlobalVariableGet(s+"state");double balance=AccountInfoDouble(ACCOUNT_BALANCE);
   double n=(state==1 || state==2)?0:TsCycleCandidate370(base,balance,0);
   if(n<0 || !TsBasketRenew(key,lease) || !TsSepPut368("cy370.n",n)) return false;
   if(!TsCycleAnchor370(base,true) || !TsSepPut368("cy370.v",370)) return false;
   GlobalVariablesFlush();
   PrintFormat("TrueSMC CYCLE375_READY | initialBase=%.4f legacyBlocks=%.0f legacyBlockAmount=%.4f currentBalance=%.4f riskBalanceBasis=%.4f basisPolicy=375_CURRENT_INTEGER_STEPS_FRACTIONAL_BELOW_INITIAL legacyCountSizingEffect=NONE countRewind=NEVER375",base,n,n*base,balance,TsCycleBasis370());
   return true;
  }
bool TsCycleSync370(const string key,double &lease)
  {
   string s=TsSepKey368();double old=GlobalVariableGet(s+"cy370.n");
   double n=TsCycleCandidate370(TsSepBase368(),AccountInfoDouble(ACCOUNT_BALANCE),old);
   if(n<0) return TsSepFail368("CYCLE_BALANCE_OR_COUNT_UNAVAILABLE");
   if(n==old) return true;
   if(!TsBasketRenew(key,lease) || !TsSepPut368("cy370.n",n)) return false;
   GlobalVariablesFlush();
   PrintFormat("TrueSMC CYCLE375_ADVANCE | legacyBlocks=%.0f legacyBlockAmount=%.4f riskBalanceBasis=%.4f legacyCountSizingEffect=NONE basisPolicy=375_CURRENT_INTEGER_STEPS_FRACTIONAL_BELOW_INITIAL",n,n*TsSepBase368(),TsCycleBasis370());
   return true;
  }
//375 Preserve already committed legacy loss/24h/receipt fences; never create a NEW loss.
// Resumed sizing is recalculated from current balance, never from legacy peak/count.
bool TsCycleRestart370(const string key,double &lease)
  {
   string s=TsSepKey368();
   if(GlobalVariableGet(s+"state")!=3 || TimeCurrent()<(datetime)GlobalVariableGet(s+"until") || TsCycleOwnedCount()!=0 || GlobalVariableGet(s+"flight")!=0) return false;
   double base=TsSepBase368(),balance=AccountInfoDouble(ACCOUNT_BALANCE),held=GlobalVariableGet(s+"cy370.n");
   if(base<=0 || !MathIsValidNumber(balance) || balance<=0 || !TsCycleCountValid370(held)) return false;
   return TsCycleActive370(base,balance,held)>0;
  }
#endif
