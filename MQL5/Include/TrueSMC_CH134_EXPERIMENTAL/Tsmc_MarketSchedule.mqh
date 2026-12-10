// 14.300 PC-local weekend clock and calendar-holiday + REPORTED session mitigation.
// A national holiday is NOT proof of broker closure or exact early-close hours.
#ifndef TSMC_MARKET_SCHEDULE_MQH
#define TSMC_MARKET_SCHEDULE_MQH
#define TSMC_SCHEDULE_BUILD "14.377"
datetime TsWeekendClock()
  {
   if(!InpWeekendLocalClock) return TimeCurrent();
   if(MQLInfoInteger(MQL_TESTER)) return TimeCurrent()+InpTesterLocalOffsetMinutes*60;
   return TimeLocal();
  }
struct TsHolidayCache { string symbol; datetime refreshed; int count; bool valid; datetime days[128]; };
TsHolidayCache g_tsHolidays[];
bool TsHolidayContains(const int index,const datetime day)
  {
   for(int j=0;j<g_tsHolidays[index].count;j++) if(g_tsHolidays[index].days[j]==day) return true;
   return false;
  }
datetime TsServerDay(const datetime time) { return (datetime)((long)time/86400*86400); }
void TsHolidayAdd(const int index,const datetime day)
  {
   if(!TsHolidayContains(index,day) && g_tsHolidays[index].count<128)
      g_tsHolidays[index].days[g_tsHolidays[index].count++]=day;
  }
bool TsHolidayLoad(const int index)
  {
   string symbol=g_tsHolidays[index].symbol;
   string base=SymbolInfoString(symbol,SYMBOL_CURRENCY_BASE),profit=SymbolInfoString(symbol,SYMBOL_CURRENCY_PROFIT);
   datetime now=TimeCurrent(),from=TsServerDay(now)-7*86400,to=TsServerDay(now)+8*86400;
   g_tsHolidays[index].count=0;g_tsHolidays[index].refreshed=now;
   // The tester cannot query the live economic calendar. An exported deterministic file
   // is necessary; never silently use today's 2026 calendar in a 2024 historical test.
   if(MQLInfoInteger(MQL_TESTER))
     {
      int file=FileOpen(InpHolidayFile,FILE_READ|FILE_CSV|FILE_ANSI|FILE_COMMON,';');
      if(file==INVALID_HANDLE) return false;
      bool coveredFrom=false,coveredTo=false,coveredProfit=false,coveredBase=false;
      bool needBase=(base!=profit && StringLen(base)==3 && base!="XAU" && base!="XAG");
      while(!FileIsEnding(file))
        {
         string currency=FileReadString(file),date=FileReadString(file);
         if(currency=="CURRENCY") {if(date==profit) coveredProfit=true;if(date==base) coveredBase=true;continue;}
         if(currency=="COVERAGE_FROM") {if(StringToTime(date)<=from) coveredFrom=true;continue;}
         if(currency=="COVERAGE_TO") {if(StringToTime(date)<to) {FileClose(file);return false;}coveredTo=true;continue;}
         if(currency!=base && currency!=profit) continue;
         datetime d=StringToTime(date);if(d>=from && d<=to) TsHolidayAdd(index,TsServerDay(d));
        }
      FileClose(file);return coveredFrom && coveredTo && coveredProfit && (!needBase || coveredBase); // export must include declared range; not a made-up holiday list
     }
   bool ok=(profit!="");
   for(int c=0;c<2;c++)
     {
      string currency=(c==0?profit:base);
      if(currency=="" || (c==1 && (base==profit || StringLen(base)!=3 || base=="XAU" || base=="XAG"))) continue;
      MqlCalendarValue values[];
      ResetLastError();int n=CalendarValueHistory(values,from,to,NULL,currency);
      if(n<0) {ok=false;continue;}
      for(int j=0;j<n;j++)
        {
         MqlCalendarEvent event;
         if(!CalendarEventById(values[j].event_id,event)) {ok=false;continue;}
         if(event.type==CALENDAR_TYPE_HOLIDAY) TsHolidayAdd(index,TsServerDay(values[j].time));
        }
     }
   return ok;
  }
int TsHolidayIndex(const string symbol)
  {
   int k=-1;
   for(int i=0;i<ArraySize(g_tsHolidays);i++) if(g_tsHolidays[i].symbol==symbol) {k=i;break;}
   if(k<0)
     {
      k=ArraySize(g_tsHolidays);if(ArrayResize(g_tsHolidays,k+1)!=k+1) return -1;
      g_tsHolidays[k].symbol=symbol;g_tsHolidays[k].refreshed=0;g_tsHolidays[k].count=0;g_tsHolidays[k].valid=false;
     }
   datetime now=TimeCurrent();
   if(g_tsHolidays[k].refreshed==0 || now<g_tsHolidays[k].refreshed || now-g_tsHolidays[k].refreshed>=3600)
     {
      g_tsHolidays[k].valid=TsHolidayLoad(k);
      static datetime warned=0;
      if(!g_tsHolidays[k].valid && (warned==0 || now<warned || now-warned>=86400))
        {warned=now;if(TsLogAllowed(0,366)) PrintFormat("TrueSMC HOLIDAY_DATA_UNAVAILABLE | sym=%s tester=%d file=%s holidayProtection=UNAVAILABLE doNotAssumeNoHoliday=1",symbol,(int)MQLInfoInteger(MQL_TESTER),InpHolidayFile);}

     }
   return k;
  }
datetime TsLastReportedSessionEnd(const string symbol,const datetime day)
  {
   MqlDateTime tm;TimeToStruct(day,tm);long last=-1;
   for(int i=0;i<32;i++)
     {
      datetime a,b;if(!SymbolInfoSessionTrade(symbol,(ENUM_DAY_OF_WEEK)tm.day_of_week,i,a,b)) break;
      long f=(long)a%86400,t=(long)b%86400;if(t<=f) t+=86400;
      if(t>last) last=t;
     }
   return last<0?(datetime)0:(datetime)((long)day+last);
  }
// 14.302 user-approved earlier deadline: local Friday hour OR reported Friday
// final session minus 30 minutes, whichever occurs first. Session times are SERVER.
// Not a historical/exceptional broker-calendar feed; no exact fill-time guarantee.
struct TsFridaySessionCache
  {
   string symbol;datetime day,refreshed,end,reported,unavailable;
  };
TsFridaySessionCache g_tsFridaySessions[];
bool TsFridaySessionWindow(const string symbol)
  {
   if(!InpFriTimedSchedule) return false;
   datetime now=TimeCurrent();MqlDateTime tm;TimeToStruct(now,tm);
   // Consider Thursday too, for a short Friday session ending just after midnight.
   if(tm.day_of_week!=4 && tm.day_of_week!=5 && tm.day_of_week!=6) return false;
   datetime friday=(datetime)((long)TsServerDay(now)+(5-tm.day_of_week)*86400);
   datetime localRelease=(datetime)((long)friday+86400+InpSatResumeHour*3600);
   if(TsWeekendClock()>=localRelease) return false; // keep user-approved Saturday LOCAL release
   int k=-1;
   for(int i=0;i<ArraySize(g_tsFridaySessions);i++) if(g_tsFridaySessions[i].symbol==symbol) {k=i;break;}
   if(k<0)
     {
      k=ArraySize(g_tsFridaySessions);if(ArrayResize(g_tsFridaySessions,k+1)!=k+1) return false;
      g_tsFridaySessions[k].symbol=symbol;g_tsFridaySessions[k].day=0;g_tsFridaySessions[k].refreshed=0;
      g_tsFridaySessions[k].end=0;g_tsFridaySessions[k].reported=0;g_tsFridaySessions[k].unavailable=0;
     }
   if(g_tsFridaySessions[k].day!=friday || g_tsFridaySessions[k].refreshed==0
      || now<g_tsFridaySessions[k].refreshed || now-g_tsFridaySessions[k].refreshed>=3600)
     {
      g_tsFridaySessions[k].day=friday;g_tsFridaySessions[k].refreshed=now;
      g_tsFridaySessions[k].end=TsLastReportedSessionEnd(symbol,friday);
     }
   datetime end=g_tsFridaySessions[k].end;
   if(end==0)
     {
      if(tm.day_of_week==5 && g_tsFridaySessions[k].unavailable!=friday)
        {
         g_tsFridaySessions[k].unavailable=friday;
         if(TsLogAllowed(0,378)) PrintFormat("TrueSMC FRIDAY_SESSION_UNAVAILABLE | sym=%s localDeadlineStillActive=1 exactPrecloseProtection=UNAVAILABLE",symbol);
        }
      return false; // never fabricate a broker close time; local deadline remains in caller
     }
   datetime deadline=(datetime)((long)end-30*60);
   if(now<deadline) return false;
   if(g_tsFridaySessions[k].reported!=friday)
     {
      g_tsFridaySessions[k].reported=friday;
      if(TsLogAllowed(1,379)) PrintFormat("TrueSMC FRIDAY_SESSION_WINDOW | sym=%s deadlineServer=%I64d reportedSessionEnd=%I64d leadMinutes=30 releaseLocal=%I64d policy=EARLIER_OF_LOCAL_OR_REPORTED_SESSION BROKER_EXCEPTIONAL_CLOSE_NOT_VERIFIED=1",symbol,(long)deadline,(long)end,(long)localRelease);
     }
   return true; // retain authorization past last session quote; retry on tick/timer while window active
  }

bool TsHolidayCloseWindow(const string symbol)
  {
   if(!InpHolidayGuard) return false;
   int k=TsHolidayIndex(symbol);if(k<0 || !g_tsHolidays[k].valid) return false;
   datetime now=TimeCurrent(),today=TsServerDay(now);
   for(int j=0;j<g_tsHolidays[k].count;j++)
     {
      datetime holiday=g_tsHolidays[k].days[j];if(holiday<today-86400 || holiday>today+7*86400) continue;
      datetime until=holiday+86400;
      while(TsHolidayContains(k,until)) until+=86400;
      bool foundSession=false;
      for(int back=1;back<=7;back++)
        {
         datetime day=holiday-back*86400;if(TsHolidayContains(k,day)) continue;
         datetime close=TsLastReportedSessionEnd(symbol,day);
         if(close==0 || close>holiday) continue;
         foundSession=true;
         datetime deadline=close-InpHolidayLeadMinutes*60;
         if(now>=deadline && now<until)
           {
            static datetime reported=0;
            if(reported==0 || now<reported || now-reported>=3600)
              {reported=now;if(TsLogAllowed(1,367)) PrintFormat("TrueSMC HOLIDAY_WINDOW | sym=%s deadlineServer=%I64d reportedSessionEnd=%I64d blockUntilServer=%I64d leadMinutes=%d source=CALENDAR_PLUS_REPORTED_WEEKLY_SESSION BROKER_EARLY_CLOSE_NOT_VERIFIED=1",symbol,(long)deadline,(long)close,(long)until,InpHolidayLeadMinutes);}
            return true;
           }
         break; // latest reported trading day before this holiday
        }
      if(!foundSession && TsLogAllowed(0,376)) PrintFormat("TrueSMC HOLIDAY_SESSION_UNAVAILABLE | sym=%s no verified close time; cannot schedule exact preholiday exit",symbol);
     }
   return false;
  }
#endif
