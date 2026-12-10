//67 Observer ONLY. No order/position/permission/finance/persistence writes.
#ifndef TSMC_RESEARCH67_MQH
#define TSMC_RESEARCH67_MQH
#define TSMC_RESEARCH67 1
input bool InpR67Log=false; // Research67 CSV; local Strategy Tester ONLY; false=control
int g_r67File=INVALID_HANDLE,g_r67TF=0;
long g_r67Seq=0;datetime g_r67Start=0;
string g_r67Name="";
int g_r67OwnerTF[],g_r67OwnerLayer[];
string g_r67Seen[512];int g_r67SeenNext=0;
bool TsR67Ready(const ENUM_TIMEFRAMES tf) {return g_r67File!=INVALID_HANDLE && PeriodSeconds(tf)==g_r67TF;}
string TsR67Num(const double x)
  {return MathIsValidNumber(x) && MathAbs(x)<1e100?DoubleToString(x,10):"";}
string TsR67Text(string s)
  {StringReplace(s,",",";");StringReplace(s,"\r"," ");StringReplace(s,"\n"," ");StringReplace(s,"\"","'");return s;}
// CSV values v0..v5 are record-specific; meanings in SCHEMA67.md.
void TsR67Row(const string record,const int tfSec,const int layer,const int dir,const datetime anchor,
              const int source,const string event,const string role,const int index=-1,const datetime barOpen=0,
              const double v0=0,const double v1=0,const double v2=0,const double v3=0,const double v4=0,const double v5=0,const string text="")
  {
   if(g_r67File==INVALID_HANDLE || tfSec!=g_r67TF || (anchor>0 && anchor<g_r67Start)) return;
   uint wrote=FileWrite(g_r67File,"R67.1",g_r67Seq+1,(long)TimeCurrent(),record,tfSec,layer,dir,(long)anchor,source,TsR67Text(event),TsR67Text(role),index,(long)barOpen,
                        TsR67Num(v0),TsR67Num(v1),TsR67Num(v2),TsR67Num(v3),TsR67Num(v4),TsR67Num(v5),TsR67Text(text));
   if(wrote>0) {g_r67Seq++;return;}
   PrintFormat("TrueSMC R67_WRITE_FAIL | file=%s rows=%I64d trading=UNCHANGED_RESEARCH_INCOMPLETE",g_r67Name,g_r67Seq);
   FileClose(g_r67File);g_r67File=INVALID_HANDLE; // fail OPEN for trading; fail CLOSED for research claims
  }
void TsR67Flush() {if(g_r67File!=INVALID_HANDLE) FileFlush(g_r67File);}
// Context registry is separate observer memory, never a native source/context mutation.
void TsR67Owner(const int context,const ENUM_TIMEFRAMES tf,const int layer)
  {
   if(!TsR67Ready(tf) || context<0 || context>=512) return;
   int n=ArraySize(g_r67OwnerTF);
   if(context>=n)
     {
      if(ArrayResize(g_r67OwnerTF,context+1)!=context+1 || ArrayResize(g_r67OwnerLayer,context+1)!=context+1) return;
      for(int k=n;k<=context;k++) {g_r67OwnerTF[k]=0;g_r67OwnerLayer[k]=-1;}
     }
   g_r67OwnerTF[context]=PeriodSeconds(tf);g_r67OwnerLayer[context]=layer;
  }
void TsR67Policy(const string record,const int context,const int dir,const datetime at,const string key,
                 const string why,const double top=0,const double bot=0,const double level=0,const datetime born=0)
  {
   if(g_r67File==INVALID_HANDLE || context<0 || context>=ArraySize(g_r67OwnerTF) || g_r67OwnerTF[context]!=g_r67TF) return;
   TsR67Row(record,g_r67TF,g_r67OwnerLayer[context],dir,at,-1,key,why,context,born,top,bot,level,0,0,0,"source_key_plus_context_is_identity");
  }
bool TsR67First(const string key)
  {
   if(g_r67File==INVALID_HANDLE) return false;
   for(int k=0;k<512;k++) if(g_r67Seen[k]==key) return false;
   g_r67Seen[g_r67SeenNext]=key;g_r67SeenNext=(g_r67SeenNext+1)%512;return true;
  }
void TsR67Attempt(const int layer,const int dir,const datetime confirmed,const int source,const string event,const string nativeEvent,
                  const double bid,const double ask,const double sl,const double target,const bool ok,const int id,const string stage)
  {
   if(g_r67File==INVALID_HANDLE || !TsR67First(event+"|"+stage+"|"+(ok?"1":"0"))) return;
   TsR67Row("ATTEMPT",g_r67TF,layer,dir,confirmed,source,event,stage,-1,0,bid,ask,sl,target,(int)ok,id,nativeEvent);
   if(ok) TsR67Flush();
  }
void TsR67Init(const ENUM_TIMEFRAMES tf)
  {
   g_r67TF=PeriodSeconds(tf);g_r67Start=TimeCurrent();g_r67Seq=0;g_r67SeenNext=0;
   ArrayResize(g_r67OwnerTF,0);ArrayResize(g_r67OwnerLayer,0);
   for(int k=0;k<512;k++) g_r67Seen[k]="";
   if(!InpR67Log) {Print("TrueSMC R67_OFF | observer=OFF control=1");return;}
   if(!MQLInfoInteger(MQL_TESTER)) {Print("TrueSMC R67_DISABLED | reason=TESTER_ONLY no_research_file=1");return;}
   if(MQLInfoInteger(MQL_OPTIMIZATION)) {Print("TrueSMC R67_DISABLED | reason=NO_OPTIMIZATION single_local_test_required=1");return;}
   string sym=_Symbol;StringReplace(sym,"/","_");StringReplace(sym,"\\","_");StringReplace(sym,":","_");
   g_r67Name=StringFormat("TrueSMC_R67_%s_%d_%I64d_%I64d_%I64d.csv",sym,g_r67TF,(long)TimeLocal(),(long)ChartID(),(long)GetMicrosecondCount());
   if(FileIsExist(g_r67Name,FILE_COMMON)) {Print("TrueSMC R67_OPEN_FAIL | reason=NAME_COLLISION trading=UNCHANGED");return;}
   g_r67File=FileOpen(g_r67Name,FILE_WRITE|FILE_CSV|FILE_ANSI|FILE_COMMON,',',CP_UTF8);
   if(g_r67File==INVALID_HANDLE) {PrintFormat("TrueSMC R67_OPEN_FAIL | file=%s trading=UNCHANGED",g_r67Name);return;}
   uint header=FileWrite(g_r67File,"schema","seq","observed_epoch","record","tf_seconds","layer","dir","anchor_close","source_id","event","role","bar_index","bar_open","v0","v1","v2","v3","v4","v5","text");
   if(header==0) {FileClose(g_r67File);g_r67File=INVALID_HANDLE;Print("TrueSMC R67_HEADER_FAIL | trading=UNCHANGED");return;}
   TsR67Row("START",g_r67TF,-1,0,g_r67Start,-1,"","research67_native75",-1,0,0,0,0,0,0,0,_Symbol);
   TsR67Flush();
   PrintFormat("TrueSMC R67_READY | file=%s\\Files\\%s tfSec=%d schema=R67.1 source_logic=75_CAUSAL_DRAW_INDEX_SAFETY observer_only=1",TerminalInfoString(TERMINAL_COMMONDATA_PATH),g_r67Name,g_r67TF);
  }
void TsR67Close(const int reason)
  {
   if(g_r67File==INVALID_HANDLE) return;
   TsR67Row("END",g_r67TF,-1,0,TimeCurrent(),-1,"","deinit",-1,0,reason,(double)(g_r67Seq+1),0,0,0,0,"v1_is_total_rows_including_END");
   if(g_r67File==INVALID_HANDLE) return;
   TsR67Flush();FileClose(g_r67File);g_r67File=INVALID_HANDLE;
   PrintFormat("TrueSMC R67_CLOSED | file=%s rows=%I64d reason=%d",g_r67Name,g_r67Seq,reason);
  }
#endif
