//46 Optional read-only ENTRY vetoes for isolated tester experiments. Never exits or sizes.
#ifndef TSMC_RESEARCH46_MQH
#define TSMC_RESEARCH46_MQH
int g_researchTyp46=-1,g_researchKind46=-1,g_researchLayer46=-1;
string g_researchBlockSig46="";
void TsResearchScope46(const int typ,const int kind,const int layer)
  {g_researchTyp46=typ;g_researchKind46=kind;g_researchLayer46=layer;}
void TsResearchClear46()
  {g_researchTyp46=-1;g_researchKind46=-1;g_researchLayer46=-1;}
int TsResearchCount46()
  {return (int)InpTestA_NoOverlap46+(int)InpTestB_Hours46+(int)InpTestC_RR46+(int)InpTestD_MajorScob46;}
// Exact geometry at CURRENT executable quote: BUY ask, SELL bid; no fees in geometric RR.
bool TsResearchRR46(const bool buy,const double bid,const double ask,const double sl,const double tp,double &rr)
  {
   rr=-1.0;
   if(!MathIsValidNumber(bid)||!MathIsValidNumber(ask)||!MathIsValidNumber(sl)||!MathIsValidNumber(tp)
      ||bid<=0.0||ask<bid||sl<=0.0||tp<=0.0) return false;
   double entry=buy?ask:bid;
   double risk=buy?entry-sl:sl-entry;
   double reward=buy?tp-entry:entry-tp;
   if(risk<=0.0||reward<=0.0) return false;
   rr=reward/risk;return MathIsValidNumber(rr);
  }
// Pure policy is unit-tested separately from the platform snapshot reader.
string TsResearchWhy46(const bool A,const bool B,const bool C,const bool D,
                       const bool snapshotOK,const int owned,const int hour,
                       const int typ,const int kind,const int layer,const bool validRR,const double rr)
  {
   if(!A&&!B&&!C&&!D) return "ALLOW";
   if(A&&(!snapshotOK||owned<0)) return "A_POSITION_SNAPSHOT_UNAVAILABLE";
   if(A&&owned>0) return "A_OWNED_POSITION_ALREADY_OPEN";
   if(B&&(hour<0||hour>23)) return "B_SERVER_CLOCK_UNAVAILABLE";
   if(B&&(hour==22||hour==23)) return "B_SERVER_HOUR_22_23";
   if(C&&(!validRR||!MathIsValidNumber(rr)||rr<3.0||rr>=5.0)) return "C_RR_NOT_3_TO_LT5";
   if(D&&!(typ==6&&kind==1&&layer==0)) return "D_NOT_ENTRY_MAJOR_SCOB";
   return "ALLOW";
  }
// Caller holds the existing account/magic lease at WIRE; no new persistence/locks.
bool TsResearchOwned46(int &owned)
  {
   owned=0;int total=PositionsTotal();
   for(int i=0;i<total;i++)
     {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0) return false; // selection race: block this attempt, never guess flat
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC)!=(long)(InpMagic+11)) continue;
      owned++;
     }
   return PositionsTotal()==total;
  }
bool TsResearchPermit46(const bool buy,const int typ,const int kind,const int layer,
                        const double sl,const double tp,const string stage)
  {
   if(typ==6 && kind==1) return true; // 102 no optional research veto for entry-TF SCOBs; other routes unchanged
   if(TsResearchCount46()==0) return true; // default OFF: no reads/logs or behavior changes
   int owned=0,hour=-1;bool snapshotOK=true,validRR=false;double rr=-1.0;
   if(InpTestA_NoOverlap46) snapshotOK=TsResearchOwned46(owned);
   datetime server=TimeCurrent();MqlDateTime dt;
   if(InpTestB_Hours46&&server>0&&TimeToStruct(server,dt)) hour=dt.hour;
   if(InpTestC_RR46)
     {MqlTick q;if(SymbolInfoTick(_Symbol,q)) validRR=TsResearchRR46(buy,q.bid,q.ask,sl,tp,rr);}
   string why=TsResearchWhy46(InpTestA_NoOverlap46,InpTestB_Hours46,InpTestC_RR46,InpTestD_MajorScob46,
                            snapshotOK,owned,hour,typ,kind,layer,validRR,rr);
   bool allow=why=="ALLOW";
   // Every physical send is logged; rejected candidates throttled per minute + identity/reason.
   string sig=StringFormat("%s:%d:%d:%d:%d:%I64d",why,(int)buy,typ,kind,layer,(long)(server/60));
   if(TsLogAllowed(1)&&(stage=="WIRE_SEND"||(!allow&&sig!=g_researchBlockSig46)))
      PrintFormat("TrueSMC TEST46 | stage=%s allow=%d reason=%s A=%d B=%d C=%d D=%d dir=%d typ=%d kind=%d layer=%d owned=%d snapshotOK=%d serverHour=%d rr=%.8f sl=%.8f tp=%.8f sym=%s scope=SAME_SYMBOL_BASEMAGIC_PLUS11 noExit=1 noResize=1",
         stage,(int)allow,why,(int)InpTestA_NoOverlap46,(int)InpTestB_Hours46,(int)InpTestC_RR46,(int)InpTestD_MajorScob46,
         buy?1:-1,typ,kind,layer,owned,(int)snapshotOK,hour,rr,sl,tp,_Symbol);
   if(!allow) g_researchBlockSig46=sig;
   return allow;
  }
bool TsResearchInit46()
  {
   int count=TsResearchCount46();TsResearchClear46();g_researchBlockSig46="";
   if(count>1) {Print("TrueSMC TEST46_CONFIG_ERROR | isolated phase: enable ONE experiment only");return false;}
   if(count>0&&(!MQLInfoInteger(MQL_TESTER)||InpCycleOnly37))
     {Print("TrueSMC TEST46_CONFIG_ERROR | experimental filters require STRATEGY_TESTER and requested cycle mode OFF");return false;}
   PrintFormat("TrueSMC TEST46_CFG | A=%d B=%d C=%d D=%d isolated=1 testerOnlyWhenEnabled=1 positionScope=SAME_SYMBOL_BASEMAGIC_PLUS11 hours=SERVER_22_23 RR=EXECUTABLE_GEOMETRIC_3_TO_LT5 majorScob=typ6_kind1_layer0 manualUntouched=1 exitsRiskDrawings=UNCHANGED45",
      (int)InpTestA_NoOverlap46,(int)InpTestB_Hours46,(int)InpTestC_RR46,(int)InpTestD_MajorScob46);
   return true;
  }
#endif
