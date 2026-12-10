//74 Cooperative LIVE history replay. Tester remains synchronous/deterministic.
#ifndef TSMC_LOAD74_MQH
#define TSMC_LOAD74_MQH
bool g_ts74Queued=false,g_ts74Dirty=false;
ulong g_ts74Started=0;
int g_ts74Bars=0;
void Ts74Begin() {g_ts74Started=GetMicrosecondCount();g_ts74Bars=0;}
bool Ts74Yield()
  {
   if(MQLInfoInteger(MQL_TESTER)) return false;
   g_ts74Bars++;
   return g_ts74Bars>=256 || GetMicrosecondCount()-g_ts74Started>=16000;
  }
void Ts74Request(const string token)
  {
   if(MQLInfoInteger(MQL_TESTER) || g_ts74Queued || IsStopped()) return;
   g_ts74Queued=EventChartCustom(ChartID(),74,0,0.0,token);
  }
#endif
