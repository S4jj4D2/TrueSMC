//346 Legacy broker receipts ONLY. Never creates, retries, modifies or cancels a trade.
// Existing outstanding accepted orders can still fill at the broker after upgrade.
#ifndef TSMC_LEGACY_RECEIPTS346_MQH
#define TSMC_LEGACY_RECEIPTS346_MQH
bool TsLegacyApply(const string key,const string symbol,const double initial,const double filled,const double priceVolume);
string TsLegacyLoadSymbol(const string key)
  {
   int n=(int)GlobalVariableGet(key+"hxSL");if(n<=0 || n>64) return "";
   string s="";for(int i=0;i<n;i++) s+=ShortToString((ushort)GlobalVariableGet(key+"hxS"+IntegerToString(i)));
   return s;
  }

string TsLegacyComment(const string key)
  {return StringFormat(GlobalVariableGet(key+"hxReqBuild")==324?"RX324.%I64d.%I64d":(GlobalVariableGet(key+"hxReqBuild")==321?"RX321.%I64d.%I64d":(GlobalVariableGet(key+"hxReqBuild")==318?"RX318.%I64d.%I64d":(GlobalVariableGet(key+"hxReqBuild")==317?"RX317.%I64d.%I64d":(GlobalVariableGet(key+"hxReqBuild")==316?"HX316.%I64d.%I64d":"HX315.%I64d.%I64d")))),(long)GlobalVariableGet(key+"start"),(long)GlobalVariableGet(key+"hxSeq"));}

bool TsReviewNormalReceipt(const string key)
  {
   // Preserve an unresolved314 request on live migration; removing an exposure cap
   // does NOT authorize duplicating a possibly accepted old broker order.
   if(GlobalVariableGet(key+"EG.unknown")!=0)
     {if(TsLogAllowed(0,401)) Print("TrueSMC LEGACY_ENTRY_REVIEW | unresolved prior314 order; reconcile with broker before clearing EG.unknown");return false;}
   if(GlobalVariableGet(key+"enPending")==0) return true;
   ulong order=TsCycleLoadTicket(key,"enOrder"),deal=TsCycleLoadTicket(key,"enDeal");
   if(order==0 && deal>0 && HistoryDealSelect(deal)) order=(ulong)HistoryDealGetInteger(deal,DEAL_ORDER);
   if(order>0 && !OrderSelect(order) && HistoryOrderSelect(order) && HistoryOrderGetInteger(order,ORDER_MAGIC)==(long)(InpMagic+11))
     {
      long state=HistoryOrderGetInteger(order,ORDER_STATE);
      if(state==ORDER_STATE_FILLED || state==ORDER_STATE_CANCELED || state==ORDER_STATE_REJECTED || state==ORDER_STATE_EXPIRED)
        {
         double initial=HistoryOrderGetDouble(order,ORDER_VOLUME_INITIAL),remaining=HistoryOrderGetDouble(order,ORDER_VOLUME_CURRENT),filled=0;
         string symbol=HistoryOrderGetString(order,ORDER_SYMBOL);long type=HistoryOrderGetInteger(order,ORDER_TYPE);
         bool valid=MathIsValidNumber(initial) && MathIsValidNumber(remaining) && initial>0 && remaining>=0 && remaining<=initial && (type==ORDER_TYPE_BUY || type==ORDER_TYPE_SELL);
         if(valid && HistorySelect((datetime)GlobalVariableGet(key+"start"),TimeCurrent()))
           {
            for(int i=0;i<HistoryDealsTotal();i++)
              {
               ulong d=HistoryDealGetTicket(i);if(d==0) {valid=false;break;}
               if((ulong)HistoryDealGetInteger(d,DEAL_ORDER)!=order) continue;
               if(HistoryDealGetInteger(d,DEAL_MAGIC)!=(long)(InpMagic+11) || HistoryDealGetString(d,DEAL_SYMBOL)!=symbol || HistoryDealGetInteger(d,DEAL_ENTRY)!=DEAL_ENTRY_IN || HistoryDealGetInteger(d,DEAL_TYPE)!=(type==ORDER_TYPE_BUY?DEAL_TYPE_BUY:DEAL_TYPE_SELL)) {valid=false;break;}
               filled+=HistoryDealGetDouble(d,DEAL_VOLUME);
              }
            double step=SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP);
            if(valid && step>0 && MathIsValidNumber(filled) && MathAbs(filled-(initial-remaining))<=step*0.01 && (state!=ORDER_STATE_FILLED || MathAbs(filled-initial)<=step*0.01))
              {if(GlobalVariableSet(key+"enPending",0)==0) return false;
               TsPolicyChanged();GlobalVariablesFlush();return true;}
           }
        }
     }
   if(TsLogAllowed(0,401)) Print("TrueSMC AUTO_ENTRY_REVIEW | reserved/uncertain prior entry; wait for terminal broker order+all deals; missing order/deal id requires broker reconciliation, never blind retry");
   return false;
  }

bool TsResolveLegacyReceipt(const string key)
  {
   if(GlobalVariableGet(key+"hxReq")==0) return true;
   string symbol=TsLegacyLoadSymbol(key),comment=TsLegacyComment(key);if(symbol=="") return false;
   ulong order=TsCycleLoadTicket(key,"hxOrder"),deal=TsCycleLoadTicket(key,"hxDeal");
   if(!HistorySelect((datetime)GlobalVariableGet(key+"start"),TimeCurrent())) return false;
   if(order==0 && deal>0 && HistoryDealSelect(deal)) order=(ulong)HistoryDealGetInteger(deal,DEAL_ORDER);
   if(order==0)
     {
      if(!HistorySelect((datetime)GlobalVariableGet(key+"start"),TimeCurrent())) return false;
      for(int i=HistoryOrdersTotal()-1;i>=0;i--)
        {
         ulong t=HistoryOrderGetTicket(i);if(t==0) return false;
         if(HistoryOrderGetInteger(t,ORDER_MAGIC)==(long)(InpMagic+11) && HistoryOrderGetString(t,ORDER_SYMBOL)==symbol && HistoryOrderGetString(t,ORDER_COMMENT)==comment) {order=t;break;}
        }
     }
   if(order==0) return false;
   TsCycleStoreTicket(key,"hxOrder",order);
   if(OrderSelect(order)) return false; // PLACED/PARTIAL order still active: do NOT duplicate.
   if(!HistoryOrderSelect(order)) return false;
   long state=HistoryOrderGetInteger(order,ORDER_STATE);
   if(state!=ORDER_STATE_FILLED && state!=ORDER_STATE_CANCELED && state!=ORDER_STATE_REJECTED && state!=ORDER_STATE_EXPIRED) return false;
   if(HistoryOrderGetInteger(order,ORDER_MAGIC)!=(long)(InpMagic+11) || HistoryOrderGetString(order,ORDER_SYMBOL)!=symbol || HistoryOrderGetString(order,ORDER_COMMENT)!=comment) return false;
   long expectedType=GlobalVariableGet(key+"hxBuy")==1?ORDER_TYPE_BUY:ORDER_TYPE_SELL;
   if(HistoryOrderGetInteger(order,ORDER_TYPE)!=expectedType) return false;
   double initial=HistoryOrderGetDouble(order,ORDER_VOLUME_INITIAL),remaining=HistoryOrderGetDouble(order,ORDER_VOLUME_CURRENT);
   if(!MathIsValidNumber(initial) || !MathIsValidNumber(remaining) || initial<=0 || remaining<0 || remaining>initial) return false;
   double expected=initial-remaining,filled=0,priceVolume=0;
   if(!HistorySelect((datetime)GlobalVariableGet(key+"start"),TimeCurrent())) return false;
   for(int i=0;i<HistoryDealsTotal();i++)
     {
      ulong d=HistoryDealGetTicket(i);if(d==0) return false;
      if((ulong)HistoryDealGetInteger(d,DEAL_ORDER)!=order) continue;
      if(HistoryDealGetInteger(d,DEAL_MAGIC)!=(long)(InpMagic+11) || HistoryDealGetString(d,DEAL_SYMBOL)!=symbol || HistoryDealGetInteger(d,DEAL_ENTRY)!=DEAL_ENTRY_IN) return false;
      long type=HistoryDealGetInteger(d,DEAL_TYPE);
      if(type!=(expectedType==ORDER_TYPE_BUY?DEAL_TYPE_BUY:DEAL_TYPE_SELL)) return false;
      double dv=HistoryDealGetDouble(d,DEAL_VOLUME);
      filled+=dv;priceVolume+=dv*HistoryDealGetDouble(d,DEAL_PRICE);
     }
   double step=SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP);
   if(step<=0 || !MathIsValidNumber(filled) || MathAbs(filled-expected)>step*0.01 || (state==ORDER_STATE_FILLED && filled<initial-step*0.01)) return false;
   if(GlobalVariableGet(key+"hxReqBuild")==316)
     {
      int leg=(int)GlobalVariableGet(key+"hxLeg");if(leg<0 || leg>=(int)GlobalVariableGet(key+"hxPlanN")) return false;
      string lk=key+"hp"+IntegerToString(leg)+".";
      double before=GlobalVariableGet(key+"hxBefore"),requested=GlobalVariableGet(key+"hxRequested"),goal=GlobalVariableGet(lk+"goal"),applied=before+filled;
      if(!MathIsValidNumber(before) || before<0 || MathAbs(initial-requested)>step*0.01 || applied>goal+step*0.01 || GlobalVariableGet(lk+"done")>applied+step*0.01) return false;
      // Absolute application, not +=: crash after progress write / before req-clear
      // repeats the SAME assignment, never counts one broker fill twice.
      if(GlobalVariableSet(lk+"done",applied)==0) return false;
     }
   if((GlobalVariableGet(key+"hxReqBuild")==317 || GlobalVariableGet(key+"hxReqBuild")==318 || GlobalVariableGet(key+"hxReqBuild")==321 || GlobalVariableGet(key+"hxReqBuild")==324) && !TsLegacyApply(key,symbol,initial,filled,priceVolume)) return false;
   if(GlobalVariableSet(key+"hxReq",0)==0) return false;
   TsPolicyChanged();GlobalVariablesFlush();
   if(TsLogAllowed(1,402)) PrintFormat("TrueSMC HEDGE_RECONCILED | order=%I64u symbol=%s filled=%.8f remaining=%.8f state=%d",order,symbol,filled,remaining,(int)state);
   return true;
  }
bool TsLegacyDynamicApply(const string key,const string symbol,const double initial,const double filled,const double priceVolume)
  {
   int leg=(int)GlobalVariableGet(key+"hxLeg");
   if(GlobalVariableGet(key+"dsV")!=324 || GlobalVariableGet(key+"dsCycle")!=GlobalVariableGet(key+"start") || leg<0 || leg>=(int)GlobalVariableGet(key+"hxPlanN")) return false;
   string lk=key+"hp"+IntegerToString(leg)+".";double step=SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP);
   double before=GlobalVariableGet(key+"hxBefore"),want=GlobalVariableGet(key+"hxRequested"),per=GlobalVariableGet(key+"dsReqRisk"),spent0=GlobalVariableGet(key+"dsReqSpent"),lots0=GlobalVariableGet(key+"dsReqLots"),count0=GlobalVariableGet(key+"dsReqCount");
   int dir=GlobalVariableGet(key+"hxBuy")==1?1:-1;
   if(!MathIsValidNumber(GlobalVariableGet(lk+"dsNet")) || !MathIsValidNumber(GlobalVariableGet(key+"dsSpent")) || !MathIsValidNumber(GlobalVariableGet(key+"dsLots")) || !MathIsValidNumber(GlobalVariableGet(key+"dsCount")) || !MathIsValidNumber(GlobalVariableGet(key+"dsBudget")) || !MathIsValidNumber(GlobalVariableGet(key+"dsLotCap")) || (GlobalVariableGet(key+"hxBuy")!=0 && GlobalVariableGet(key+"hxBuy")!=1)) return false;
   if(symbol!=TsLegacyLoadSymbol(lk) || !MathIsValidNumber(step) || step<=0 || !MathIsValidNumber(filled) || filled<0 || filled>initial+step*.01 || !MathIsValidNumber(before) || !MathIsValidNumber(per) || per<=0 || !MathIsValidNumber(spent0) || spent0<0 || !MathIsValidNumber(lots0) || lots0<0 || !MathIsValidNumber(count0) || count0<0 || MathAbs(initial-want)>step*.01 || (filled>0 && (!MathIsValidNumber(priceVolume) || priceVolume<=0))) return false;
   double used=spent0+filled*per,lots=lots0+filled,count=count0+(filled>0?1:0),after=before+dir*filled,current=GlobalVariableGet(lk+"dsNet");
   if(!MathIsValidNumber(used) || !MathIsValidNumber(lots) || !MathIsValidNumber(after) || used>GlobalVariableGet(key+"dsBudget")+1e-6 || lots>GlobalVariableGet(key+"dsLotCap")+step*.01 || count>GlobalVariableGet(key+"dsMax") || GlobalVariableGet(key+"dsSpent")>used+1e-6 || GlobalVariableGet(key+"dsLots")>lots+step*.01 || GlobalVariableGet(key+"dsCount")>count || (MathAbs(current-before)>step*.01 && MathAbs(current-after)>step*.01)) return false;
   // All assignments are ABSOLUTE to permit replay after any prefix of writes.
   if(GlobalVariableSet(key+"dsSpent",used)==0 || GlobalVariableSet(key+"dsLots",lots)==0 || GlobalVariableSet(key+"dsCount",count)==0 || GlobalVariableSet(lk+"dsNet",after)==0) return false;
   if(filled>0 && (GlobalVariableSet(lk+"dsLastPrice",priceVolume/filled)==0 || GlobalVariableSet(lk+"dsLastDir",dir)==0 || GlobalVariableSet(lk+"dsLastAt",GlobalVariableGet(key+"dsReqAt"))==0)) return false;
   GlobalVariablesFlush();return true;
  }
bool TsLegacyApply(const string key,const string symbol,const double initial,const double filled,const double priceVolume)
  {
   if(GlobalVariableGet(key+"hxReqBuild")==324) return TsLegacyDynamicApply(key,symbol,initial,filled,priceVolume);
   int leg=(int)GlobalVariableGet(key+"hxLeg"),n=(int)GlobalVariableGet(key+"hxPlanN");if(leg<0 || leg>=n) return false;
   string lk=key+"hp"+IntegerToString(leg)+".";
   double step=SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP),base=GlobalVariableGet(lk+"rkBase"),before=GlobalVariableGet(key+"hxBefore"),requested=GlobalVariableGet(key+"hxRequested"),done=before+filled;
   if(symbol!=TsLegacyLoadSymbol(lk) || GlobalVariableGet(lk+"rkCycle")!=GlobalVariableGet(key+"start") || !MathIsValidNumber(step) || step<=0 || !MathIsValidNumber(base) || base<=0 || !MathIsValidNumber(before) || before<0 || !MathIsValidNumber(done) || MathAbs(initial-requested)>step*.01 || GlobalVariableGet(lk+"rkDone")>done+step*.01 || (filled>0 && (!MathIsValidNumber(priceVolume) || priceVolume<=0))) return false;
   int build=(int)GlobalVariableGet(key+"hxReqBuild");
   if(build==321)
     {
      double goal=GlobalVariableGet(lk+"riGoal");
      if(GlobalVariableGet(lk+"riPlan")!=321 || !MathIsValidNumber(goal) || goal<0 || done>goal+step*.01) return false;
     }
   else // Legacy317/318 receipt: retain its ORIGINAL cap/plan until positively reconciled.
     {
      if(done>3*base+step*.01) return false;
      if(build==318 && (GlobalVariableGet(lk+"riPlan")!=318 || done>GlobalVariableGet(lk+"riGoal")+step*.01)) return false;
     }
   if(filled>0 && GlobalVariableSet(lk+"rkLast",priceVolume/filled)==0) return false;
   if(GlobalVariableSet(lk+"rkDone",done)==0) return false;
   return true; // absolute application is idempotent after crash/restart
  }
#endif
