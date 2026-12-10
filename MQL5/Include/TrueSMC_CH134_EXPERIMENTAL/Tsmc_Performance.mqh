// 14.294: included BEFORE engine headers. Logging gates never evaluate suppressed arguments.
#ifndef TSMC_PERFORMANCE_MQH
#define TSMC_PERFORMANCE_MQH
input group "۰) گزارش فنی و تستر"
input datetime InpDebugFrom=0;          // شروع دیباگ رسم؛ زمان سرور؛ صفر خاموش؛ برای ثبت کامل LogLevel=2 و VisualDetails=true
input int  InpLogLevel=1;               // 0=خطای مهم، 1=عملیاتی کم‌حجم، 2=عیب‌یابی، 3=پژوهشی
const bool InpResearch=false;           // آزمایشگاه‌های مجازی XL/XLO/TLX/PTH؛ پیش‌فرض خاموش، مستقل از معامله واقعی
input bool InpTesterVisualDetails=false;// رسم جزئیات و پنل در تستر؛ کندل و معاملات خود تستر مستقل‌اند
const int  InpTesterTimerSeconds=60;    // فقط تستر غیرتصویری؛ کنترل‌های معاملاتی روی هر تیک همچنان فعال‌اند
long g_perfSuppressed=0,g_perfBlocked=0,g_perfFeeReads=0,g_perfFeeHits=0,g_perfPolicyScans=0;
datetime g_perfSiteAt[512];
bool TsLogAllowed(const int level,const int site=-1)
  {
   bool allowed=level<=InpLogLevel && (level<3 || InpResearch);
   if(allowed && level==0 && site>=0 && site<512)
     {
      datetime now=TimeCurrent();
      if(g_perfSiteAt[site]>0 && now>=g_perfSiteAt[site] && now-g_perfSiteAt[site]<60) allowed=false;
      else g_perfSiteAt[site]=now;
     }
   if(!allowed) g_perfSuppressed++;
   return allowed;
  }
bool TsResearchOn() { return InpResearch; }
bool TsTesterUi()
  {
   return !MQLInfoInteger(MQL_TESTER) || (MQLInfoInteger(MQL_VISUAL_MODE) && InpTesterVisualDetails);
  }
int TsTimerSeconds()
  {
   if(!MQLInfoInteger(MQL_TESTER)) return 1; //317 tester timer is UI/profiling-only in BOTH modes
   return (int)MathMax(1,MathMin(60,InpTesterTimerSeconds));
  }
void TsPerfConfig()
  {
   if(InpLogLevel>=1) PrintFormat("TrueSMC PERF_CFG | version=14.341 logLevel=%d research=%d testerUI=%d timerSeconds=%d | sym=%s",InpLogLevel,(int)InpResearch,(int)TsTesterUi(),TsTimerSeconds(),_Symbol);
  }
void TsPerfSummary(const bool isFinal=false)
  {
   static long day=-1;long current=(long)TimeCurrent()/86400;
   if(!isFinal && current==day) return;
   day=current;
   if(InpLogLevel>=1)
      PrintFormat("TrueSMC PERF | final=%d suppressed=%I64d lossBlocks=%I64d feeReads=%I64d feeCacheHits=%I64d policyScans=%I64d | sym=%s",(int)isFinal,g_perfSuppressed,g_perfBlocked,g_perfFeeReads,g_perfFeeHits,g_perfPolicyScans,_Symbol);
  }
#endif
