//14.377.38 Configurable cycle NET target, default1%; frozen per cycle. C37 namespace/anchors retained.
#ifndef TSMC_CYCLE_ONLY37_MQH
#define TSMC_CYCLE_ONLY37_MQH
string g_c37Error="";
bool g_c37Tester=false;
string TsC37Key() {return TsBasketKey()+"C37.";}
bool TsC37Fail(const string why)
  {
   if(why!=g_c37Error) PrintFormat("TrueSMC CYCLE37_WAIT | reason=%s noFinancialReset=1",why);
   g_c37Error=why;return false;
  }
bool TsC37Put(const string field,const double value) {return GlobalVariableSet(TsC37Key()+field,value)!=0;}
bool TsC37Ticket(const string field,const ulong ticket)
  {
   string k=TsC37Key();TsCycleStoreTicket(k,field,ticket);
   return GlobalVariableCheck(k+field+"H") && GlobalVariableCheck(k+field+"L") && TsCycleLoadTicket(k,field)==ticket;
  }
bool TsModeOn37()
  {double v=GlobalVariableGet(TsC37Key()+"v");return (v==37 || v==38) && GlobalVariableGet(TsC37Key()+"mode")==1;}
bool TsC38PctValid(const double pct) {return MathIsValidNumber(pct) && pct>0;}
bool TsC38PctStore(const double pct,const double seq)
  {
   if(!TsC38PctValid(pct) || !TsC37Put("pct",pct) || !TsC37Put("pctCopy",pct) || !TsC37Put("pctSeq",seq)) return false;
   GlobalVariablesFlush();return true;
  }
// Schema upgrade: an already-open/committed37 cycle ALWAYS retains its original5%.
// Commit v38 LAST; a crash before that safely repeats the SAME legacy5% assignment.
bool TsC38PctEnsure(const string key,double &lease,const int phase)
  {
   string s=TsC37Key();double v=GlobalVariableGet(s+"v");
   if(v==37)
     {
      if(phase>0 && !TsC38PctStore(5.0,GlobalVariableGet(s+"seq"))) return false;
      if(!TsBasketRenew(key,lease) || !TsC37Put("v",38)) return false;
      GlobalVariablesFlush();
     }
   if(GlobalVariableGet(s+"v")!=38) return TsC37Fail("UNKNOWN_PERCENT_SCHEMA");
   if(phase==0) return true;
   if(!GlobalVariableCheck(s+"pct") || !GlobalVariableCheck(s+"pctCopy") || !GlobalVariableCheck(s+"pctSeq")
      || !TsC38PctValid(GlobalVariableGet(s+"pct")) || GlobalVariableGet(s+"pct")!=GlobalVariableGet(s+"pctCopy")
      || GlobalVariableGet(s+"pctSeq")!=GlobalVariableGet(s+"seq")) return TsC37Fail("FROZEN_PERCENT_MISSING_OR_CORRUPT_NO_REBASE");
   double target=GlobalVariableGet(s+"base")*(GlobalVariableGet(s+"pct")/100.0);
   return (MathIsValidNumber(target) && target>0) || TsC37Fail("INVALID_FROZEN_PERCENT_TARGET");
  }
double TsC38Target()
  {
   string s=TsC37Key();double pct=GlobalVariableGet(s+"pct");
   if(GlobalVariableGet(s+"v")!=38 || !TsC38PctValid(pct) || pct!=GlobalVariableGet(s+"pctCopy") || GlobalVariableGet(s+"pctSeq")!=GlobalVariableGet(s+"seq")) return 0;
   double target=GlobalVariableGet(s+"base")*(pct/100.0);
   return MathIsValidNumber(target) && target>0?target:0;
  }
string TsC37VoteKey() {return TsC37Key()+"V"+IntegerToString(ChartID());}
void TsModeDetach37() {GlobalVariableDel(TsC37VoteKey());GlobalVariableDel(TsC37Key()+"P"+IntegerToString(ChartID()));}
bool TsC37Vote(bool &desired)
  {
   // Same-terminal chart consensus. Differing switches block entries, never change
   // the management of a live basket. A dead chart vote expires after 120 seconds.
   double stamp=(double)TimeLocal()+1;
   if(!TsC38PctValid(InpCycleProfitPct) || GlobalVariableSet(TsC37Key()+"P"+IntegerToString(ChartID()),InpCycleProfitPct)==0
      || GlobalVariableSet(TsC37VoteKey(),InpCycleOnly37?stamp:-stamp)==0) return false;
   string prefix=TsC37Key()+"V";desired=InpCycleOnly37;
   for(int i=GlobalVariablesTotal()-1;i>=0;i--)
     {
      string name=GlobalVariableName(i);if(StringFind(name,prefix)!=0) continue;
      double vote=GlobalVariableGet(name);
      if(MathAbs(vote)<stamp-120) continue;
      if((vote>0)!=desired) return false;
      string pctKey=TsC37Key()+"P"+StringSubstr(name,StringLen(prefix));
      if(desired && (!GlobalVariableCheck(pctKey) || GlobalVariableGet(pctKey)!=InpCycleProfitPct)) return false;
     }
   return true;
  }
bool TsC37Anchor(const bool create)
  {
   if(MQLInfoInteger(MQL_TESTER)) return true;
   string name=TsC37Key()+"anchor";
   if(create && FileIsExist(name,FILE_COMMON)) return TsC37Fail("STATE_MISSING_RESTORE_C37_BACKUP");
   int f=FileOpen(name,(create?FILE_WRITE:FILE_READ)|FILE_BIN|FILE_COMMON);
   if(f==INVALID_HANDLE) return TsC37Fail("ANCHOR_UNAVAILABLE");
   bool ok=false;
   if(create) {FileWriteDouble(f,37);FileFlush(f);ok=FileSize(f)==8;}
   else if(FileSize(f)==8) ok=FileReadDouble(f)==37;
   FileClose(f);return ok || TsC37Fail("ANCHOR_CORRUPT");
  }
bool TsC37SafeFlat(const string key)
  {
   return TsCycleOwnedCount()==0 && TsSepOrdersClear368() && TsReviewNormalReceipt(key)
       && TsResolveLegacyReceipt(key) && GlobalVariableGet(TsSepKey368()+"state")==0
       && GlobalVariableGet(TsSepKey368()+"flight")==0 && GlobalVariableGet(TsC37Key()+"flight")==0;
  }
bool TsC37Ensure(const string key,double &lease)
  {
   string s=TsC37Key();
   if(!GlobalVariableCheck(s+"v"))
     {
      if(GlobalVariableCheck(s+"mode") || GlobalVariableCheck(s+"phase")) return TsC37Fail("PARTIAL_INIT_RESTORE_STATE");
      bool desired=false,agree=TsC37Vote(desired);
      int mode=(agree && desired && TsC37SafeFlat(key))?1:0;
      if(!TsC37Anchor(true) || !TsC37Put("mode",mode) || !TsC37Put("phase",0) || !TsC37Put("flight",0)
         || !TsC37Put("retry",0) || !TsC37Put("cursor",0) || !TsC37Put("seq",0) || !TsC37Ticket("target",0)
         || !TsC37Ticket("co",0) || !TsC37Ticket("cd",0) || !TsBasketRenew(key,lease) || !TsC37Put("v",37)) return false;
      GlobalVariablesFlush();
     }
   string fields[13]={"v","mode","phase","flight","retry","cursor","seq","targetH","targetL","coH","coL","cdH","cdL"};
   for(int i=0;i<13;i++) if(!GlobalVariableCheck(s+fields[i]) || !MathIsValidNumber(GlobalVariableGet(s+fields[i]))) return TsC37Fail("INCOMPLETE_STATE_RESTORE_BACKUP");
   double mode=GlobalVariableGet(s+"mode"),phase=GlobalVariableGet(s+"phase"),flight=GlobalVariableGet(s+"flight");
   if((GlobalVariableGet(s+"v")!=37 && GlobalVariableGet(s+"v")!=38) || (mode!=0 && mode!=1) || phase<0 || phase>2 || phase!=(int)phase || (flight!=0 && flight!=1) || (mode==0 && (phase!=0 || flight!=0))) return TsC37Fail("INVALID_STATE_NO_GUESSING");
   if(GlobalVariableGet(s+"retry")<0 || GlobalVariableGet(s+"cursor")<0 || GlobalVariableGet(s+"cursor")!=MathFloor(GlobalVariableGet(s+"cursor")) || GlobalVariableGet(s+"seq")<0 || GlobalVariableGet(s+"seq")!=MathFloor(GlobalVariableGet(s+"seq")) || (flight==1 && phase!=2)) return TsC37Fail("INVALID_EXECUTION_COUNTERS");
   if(phase>0)
     {
      string epoch[6]={"base","baseCopy","from","fromCopy","cutH","cutL"};
      for(int i=0;i<6;i++) if(!GlobalVariableCheck(s+epoch[i]) || !MathIsValidNumber(GlobalVariableGet(s+epoch[i]))) return TsC37Fail("EPOCH_FIELDS_MISSING");
      if(GlobalVariableGet(s+"base")<=0 || GlobalVariableGet(s+"base")!=GlobalVariableGet(s+"baseCopy") || GlobalVariableGet(s+"from")<=0 || GlobalVariableGet(s+"from")!=GlobalVariableGet(s+"fromCopy")) return TsC37Fail("EPOCH_CORRUPT_NO_REBASE");
     }
   if(!TsC37Anchor(false)) return false;
   return TsC38PctEnsure(key,lease,(int)phase);
  }
bool TsModeInit37()
  {
   if(!TsC38PctValid(InpCycleProfitPct)) return TsC37Fail("INVALID_INPUT_PERCENT_MUST_BE_FINITE_POSITIVE");
   if(MQLInfoInteger(MQL_TESTER) && !g_c37Tester) {GlobalVariablesDeleteAll(TsC37Key());g_c37Tester=true;}
   bool desired=false;TsC37Vote(desired);
   string key=TsBasketKey();double lease;if(!TsBasketLock(key,lease)) return true;
   bool ok=TsC37Ensure(key,lease);GlobalVariableSetOnCondition(key+"lock",0.,lease);
   PrintFormat("TrueSMC CYCLE37_CFG | requested=%d effective=%d requestedTargetPct=%.8f target=FROZEN_BALANCE_X_FROZEN_PCT_DIV100 metric=SIGNED_REALIZED_PLUS_FLOATING_NET scope=AUTO_ALL_SYMBOLS noBrokerSLTPWhenOn=1 referenceSizingUnchanged=1 switch=CONSENSUS_AND_FLAT_RECEIPTS_CLEAR noStopoutGuarantee=1",(int)InpCycleOnly37,(int)TsModeOn37(),InpCycleProfitPct);
   return ok;
  }
// Called under the account/Magic lease immediately before the FIRST actual send.
// A refusal with no fills is abandoned only once every entry receipt is terminal.
bool TsCyclePrepare37(const string key,double &lease)
  {
   if(!TsModeOn37()) return true;
   string s=TsC37Key();int phase=(int)GlobalVariableGet(s+"phase");
   if(phase==1) return TsC37Ensure(key,lease);
   if(phase!=0 || GlobalVariableGet(s+"v")!=38 || TsCycleOwnedCount()!=0 || !TsSepOrdersClear368() || !TsC38PctValid(InpCycleProfitPct)) return false;
   double balance=AccountInfoDouble(ACCOUNT_BALANCE);long from=(long)TimeCurrent()*1000;ulong cut=0;
   double plannedTarget=balance*(InpCycleProfitPct/100.0);
   if(!MathIsValidNumber(balance) || balance<=0 || !MathIsValidNumber(plannedTarget) || plannedTarget<=0 || from<=0 || !HistorySelect((datetime)(from/1000),TimeCurrent())) return false;
   for(int i=0;i<HistoryDealsTotal();i++)
     {
      ulong d=HistoryDealGetTicket(i);if(d==0) return false;long t=HistoryDealGetInteger(d,DEAL_TIME_MSC);
      if(t>from) {from=t;cut=d;} else if(t==from && d>cut) cut=d;
     }
   if(!TsBasketRenew(key,lease) || !TsC37Put("base",balance) || !TsC37Put("baseCopy",balance)
      || !TsC37Put("from",(double)from) || !TsC37Put("fromCopy",(double)from) || !TsC37Ticket("cut",cut)
      || !TsC37Put("seq",GlobalVariableGet(s+"seq")+1)
      || !TsC38PctStore(InpCycleProfitPct,GlobalVariableGet(s+"seq"))) return false;
   GlobalVariablesFlush();if(!TsC37Put("phase",1)) return false;GlobalVariablesFlush();
   PrintFormat("TrueSMC CYCLE38_START | seq=%.0f frozenBalance=%.4f frozenPct=%.8f fixedTarget=%.4f beforeActualRequest=1",GlobalVariableGet(s+"seq"),balance,GlobalVariableGet(s+"pct"),TsC38Target());
   return true;
  }
struct TsC37Position {ulong id;double entered,remaining,fees;};
int TsC37Find(TsC37Position &p[],const ulong id)
  {for(int i=0;i<ArraySize(p);i++) if(p[i].id==id) return i;return -1;}
bool TsC37After(const ulong deal,const long from,const ulong cut)
  {long t=HistoryDealGetInteger(deal,DEAL_TIME_MSC);return t>from || (t==from && deal>cut);}
bool TsC37Net(double &realized,double &floating,int &count)
  {
   realized=0;floating=0;count=0;string s=TsC37Key();
   long from=(long)GlobalVariableGet(s+"from");ulong cut=TsCycleLoadTicket(s,"cut");
   if(from<=0 || !HistorySelect((datetime)(from/1000),TimeCurrent())) return false;
   int dn=HistoryDealsTotal();TsC37Position p[];
   // Establish ownership from cycle ENTRY deals, not the magic of a manual close.
   for(int i=0;i<dn;i++)
     {
      ulong d=HistoryDealGetTicket(i);if(d==0) return false;if(!TsC37After(d,from,cut)) continue;
      if(HistoryDealGetInteger(d,DEAL_MAGIC)!=(long)(InpMagic+11) || HistoryDealGetInteger(d,DEAL_ENTRY)!=DEAL_ENTRY_IN) continue;
      long type=HistoryDealGetInteger(d,DEAL_TYPE);if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL) continue;
      ulong id=(ulong)HistoryDealGetInteger(d,DEAL_POSITION_ID);if(id==0) return false;
      if(TsC37Find(p,id)<0) {int n=ArraySize(p);if(ArrayResize(p,n+1)!=n+1) return false;p[n].id=id;p[n].entered=0;p[n].remaining=0;p[n].fees=0;}
     }
   for(int i=0;i<dn;i++)
     {
      ulong d=HistoryDealGetTicket(i);if(d==0) return false;if(!TsC37After(d,from,cut)) continue;
      ulong id=(ulong)HistoryDealGetInteger(d,DEAL_POSITION_ID);int k=TsC37Find(p,id);
      if(k<0)
        {
         if(HistoryDealGetInteger(d,DEAL_MAGIC)==(long)(InpMagic+11)) return TsC37Fail("UNATTRIBUTED_OWN_DEAL_NO_INVENTED_NET");
         continue;
        }
      double profit=HistoryDealGetDouble(d,DEAL_PROFIT),swap=HistoryDealGetDouble(d,DEAL_SWAP),comm=HistoryDealGetDouble(d,DEAL_COMMISSION),fee=HistoryDealGetDouble(d,DEAL_FEE),v=HistoryDealGetDouble(d,DEAL_VOLUME);
      if(!MathIsValidNumber(profit) || !MathIsValidNumber(swap) || !MathIsValidNumber(comm) || !MathIsValidNumber(fee) || !MathIsValidNumber(v) || v<0) return false;
      realized+=profit+swap+comm+fee;
      long type=HistoryDealGetInteger(d,DEAL_TYPE);if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL) continue;
      long e=HistoryDealGetInteger(d,DEAL_ENTRY);
      if(e==DEAL_ENTRY_IN) {p[k].entered+=v;p[k].remaining+=v;p[k].fees+=MathMax(0.,-comm)+MathMax(0.,-fee);}
      else if(e==DEAL_ENTRY_OUT || e==DEAL_ENTRY_OUT_BY) p[k].remaining-=v;
      else return TsC37Fail("NETTING_REVERSAL_UNSUPPORTED");
     }
   int pn=PositionsTotal();
   for(int i=0;i<pn;i++)
     {
      ulong tk=PositionGetTicket(i);if(tk==0) return false;if(!TsBasketOwned()) continue;
      int k=TsC37Find(p,(ulong)PositionGetInteger(POSITION_IDENTIFIER));if(k<0) return TsC37Fail("OPEN_POSITION_WITHOUT_CYCLE_ENTRY_HISTORY");
      string symbol=PositionGetString(POSITION_SYMBOL);MqlTick q;
      if(!SymbolInfoTick(symbol,q) || !MathIsValidNumber(q.bid) || !MathIsValidNumber(q.ask) || q.bid<=0 || q.ask<q.bid || q.time>TimeCurrent() || TimeCurrent()-q.time>10) return false;
      double v=PositionGetDouble(POSITION_VOLUME),profit=PositionGetDouble(POSITION_PROFIT),swap=PositionGetDouble(POSITION_SWAP);
      if(!MathIsValidNumber(v) || v<=0 || p[k].entered<=0 || MathAbs(p[k].remaining-v)>1e-7 || !MathIsValidNumber(profit) || !MathIsValidNumber(swap)) return false;
      // Entry fees already appear ONCE in realized. Only remaining exit cost is estimated.
      double exitFee=MathMax(MathMax(0.,InpRkCommLot)*v*0.5,p[k].fees*v/p[k].entered);
      floating+=profit+swap-exitFee;p[k].remaining=0;count++;
     }
   for(int i=0;i<ArraySize(p);i++) if(MathAbs(p[i].remaining)>1e-7) return TsC37Fail("DEALS_AND_POSITION_VOLUME_NOT_RECONCILED");
   return pn==PositionsTotal() && dn==HistoryDealsTotal() && MathIsValidNumber(realized) && MathIsValidNumber(floating);
  }
// Receipt machinery uses its OWN prefix, never changes SEP368 receipts or debt.
bool TsC37ReviewClose()
  {
   string s=TsC37Key();if(GlobalVariableGet(s+"flight")==0) return true;
   ulong order=TsCycleLoadTicket(s,"co"),deal=TsCycleLoadTicket(s,"cd"),target=TsCycleLoadTicket(s,"target");
   if(order==0 && deal>0 && HistoryDealSelect(deal)) order=(ulong)HistoryDealGetInteger(deal,DEAL_ORDER);
   if(order==0 || OrderSelect(order) || !HistoryOrderSelect(order)) return TsC37Fail("CLOSE_RECEIPT_UNRESOLVED_NO_BLIND_RETRY");
   long state=HistoryOrderGetInteger(order,ORDER_STATE);
   if(state!=ORDER_STATE_FILLED && state!=ORDER_STATE_CANCELED && state!=ORDER_STATE_REJECTED && state!=ORDER_STATE_EXPIRED) return false;
   if(HistoryOrderGetInteger(order,ORDER_MAGIC)!=(long)(InpMagic+11) || (ulong)HistoryOrderGetInteger(order,ORDER_POSITION_ID)!=target) return TsC37Fail("CLOSE_ORDER_OWNERSHIP_MISMATCH");
   double initial=HistoryOrderGetDouble(order,ORDER_VOLUME_INITIAL),remaining=HistoryOrderGetDouble(order,ORDER_VOLUME_CURRENT),filled=0;
   if(!MathIsValidNumber(initial) || !MathIsValidNumber(remaining) || initial<=0 || remaining<0 || remaining>initial || !HistorySelect(0,TimeCurrent())) return false;
   for(int i=0;i<HistoryDealsTotal();i++)
     {
      ulong d=HistoryDealGetTicket(i);if(d==0) return false;if((ulong)HistoryDealGetInteger(d,DEAL_ORDER)!=order) continue;
      long e=HistoryDealGetInteger(d,DEAL_ENTRY);
      if((ulong)HistoryDealGetInteger(d,DEAL_POSITION_ID)!=target || (e!=DEAL_ENTRY_OUT && e!=DEAL_ENTRY_OUT_BY)) return TsC37Fail("CLOSE_DEAL_POSITION_MISMATCH");
      filled+=HistoryDealGetDouble(d,DEAL_VOLUME);
     }
   if(!MathIsValidNumber(filled) || MathAbs(filled-(initial-remaining))>1e-7 || (state==ORDER_STATE_FILLED && MathAbs(filled-initial)>1e-7)) return false;
   if(!TsC37Put("flight",0)) return false;GlobalVariablesFlush();return true;
  }
bool TsC37Settle(const string key,double &lease)
  {
   string s=TsC37Key();
   if(!TsModeOn37() || GlobalVariableGet(s+"phase")!=2 || !TsBasketRenew(key,lease) || !TsC37ReviewClose()) return false;
   if(TsCycleOwnedCount()==0)
     {
      double r=0,f=0;int n=0;
      if(!TsC37SafeFlat(key) || !TsC37Net(r,f,n)) return false;
      PrintFormat("TrueSMC CYCLE37_FINISH | seq=%.0f frozenBalance=%.4f triggerTarget=%.4f actualNet=%.4f exactProfitNotGuaranteed=1",GlobalVariableGet(s+"seq"),GlobalVariableGet(s+"base"),TsC38Target(),r);
      if(!TsC37Put("phase",0)) return false;GlobalVariablesFlush();return false;
     }
   if(TimeCurrent()<(datetime)GlobalVariableGet(s+"retry")) return false;
   if(!TsC37Put("retry",(double)TimeCurrent()+1)) return false;
   ulong tickets[];int n=0,pn=PositionsTotal();if(ArrayResize(tickets,pn)!=pn) return false;
   for(int i=0;i<pn;i++) {ulong tk=PositionGetTicket(i);if(tk==0) return false;if(TsBasketOwned()) tickets[n++]=tk;}
   if(n<=0 || pn!=PositionsTotal()) return false;
   int start=(int)MathMod(GlobalVariableGet(s+"cursor"),(double)n);
   for(int i=0;i<n;i++)
     {
      int ix=(start+i)%n;ulong tk=tickets[ix];if(!PositionSelectByTicket(tk) || !TsBasketOwned()) continue;
      string symbol=PositionGetString(POSITION_SYMBOL);ulong id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
      if(!g_bpTrade.SetTypeFillingBySymbol(symbol)) continue;
      if(!TsBasketRenew(key,lease) || !TsC37Put("cursor",ix+1) || !TsC37Ticket("target",id) || !TsC37Ticket("co",0) || !TsC37Ticket("cd",0) || !TsC37Put("flight",1)) return false;
      GlobalVariablesFlush();bool ok=g_bpTrade.PositionClose(tk);uint rc=g_bpTrade.ResultRetcode();TsPolicyChanged();
      if(!TsC37Ticket("co",g_bpTrade.ResultOrder()) || !TsC37Ticket("cd",g_bpTrade.ResultDeal())) return TsC37Fail("CLOSE_RECEIPT_WRITE_FAILED");
      bool ambiguous=rc==0 || rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL || rc==TRADE_RETCODE_PLACED || rc==TRADE_RETCODE_TIMEOUT || rc==TRADE_RETCODE_CONNECTION;
      if(!ambiguous && !TsC37Put("flight",0)) return false;GlobalVariablesFlush();
      PrintFormat("TrueSMC CYCLE37_CLOSE | ticket=%I64u ok=%d rc=%u receiptPending=%d committedUntilFlat=1",tk,(int)ok,rc,(int)ambiguous);
      if(ambiguous) TsC37ReviewClose();return false;
     }
   return false;
  }
bool TsC37Work(const string key,double &lease,const bool reserved=false)
  {
   if(!TsSepEnsure368(key,lease) || !TsC37Ensure(key,lease)) return false;
   string s=TsC37Key();bool desired=false,agree=TsC37Vote(desired);bool effective=TsModeOn37();
   int phase=(int)GlobalVariableGet(s+"phase");
   // Never switch management mid-cycle, even after manual flattening until its
   // entry/close receipts and history agree. New modes do not adopt legacy trades.
   if(phase==0 && agree && desired!=effective && TsC37SafeFlat(key))
     {
      if(!TsC37Put("mode",desired?1:0)) return false;GlobalVariablesFlush();effective=desired;
      PrintFormat("TrueSMC CYCLE37_MODE | effective=%d flatAndAllReceiptsClear=1",(int)effective);
     }
   if(!effective) return TsSepLegacyWork368(key,lease) && agree && !desired;
   if(phase==2) return TsC37Settle(key,lease);
   if(phase==1)
     {
      // New entry reservation is local and not yet a broker receipt; only the
      // serialized retry path may skip reviewing that reservation.
      if((!reserved && !TsReviewNormalReceipt(key)) || !TsResolveLegacyReceipt(key) || !TsSepOrdersClear368()) return false;
      double r=0,f=0;int n=0;if(!TsC37Net(r,f,n)) return false;
      if(n==0 && !reserved)
        {
         if(!TsC37SafeFlat(key) || !TsC37Put("phase",0)) return false;GlobalVariablesFlush();return false;
        }
      double target=TsC38Target();if(target<=0) return false;
      if(n>0 && r+f>=target)
        {
         if(!TsBasketRenew(key,lease) || !TsC37Put("triggerNet",r+f) || !TsC37Put("phase",2)) return false;GlobalVariablesFlush();
         PrintFormat("TrueSMC CYCLE37_COMMIT | realized=%.4f floatingAfterExitAllowance=%.4f fixedTarget=%.4f latch=UNTIL_CONFIRMED_FLAT",r,f,target);
         // Do not close while this callback owns a new-entry reservation.
         if(!reserved) TsC37Settle(key,lease);return false;
        }
     }
   return agree && desired;
  }
bool TsSepWork368(const string key,double &lease) {return TsC37Work(key,lease);}
bool TsSepPermission368(const string key,double &lease,const bool reserved)
  {
   if(!TsC37Work(key,lease,reserved)) return false;
   if(!TsModeOn37()) return TsSepLegacyPermission368(key,lease,reserved,true);
   if(GlobalVariableGet(TsC37Key()+"phase")==2 || GlobalVariableGet(TsC37Key()+"flight")!=0) return false;
   if((!reserved && !TsReviewNormalReceipt(key)) || !TsResolveLegacyReceipt(key) || !TsSepOrdersClear368()) return false;
   // Legacy bookkeeping remains intact for existing reference-size/entry gates.
   if(GlobalVariableGet(key+"phase")!=1 && !TsCycleStart(key)) return false;
   return TsBasketRenew(key,lease);
  }
#endif
