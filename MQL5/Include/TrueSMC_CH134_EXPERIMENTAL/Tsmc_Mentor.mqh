//+------------------------------------------------------------------+
//| Tsmc_Mentor.mqh — 14.74 حالت مربی + آزمایشگاه خروج (Exit Lab)       |
//|                                                                  |
//|  روش مربی (ویدئو، سند پروژه 102):                                    |
//|   ۱. فقط هم‌جهت ساختار ماژور M15 (mTrend)؛ خلاف جهت ورود نیست.       |
//|   ۲. چاک ماژور M1 بعد از ماشه (برخورد ناحیه/نقدینگی HTF) = ورود مادر.|
//|   ۳. SCOB تایم‌فریم ساختار (M15) = تأیید همان تایم‌فریم ناحیه.        |
//|   ۴. SCOB تایم‌فریم ورود (M1) در زمینه مادر = ورودهای پی‌درپی.       |
//|   ۵. ریسک ثابت؛ تارگت ساختاری؛ مادر و بقیه ورودها باید RR ≥ حداقل.   |
//|  آزمایشگاه خروج: هر نامزد (حتی ردشده/خلاف‌جهت) بدون استاپ ۲۴ ساعت    |
//|   ردیابی: زمان رسیدن به SL بهینه/استاندارد، تارگت، ۵۰٪ مسیر،         |
//|   برگشت به ورود بعد از ۵۰٪، ۱R/۲R/۳R و حرکت خالص در ۸ افق زمانی.     |
//+------------------------------------------------------------------+

#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_PoiEntryCore.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_ChOrigin357.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_TradeTelemetry367.mqh>
int g_chOrigin357=0; // synchronous source receipt, reset immediately after each candidate
long g_chSeen357[3],g_chBlocked357=0;
void ChObserve357(const int origin,const string route,const int kind,const int level,const long born)
  {
   int o=(origin>=0 && origin<=2)?origin:0; g_chSeen357[o]++;
   if(TsLogAllowed(2,370)) PrintFormat("TrueSMC CH_ORIGIN357_SOURCE | route=%s kind=%d level=%d born=%I64d origin=%d allowed=%d | sym=%s",route,kind,level,born,o,(int)ChOriginAllowed357(InpChOriginOnly,o),_Symbol);
  }
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_AdaptiveExit.mqh>
//366 g_pePermit is declared by the shared early-loaded entry core.
long g_peRouteBlocked=0;
#define MT_ND 8
#define MT_NT 13
int g_mtChk[8] = {5, 15, 30, 60, 120, 240, 480, 1440};

//--- دلیل رد/ثبت نامزد
// 0 ورود شد | 1 خلاف جهت یا بی‌جهت M15 | 2 تارگت ساختار ندارد | 3 ساختار مجاز نیست | 4 ریوارد کم | 5 هزینه نسبی SL | 6 بیرون پنجره لگ
// 7 سقف ورود لگ | 8 حجم کمتر از حداقل | 9 SL نزدیک‌تر از حداقل بروکر | 10 تکراری | 11 نوع خاموش | 12 ماشه M15 مسلح نیست | 13 حالت Manual
// 14 حالت مربی خاموش (فقط لاگ) | 15 ارسال ناموفق | 16 منبع نقدینگی | 17 SL سمت اشتباه
string MtWhy(const int w)
  {
   switch(w)
     {
      case 0:  return "OPEN";
      case 1:  return "not-aligned";
      case 2:  return "no-target";
      case 3:  return "level";
      case 4:  return "rr-low";
      case 5:  return "cost";
      case 6:  return "window";
      case 7:  return "leg-max";
      case 8:  return "lot-min";
      case 9:  return "stops-level";
      case 10: return "dup";
      case 11: return "type-off";
      case 12: return "not-armed";
      case 13: return "manual-mode";
      case 14: return "mentor-off";
      case 15: return "send-fail";
      case 16: return "liq-src";
      case 17: return "sl-side";
      case 18: return "wait-zone";   // 14.278 فقط وقتی هنوز هیچ لایه‌ی ساختاری (در هیچ تایم‌فریم/سطحی) تعریف نشده؛ قبلتر: امتیاز زمینه در ناحیه‌ی مرده بود
      case 19: return "gov-block";
      case 23: return "weekend";
      case 24: return "kids-cap";
      case 25: return "risk-cap";
      case 26: return "cost-high";
      case 27: return "hours";
      case 28: return "sl-small";
      case 29: return "obstacle";
      case 30: return "score-low";
      case 31: return "no-htf-reason";
      case 32: return "no-zone-or-sweep";
      case 33: return "no-htf-sweep";
      case 34: return "mother-dir-only";
      case 35: return "sl-big-m1";
      case 36: return "day-limit";
      case 37: return "sl-under-min";
      case 38: return "atr15-low";
      case 39: return "range-market";
      case 40: return "counter-momentum";
      case 41: return "mother-sl-big";
      case 42: return "pf-risk-cap";
      case 43: return "day-cap";
      case 46: return "vs-major-dir";
      case 47: return "kid-filter";
      case 48: return "range-sweep";
      case 49: return "cost>ATR";
      case 50: return "paper-filter";
      case 51: return "regime-ER";
      case 52: return "flip-scob-off";
      case 60: return "h1-counter";   // 14.277 زمینه H1 مخالف جهت ورود
      case 61: return "ctx-weak";     // حالت نرم 3 از این رد کیفیتی معاف است؛ حالت سخت/قدیمی حفظ شد
      case 63: return "adaptive-sl-too-wide";
      case 64: return "adaptive-data-invalid";
      case 65: return "opposite-engaged-zone";
      case 66: return "friction-to-stop";
      case 67: return "major-ch-exit-pending";
      case 68: return "no-loss-account-or-weekend";
      case 62: return "regime";       // 14.281 کیفیت رژیم: زمینه قوی ولی ER روزانه یا فاصله از SMA200 ساعته زیر آستانه (InpRqMode=1)
      case 53: return "open-cap";     // 14.281 سقف معاملات هم‌زمان (InpMaxOpenTrades؛ قبلاً ?)
      case 54: return "market-closed"; // 14.281 بازار بسته (قبلاً ? چاپ می‌شد)
      case 45: return "day-loss";
      case 44: return "pend-rr-low";
     }
   return "?";
  }

struct MtXlRec
  {
   int      id;
   datetime t0;
   int      typ, a, kind, dir, al, at, src, q, tk, why, n, hr;
   int      h4, h1, dow;                  // 14.76 تحقیقاتی: روند ماژور H4/H1 (−1/0/1، 9=نامشخص)، روز هفته
   double   atr15, atrD, dOp, pdh, pdl;   // ATR M15/D1، اوپن روز، سقف/کف روز قبل
   double   e0, slO, slS, tg, p0, zt, zb, a1, aS, sp;
   double   slR;                          // 14.134 استاپ واقعی‌ای که اکسپرت برای این نامزد می‌گذاشت (ورودی نتیجه‌ی مجازی)
   double   mf, ma;
   double   ms;                           // 14.79 بیشترین سود خالص (بعد از اسپرد) پیش از برخورد به SL؛ 0 = هرگز سود نرفته و مستقیم SL
   double   hw[2];
   int      st[2];
   uchar    pb[96];                // مسیر: برای هر پله 0.25R از اوج (R)، بیشترین برگشت از اوج در همان پله (0.1R) — برای شبیه‌سازی پارشال/تریل
   int      tl[MT_NT];            // ثانیه از ثبت تا رویداد (−1 نشده): 0 SLo | 1 SLs | 2 TP | 3 H50 | 4 BE بعد از H50 | 5..7 Do×1,2,3 | 8..10 Ds×1,2,3 | 11 برگشت به ورود بعد از 1R بهینه | 12 بعد از 1R استاندارد
   double   dr[MT_ND];
   bool     dd[MT_ND];
   double   rb, rg, cp, imp, rmx, vr, zh, pen, wk;   // 14.98 پژوهشی: کندل برگشت (بدنه/رنج نسبت به ATR M1، جای کلوز)، ایمپالس ۵ کندل، بیشینه رنج ۱۰ کندل، حجم تیک نسبی، ارتفاع ناحیه/ATR15، نفوذ در ناحیه، عمق سایه گرب/ATR15
   int      pt1, pt15, lt, la;                        // 14.99 الگوی کندل M1/M15 (بیت: 1 پین‌بار رد‌کننده، 2 انگولف هم‌جهت، 4 دوجی) | نوع لگ M15: 1 RBR 2 DBD 3 RBD 4 DBR (0 نامشخص) | لگ A هم‌جهت ورود=1
   double   ob;                                       // 14.99 فاصله تا نزدیک‌ترین مانع ساختاری روبرو بر حسب R (99 = بدون مانع)
   int      fvg;                                      // 14.98 FVG سه‌کندلی هم‌جهت پیش از ورود
  };
MtXlRec g_xl[];
double g_xlSlR = 0.0;                                       // 14.134 استاپ واقعی نامزد جاری (قبل از XlAdd تنظیم می‌شود)
//--- 14.98 کنترل‌های پژوهشی: آینه (جهت مخالف، همان فاصله استاپ) و تصادفی (همان جهت و استاپ، ۱ تا ۱۲۰ دقیقه بعد)
datetime g_ctlT[];
int      g_ctlDir[], g_ctlTyp[];
double   g_ctlD[];
int      g_ctlN = 0;
int     g_mtId = 0;

struct MtPosRec
  {
   ulong    tk;
   int      id, typ, dir;
   double   e0, sl0, tp, riskM, hwm, rk;      // rk: ریسک پایه (٪) نردبان در لحظه ورود (14.114)
   bool     tpKnown367; // observed broker TP only, never planned target
   bool     be, part, pdone;                 // pdone: پارشال واقعاً انجام شد (14.111)
   bool     slv, added;                      // 14.134 پله‌ی دوم ورود | پله‌ی دوم اضافه شده/لازم نیست
   ulong    mtk;                             // 14.134 بلیت پله‌ی اول (برای هم‌گام‌سازی استاپ)
   double   beC;                             // 14.165 هزینه‌ی سربه‌سر ثابت‌شده در لحظه‌ی رسیدن به InpHoldBeR
   double   plot;                            // 14.172 حجم ثابت هر پله‌ی بعدی (حالت واحد: وقتی حجم کل کم است)؛ ۰ = با فرمول
   int      pst, pmax;                       // 14.169 پله‌ی ورود: تعداد پله‌های انجام‌شده | کل پله‌ها (۱ = بدون پله)
   double   ld;                              // 14.208 آخرین سطح پلکان سود (R)؛ فقط برای لاگ و بالا رفتن
   double   pk;                              // 14.167 قفل قله‌ی سود فعال شده؟ (۱ = بله؛ فقط برای لاگ یک‌بار)
   bool     nst;                             // 14.187 مادرِ زنجیره‌ی تو در تو: پله‌ها = مارکت + باکس کوچک + اضافه در InpPrbK
   double   lotFull;                         // 14.134 حجم کامل (۱۰۰٪ ریسک) معادل این ورود
   double   flvl;                            // 14.232 فلیپ‌زون: سقف/کفِ مقابلی که قیمت از آن برگشته بود؛ رسیدن به آن = سربه‌سر (۰ = معامله‌ی فلیپ نیست)
   bool     fbe;                             // 14.232 سربه‌سرِ فلیپ ثبت شد
   datetime t0;
   double   axEntryAtr, axPeakAtr;
   long     axLogBar;
   int      axState;
   datetime ctT;                            // 14.280 آخرین تلاش ناموفق خروج ماشه‌ی اوج (بازار بسته)؛ تلاش بعدی حداکثر هر دقیقه
  };
MtPosRec g_mtP[];

CTrade g_mt;
bool g_nestFill = false, g_nestNext = false;   // 14.187 ورودِ باکس کوچک در حال اجرا | مادر بعدی عضو زنجیره‌ی تو در تو است
int    g_hAtr15 = INVALID_HANDLE, g_hAtrD = INVALID_HANDLE;
//--- حاکم سود
double g_govRef = 0.0, g_govPeak = 0.0;
bool   g_govArm = false, g_govBlock = false;
double g_alZt = 0.0, g_alZb = 0.0;                // 14.163 ناحیه‌ی ورودِ نامزد جاری (برای پیام سیگنال)
int    g_stkLoss = 0;                           // 14.163 ضرر پیاپی
double g_dlR = 0.0; int g_dlDay = 0;            // 14.163 زیان روز (R وزن‌دار)
bool   g_dcBlock = false;                    // 14.141 سقف سود روزانه رسیده: تا شروع روز بعد ورود جدید نیست
int    g_dcDay = -1, g_dcN = 0, g_pdRej = 0;
double g_dcBal = 0.0;                        // بالانس ابتدای روز سرور
int    g_govDay = -1;
int MtTrendTf(const ENUM_TIMEFRAMES tf)
  {
   if(gChA == NULL) return 9;
   int k = gChA.FindE(tf);
   if(k < 0 || gChA.e[k] == NULL) return 9;
   return gChA.e[k].mTrend;
  }
int    g_mtCtx = 0;                    // 14.270 جهت و زمینه مربی فقط از Big Picture روزانه گرفته می‌شود
double g_mtCtxMul = 1.0;               // 14.278 ضریب ریسک ورود جاری بر اساس وضعیت زمینه (در MtLot ضرب می‌شود؛ پیش ازMtLot تعریف شده)
double g_mtTgtL = 0.0, g_mtFailL = 0.0, g_mtOrg = 0.0;   // + مبدأ لگ زمینه (اکستریم واکنش) برای پنجره ۵۰٪  // تارگت و سطح Failed زمینه
string g_mtLeg = "";
int    g_mtLegN = 0;
int    g_mtCtxN = 0;     // 14.113 تعداد معاملات باز‌شده در زمینه فعلی
int    g_mtLad = 0;      // 14.89 پله نردبان ریسک مادر (هر مادر برنده +1؛ مادر ضررده = برگشت به پایه)
//   // 14.86 تعداد باخت پشت‌سرهم معاملات مربی (با اولین معامله غیرباخت صفر می‌شود)
string g_mtSeen[];
int    g_mtCnt[72];                               // 14.188 اندازه بزرگ‌تر: why=49 (cost>ATR) خارج از آرایه ۴۸تایی بود و اکسپرت را متوقف می‌کرد
int    g_mtTaken[12];
int    g_mtCand[12];

//--- کمکی‌ها
bool MtHas(string &a[], const string k)
  {
   for(int i = ArraySize(a) - 1; i >= 0; i--) if(a[i] == k) return true;
   return false;
  }
void MtAdd(string &a[], const string k, const int cap)
  {
   int n = ArraySize(a);
   if(n >= cap) { ArrayRemove(a, 0, n - cap + 1); n = ArraySize(a); }
   ArrayResize(a, n + 1);
   a[n] = k;
  }
CTsmcEngine *MtEng()
  {
   return (gChA != NULL) ? gChA.Maj() : NULL;
  }
//--- 14.92 ثانیه‌های باقی‌مانده تا پایان سشن معاملاتی جمعه (بروکر)؛ -1 = جمعه نیست یا اطلاعات سشن موجود نیست
long MtFriSecsLeft()
  {
   if(InpNoInitialSL) return TsFridayEffectiveLeft();
   MqlDateTime tm; TimeToStruct(TimeCurrent(), tm);
   if(tm.day_of_week != 5) return -1;
   long sod = (long)tm.hour * 3600 + tm.min * 60 + tm.sec;
   for(int i = 0; i < 10; i++)
     {
      datetime f, t;
      if(!SymbolInfoSessionTrade(_Symbol, FRIDAY, i, f, t)) break;
      if(sod >= (long)f && sod <= (long)t) return (long)t - sod;
     }
   return -1;
  }
//--- 14.277 مدیریت آخرهفته: توقف ورود در ساعات پایانی جمعه + بستن اجباری معاملات قبل از بسته‌شدن بازار (رفع گپ آخرهفته)
bool MtFriNoEntry() { if(TsHolidayCloseWindow(_Symbol)) return true;if(InpFriTimedSchedule) return TsScheduledWeekendWindow();return (InpFriNoEntryH > 0.0) && MtFriSecsLeft() >= 0 && MtFriSecsLeft() <= (long)(InpFriNoEntryH * 3600); } // 14.277 توقف ورود در N ساعت پایانی جمعه
bool MtFriClose()   { if(TsHolidayCloseWindow(_Symbol)) return true;if(InpFriTimedSchedule) return TsScheduledWeekendWindow();if(InpNoInitialSL) return TsWeekendWindow();long left=MtFriSecsLeft();return InpFriClose && InpFriCloseMins>0.0 && left>=0 && left<=(long)(InpFriCloseMins*60.0); } // 14.277 آخرهفته: نه ورود جدید (خط ۱۳۱۱/eq/pend)؛ بستن واقعی توسط MtFriCloseAll
//--- 14.277 بستن اجباری همه‌ی معاملات اکسپرت در پنجره‌ی پایانی جمعه (پیش از گپ آخرهفته)
void MtFriCloseAll()
  {
   if(InpNoInitialSL || InpFriTimedSchedule || InpHolidayGuard)
     {
      bool weekend=TsWeekendWindow();
      if(!weekend && !InpHolidayGuard && !InpFriTimedSchedule) return; // another managed symbol may have an earlier session
      // One closure scan per server second, unless trade/count/local-weekend state changes.
      // Avoid a full account walk on every real tick just to consult an hourly calendar cache.
      static datetime scanAt=-1;static long scanEpoch=-1;static int scanCount=-1;static bool scanWeekend=false;
      datetime stamp=TimeCurrent();int total=PositionsTotal();
      if(scanAt==stamp && scanEpoch==g_tsPolicyEpoch && scanCount==total && scanWeekend==weekend) return;
      scanAt=stamp;scanEpoch=g_tsPolicyEpoch;scanCount=total;scanWeekend=weekend;
      // Timed schedule: ALL managed symbols, both EA magics; no MT:11 exception.
      for(int i=PositionsTotal()-1;i>=0;i--)
        {
         ulong tk=PositionGetTicket(i);if(tk==0 || !TsFridayOwnSelected()) continue;
         TsWeekendClose(g_mt,tk); // sole verified loss-permitted execution route
        }
      return;
     }
   if(!(InpFriClose && MtFriSecsLeft()>=0 && MtFriSecsLeft()<=(long)(InpFriCloseMins*60))) return;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i);if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC)!=(long)(InpMagic+11)) continue;
      if(StringFind(PositionGetString(POSITION_COMMENT),"MT:11:")==0) continue;
      bool ok=TsClose(g_mt,tk);
      /*P294*/{if(TsLogAllowed(1,46)) PrintFormat("TrueSMC FRI | ticket=%I64u legacy=1 ok=%d rc=%u | sym=%s",tk,(int)ok,g_mt.ResultRetcode(),_Symbol);}
     }
  }
//--- هزینه ورود+خروج بر حسب قیمت (اسپرد + کمیسیون)
double MtCost()
  {
   double spread = SymbolInfoDouble(_Symbol, SYMBOL_ASK) - SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double comm = (tv > 0.0) ? InpRkCommLot * ts / tv : 0.0;
   return MathMax(0.0, spread) + comm;
  }
//--- مبدأ لگ ساختار (سقف ساختار نزولی / کف ساختار صعودی)؛ 0 = ندارد
double MtP0(CTsmcEngine *E, const int D)
  {
   if(E == NULL || D == 0) return 0.0;
   double o = (D < 0) ? E.mH : E.mL;
   return IsNa(o) ? 0.0 : o;
  }
string MtLegKey(CTsmcEngine *E, const int D)
  {
   if(E == NULL || D == 0) return "";
   double o = MtP0(E, D);
   return IntegerToString(D) + "|" + DoubleToString(o, _Digits);
  }
void MtLegSync()
  {
   CTsmcEngine *E = MtEng();
   int D = g_mtCtx;
   string k = MtLegKey(E, D);
   if(k != g_mtLeg)
     {
      g_mtLeg = k;
      g_mtLegN = 0;
     }
  }
//--- پیشرفت قیمت در مسیر مبدأ لگ → تارگت (0 تا 1+)
double MtProgress(const int dir, const double e0, const double p0, const double tg)
  {
   if(p0 <= 0.0 || tg <= 0.0) return 0.0;
   double den = (tg - p0) * dir;
   if(den <= 0.0) return 0.0;
   double v = (e0 - p0) * dir / den;
   return (v < 0.0) ? 0.0 : v;
  }
double MtAtr(const int h)
  {
   double b[1];
   if(h != INVALID_HANDLE && CopyBuffer(h, 0, 1, 1, b) == 1) return b[0];
   return 0.0;
  }

//+------------------------------------------------------------------+
//| آزمایشگاه خروج                                                    |
//+------------------------------------------------------------------+
void XlFinish(const int i)
  {
   int n = ArraySize(g_xl);
   if(i < 0 || i >= n) return;
   string d = "";
   for(int k = 0; k < MT_ND; k++)
      d += (k > 0 ? "," : "") + (g_xl[i].dd[k] ? DoubleToString(g_xl[i].dr[k], 2) : "na");
   string t = "";
   for(int k = 0; k < MT_NT; k++) t += (k > 0 ? "," : "") + IntegerToString(g_xl[i].tl[k]);
   /*P294*/{if(TsLogAllowed(3,47)) PrintFormat("TrueSMC XL | id=%d | %s | typ=%d a=%d k=%d d=%d al=%d at=%d src=%d q=%d tk=%d why=%d n=%d hr=%d",
               g_xl[i].id, TimeToString(g_xl[i].t0, TIME_DATE | TIME_MINUTES), g_xl[i].typ, g_xl[i].a, g_xl[i].kind, g_xl[i].dir,
               g_xl[i].al, g_xl[i].at, g_xl[i].src, g_xl[i].q, g_xl[i].tk, g_xl[i].why, g_xl[i].n, g_xl[i].hr);}
   /*P294*/{if(TsLogAllowed(3,48)) PrintFormat("TrueSMC XLV | id=%d | e0=%.5f so=%.5f ss=%.5f tg=%.5f p0=%.5f zt=%.5f zb=%.5f | a1=%.5f aS=%.5f sp=%.5f",
               g_xl[i].id, g_xl[i].e0, g_xl[i].slO, g_xl[i].slS, g_xl[i].tg, g_xl[i].p0, g_xl[i].zt, g_xl[i].zb,
               g_xl[i].a1, g_xl[i].aS, g_xl[i].sp);}
   /*P294*/{if(TsLogAllowed(3,49)) PrintFormat("TrueSMC XLF | id=%d | h4=%d h1=%d dow=%d | a15=%.5f aD=%.5f dop=%.5f pdh=%.5f pdl=%.5f",
               g_xl[i].id, g_xl[i].h4, g_xl[i].h1, g_xl[i].dow, g_xl[i].atr15, g_xl[i].atrD, g_xl[i].dOp, g_xl[i].pdh, g_xl[i].pdl);}
   /*P294*/{if(TsLogAllowed(3,50)) PrintFormat("TrueSMC XLR | id=%d | rb=%.2f rg=%.2f cp=%.2f imp=%.2f rmx=%.2f vr=%.2f fvg=%d zh=%.2f pen=%.2f wk=%.2f p1=%d p15=%d lt=%d la=%d ob=%.2f",
               g_xl[i].id, g_xl[i].rb, g_xl[i].rg, g_xl[i].cp, g_xl[i].imp, g_xl[i].rmx, g_xl[i].vr, g_xl[i].fvg, g_xl[i].zh, g_xl[i].pen, g_xl[i].wk, g_xl[i].pt1, g_xl[i].pt15, g_xl[i].lt, g_xl[i].la, g_xl[i].ob);}
   /*P294*/{if(TsLogAllowed(3,51)) PrintFormat("TrueSMC XLP | id=%d | t=%s | mf=%.2f ma=%.2f ms=%.2f | d=%s", g_xl[i].id, t, g_xl[i].mf, g_xl[i].ma, g_xl[i].ms, d);}
   for(int m2 = 0; m2 < 2; m2++)
     {
      string pbs = "";
      for(int j = 0; j <= g_xl[i].st[m2]; j++) pbs += StringFormat("%02d", (int)g_xl[i].pb[m2 * 48 + j]);
      /*P294*/{if(TsLogAllowed(3,52)) PrintFormat("TrueSMC XLQ | id=%d | m=%d | h=%d | p=%s", g_xl[i].id, m2, g_xl[i].st[m2], pbs);}
     }
   if(i != n - 1) g_xl[i] = g_xl[n - 1];
   ArrayResize(g_xl, n - 1);
  }
void XlFlushAll()
  {
   for(int i = ArraySize(g_xl) - 1; i >= 0; i--) XlFinish(i);
  }
double g_xlObs = 99.0;   // 14.99 فاصله مانع (R) برای کاندیدای در حال ثبت
bool MtMarketClosed()
  {
   if(SymbolInfoInteger(_Symbol, SYMBOL_TRADE_MODE) == SYMBOL_TRADE_MODE_DISABLED) return true;
   bool known = false;                                               // بروکری که هیچ سشنی گزارش نکند = ناشناخته → باز فرض می‌شود
   for(int dw = 1; dw <= 5 && !known; dw++) { datetime f0, t0; if(SymbolInfoSessionTrade(_Symbol, (ENUM_DAY_OF_WEEK)dw, 0, f0, t0)) known = true; }
   if(!known) return false;
   datetime now = TimeTradeServer();
   MqlDateTime d; TimeToStruct(now, d);
   long sod = (long)now % 86400;
   for(uint k = 0; k < 16; k++)
     {
      datetime f, t;
      if(!SymbolInfoSessionTrade(_Symbol, (ENUM_DAY_OF_WEEK)d.day_of_week, k, f, t)) break;
      if(sod >= (long)f && (sod < (long)t || (long)t >= 86400)) return false;
     }
   return true;
  }
int MtPat(const ENUM_TIMEFRAMES tf, const int dir)
  {
   double o1 = iOpen(_Symbol, tf, 1), h1 = iHigh(_Symbol, tf, 1), l1 = iLow(_Symbol, tf, 1), c1 = iClose(_Symbol, tf, 1);
   double o2 = iOpen(_Symbol, tf, 2), c2 = iClose(_Symbol, tf, 2);
   double rg = h1 - l1, body = MathAbs(c1 - o1);
   if(rg <= 0.0) return 0;
   int m = 0;
   double wkRej = (dir > 0) ? (MathMin(o1, c1) - l1) : (h1 - MathMax(o1, c1));   // سایه سمت رد‌شده (خلاف جهت ورود)
   if(wkRej >= 2.0 * body && wkRej >= 0.6 * rg) m |= 1;
   bool dirBar = (dir > 0) ? (c1 > o1) : (c1 < o1);
   bool prevOpp = (dir > 0) ? (c2 < o2) : (c2 > o2);
   if(dirBar && prevOpp && MathMax(o1, c1) >= MathMax(o2, c2) && MathMin(o1, c1) <= MathMin(o2, c2) && body > MathAbs(c2 - o2)) m |= 2;
   if(body <= 0.1 * rg) m |= 4;
   return m;
  }
//--- 14.99 نوع لگ M15 با فراکتال ۳ کندلی: A = لگ منتهی به آخرین پیوت تأییدشده، C = لگ جاری از آن پیوت تا قیمت
void MtLegType(const int dir, int &lt, int &la)
  {
   lt = 0; la = 0;
   double pv[3]; int pk[3]; int f = 0;
   for(int k = 4; k < 160 && f < 3; k++)
     {
      double hh = iHigh(_Symbol, PERIOD_M15, k), ll = iLow(_Symbol, PERIOD_M15, k);
      bool isH = (hh > iHigh(_Symbol, PERIOD_M15, k - 1) && hh > iHigh(_Symbol, PERIOD_M15, k - 2) && hh > iHigh(_Symbol, PERIOD_M15, k - 3) && hh > iHigh(_Symbol, PERIOD_M15, k + 1) && hh > iHigh(_Symbol, PERIOD_M15, k + 2) && hh > iHigh(_Symbol, PERIOD_M15, k + 3));
      bool isL = (ll < iLow(_Symbol, PERIOD_M15, k - 1) && ll < iLow(_Symbol, PERIOD_M15, k - 2) && ll < iLow(_Symbol, PERIOD_M15, k - 3) && ll < iLow(_Symbol, PERIOD_M15, k + 1) && ll < iLow(_Symbol, PERIOD_M15, k + 2) && ll < iLow(_Symbol, PERIOD_M15, k + 3));
      int kind = isH ? 1 : (isL ? -1 : 0);
      if(kind == 0) continue;
      if(f > 0 && pk[f - 1] == kind) { if((kind > 0 && hh > pv[f - 1]) || (kind < 0 && ll < pv[f - 1])) pv[f - 1] = (kind > 0) ? hh : ll; continue; }
      pv[f] = (kind > 0) ? hh : ll; pk[f] = kind; f++;
     }
   if(f < 2) return;
   int aD = (pv[0] > pv[1]) ? -1 : 1;                       // لگ A: از پیوت قدیمی‌تر (1) تا پیوت جدیدتر (0)؛ جهت = علامت (pv0 − pv1)
   aD = (pv[0] > pv[1]) ? 1 : -1;
   double px = iClose(_Symbol, PERIOD_M15, 1);
   int cD = (px > pv[0]) ? 1 : -1;
   if(aD > 0 && cD > 0) lt = 1; else if(aD < 0 && cD < 0) lt = 2; else if(aD > 0 && cD < 0) lt = 3; else lt = 4;
   la = (aD == dir) ? 1 : 0;
  }
void XlFeat(const int n, const int dir, const double zt, const double zb)
  {
   ENUM_TIMEFRAMES tf = InpEntryTF;
   double a1m = MtAtr(hAtr);
   double o1 = iOpen(_Symbol, tf, 1), h1 = iHigh(_Symbol, tf, 1), l1 = iLow(_Symbol, tf, 1), c1 = iClose(_Symbol, tf, 1);
   double rg = h1 - l1;
   g_xl[n].rb = (a1m > 0.0) ? MathAbs(c1 - o1) / a1m : 0.0;
   g_xl[n].rg = (a1m > 0.0) ? rg / a1m : 0.0;
   g_xl[n].cp = (rg > 0.0) ? ((dir > 0) ? (c1 - l1) / rg : (h1 - c1) / rg) : 0.5;
   double c6 = iClose(_Symbol, tf, 6);
   g_xl[n].imp = (a1m > 0.0 && c6 > 0.0) ? (c1 - c6) * dir / a1m : 0.0;
   double mx = 0.0, lo5 = 1e18, hi5 = 0.0;
   for(int k = 1; k <= 10; k++)
     {
      double hk = iHigh(_Symbol, tf, k), lk = iLow(_Symbol, tf, k);
      mx = MathMax(mx, hk - lk);
      if(k <= 5) { lo5 = MathMin(lo5, lk); hi5 = MathMax(hi5, hk); }
     }
   g_xl[n].rmx = (a1m > 0.0) ? mx / a1m : 0.0;
   double v1 = (double)iTickVolume(_Symbol, tf, 1), sv = 0.0;
   for(int k = 2; k <= 21; k++) sv += (double)iTickVolume(_Symbol, tf, k);
   g_xl[n].vr = (sv > 0.0) ? v1 / (sv / 20.0) : 0.0;
   double l3 = iLow(_Symbol, tf, 3), h3 = iHigh(_Symbol, tf, 3);
   g_xl[n].fvg = (dir > 0) ? ((l1 > h3) ? 1 : 0) : ((h1 < l3) ? 1 : 0);
   double a15 = g_xl[n].atr15;
   g_xl[n].zh = (zt > zb && a15 > 0.0) ? (zt - zb) / a15 : 0.0;
   g_xl[n].pen = (zt > zb) ? ((dir > 0) ? (zt - lo5) / (zt - zb) : (hi5 - zb) / (zt - zb)) : 0.0;
   g_xl[n].wk = (a15 > 0.0) ? MathAbs(g_xl[n].e0 - g_xl[n].slO) / a15 : 0.0;
   g_xl[n].pt1 = MtPat(PERIOD_M1, dir); g_xl[n].pt15 = MtPat(PERIOD_M15, dir);
   MtLegType(dir, g_xl[n].lt, g_xl[n].la);
   g_xl[n].ob = g_xlObs;
  }
//--- 14.134 رژیم بازار: نسبت کارایی روند (|تغییر خالص| / مجموع حرکت‌ها) و فاصله از میانگین ۲۰ روزه (به ATR روزانه)
double MtEr(const ENUM_TIMEFRAMES tf, const int n)
  {
   double c[];
   if(CopyClose(_Symbol, tf, 1, n + 1, c) != n + 1) return -1.0;
   double s = 0.0;
   for(int k = 1; k <= n; k++) s += MathAbs(c[k] - c[k - 1]);
   return (s > 0.0) ? MathAbs(c[n] - c[0]) / s : 0.0;
  }
//--- 14.259 ریوارد تا تارگت ساختاری روبرو (بچه: ساختار تایم‌فریم ورود | مادر: ساختار M15) کمتر از InpMinRR2؟ بدون تارگت ساختاری = مجاز
double MtKidTg(const bool buy);
double MtStructTg(CTsmcEngine *E, const bool buy);
CTsmcEngine *ExactOwner377(const int kind,const int level);
double ExactStructureStop377(CTsmcEngine *owner,const bool buy);
double ExactStructureTarget377(CTsmcEngine *owner,const bool buy);
double ChOwnerTarget6(CTsmcEngine *owner,const bool buy,const datetime asof,string &mode);
bool MtRR2Bad(const bool buy, const int dir, const int typ, const double e0, const double dd, CTsmcEngine *E)
  {
   double tm = (typ == 6) ? MtKidTg(buy) : MtStructTg(E, buy);
   if(tm <= 0.0 || (tm - e0) * dir <= 0.0) return false;
   return MathAbs(tm - e0) / dd < InpMinRR2;
  }
//--- 14.259 فیلتر هزینه‌ی سنگین: 0 = اوکی | 58 هزینه ÷ ATR15 ≥ آستانه؛ مستقل از InpAllScobTrade
int MtQualWhy(const double a15m)
  {
   if(!InpQualFilt) return 0;
   if(a15m > 0.0 && MtCost() >= InpQualCostAtr * a15m) return 58;
   return 0;
  }
double MtDevD1(const double aD)
  {
   double c[];
   if(aD <= 0.0 || CopyClose(_Symbol, PERIOD_D1, 1, 20, c) != 20) return 0.0;
   double s = 0.0;
   for(int k = 0; k < 20; k++) s += c[k];
   return (c[19] - s / 20.0) / aD;
  }
//--- 14.281 کیفیت رژیم ورود (واحدنما → پویا روی نماد/مقدار نوسان/رژیم): ER روزانه + فاصله از SMA200 ساعته
double g_rqEr = -1.0; datetime g_rqErBar = 0;
double g_rqSm = 0.0;  datetime g_rqSmBar = 0;
double MtRegEr()
  {
   datetime b = iTime(_Symbol, PERIOD_D1, 0);
   if(b == 0) return -1.0;
   if(b == g_rqErBar) return g_rqEr;
   double er = MtEr(PERIOD_D1, 10);
   if(er >= 0.0) { g_rqEr = er; g_rqErBar = b; } // cache successes only; retry after history becomes ready
   return er;
  }
double MtRegTrRaw(const double e0) // -1 = unavailable, never mistaken for a strong trend
  {
   datetime b = iTime(_Symbol, PERIOD_H1, 0);
   if(b == 0 || e0 <= 0.0) return -1.0;
   if(b != g_rqSmBar)
     {
      double c[];
      if(CopyClose(_Symbol, PERIOD_H1, 1, 200, c) != 200) return -1.0;
      double sm = 0.0; for(int k = 0; k < 200; k++) sm += c[k];
      g_rqSm = sm / 200.0; g_rqSmBar = b;
     }
   double a15 = MtAtr(g_hAtr15);
   if(g_rqSm <= 0.0 || a15 <= 0.0) return -1.0;
   return MathAbs(e0 - g_rqSm) / a15;
  }
double MtRegTr(const double e0) // legacy hard/tier modes retain their fail-open sentinel
  {
   double tr = MtRegTrRaw(e0);
   return tr < 0.0 ? 99.0 : tr;
  }
bool MtRqSoftOn()
  {
   return InpCtxModel != 0 && InpRqOn && InpRqMode == 3;
  }
// Pure bounded sizing rule: weakest normalized component limits confidence.
// No outcomes, open-bar closes, adaptive fitting, or risk boost enter this rule.
double MtRqSoftScale(const double absS, const double er, const double tr)
  {
   double floor = MathMax(0.01, MathMin(1.0, InpRqSoftFloor));
   double qs = InpCtxMinS > 0 ? MathMax(0.0, MathMin(1.0, absS / InpCtxMinS)) : 1.0;
   double qe = InpRqErMin > 0.0 ? (er < 0.0 ? 0.0 : MathMin(1.0, er / InpRqErMin)) : 1.0;
   double qt = InpRqTrendMin > 0.0 ? (tr < 0.0 ? 0.0 : MathMin(1.0, tr / InpRqTrendMin)) : 1.0;
   double q = MathMin(qs, MathMin(qe, qt));
   return floor + (1.0 - floor) * q;
  }
bool MtRegOk(const double e0)                   // هر دو شرط رژیم؟ (er<0 یعنی خطای داده → رد نکن)
  {
   if(InpRqErMin > 0.0) { double er = MtRegEr(); if(er >= 0.0 && er < InpRqErMin) return false; }
   if(InpRqTrendMin > 0.0 && MtRegTr(e0) < InpRqTrendMin) return false;
   return true;
  }
double MtRegQ(const double e0)                  // ضریب حالت پلکانی (InpRqMode=2): روند تأییدشده=1، وگرنه InpRqTierRisk
  {
   return MtRegOk(e0) ? 1.0 : InpRqTierRisk;
  }
//--- 14.134 نتیجه‌ی مجازی هر نامزد: ورود در قیمت نامزد، استاپ واقعی، تریل ATR ساختار (همان قانون EA)؛ کندل M1 بسته (بدبینانه)
struct MtXo
  {
   int      id, typ, a, why, dir, hr, dow, h4, h1;
   double   e0, D, vsl, hw, commR, a15, aD, sp, er1, er4, dev, cst, aTs, tgt;
   datetime t0, tBar;
  };
MtXo g_xo[];
void XoAdd(const int n)
  {
   if(!TsResearchOn()) return;
   if(!InpVtOn) return;
   double slR = g_xl[n].slR, e0 = g_xl[n].e0;
   int dir = g_xl[n].dir;
   if(slR <= 0.0 || e0 <= 0.0 || g_xl[n].id >= 1000000) return;
   double D = MathAbs(e0 - slR);
   if(D <= 0.0 || (e0 - slR) * dir <= 0.0) return;
   int m = ArraySize(g_xo);
   if(m >= 6000) return;                                             // 14.280 سقف ۱۵۰۰ → ۶۰۰۰: در بک‌تست ۱۷ماهه ۳۱۴ معامله واقعی رکورد XLO نگرفتند (+۲۹۰R نامرئی در تحلیل)
   ArrayResize(g_xo, m + 1);
   double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE), ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   g_xo[m].id = g_xl[n].id; g_xo[m].typ = g_xl[n].typ; g_xo[m].a = g_xl[n].a; g_xo[m].why = g_xl[n].why; g_xo[m].dir = dir;
   g_xo[m].hr = g_xl[n].hr; g_xo[m].dow = g_xl[n].dow; g_xo[m].h4 = g_xl[n].h4; g_xo[m].h1 = g_xl[n].h1;
   g_xo[m].e0 = e0; g_xo[m].D = D; g_xo[m].vsl = slR; g_xo[m].hw = 0.0;
   g_xo[m].commR = ((tv > 0.0) ? InpRkCommLot * ts / tv : 0.0) / D;
   g_xo[m].a15 = g_xl[n].atr15; g_xo[m].aD = g_xl[n].atrD; g_xo[m].sp = g_xl[n].sp;
   g_xo[m].er1 = MtEr(PERIOD_D1, 10); g_xo[m].er4 = MtEr(PERIOD_H4, 20); g_xo[m].dev = MtDevD1(g_xl[n].atrD);
   g_xo[m].tgt = g_xl[n].tg;                                          // 14.138 تارگت ساختاری بچه‌ها (0 = بدون تارگت)
   g_xo[m].cst = MtCost(); g_xo[m].aTs = MtAtr(g_hAtrTl);          // 14.134 هزینه (اسپرد+کمیسیون) و ATR ساختار برای محاسبه‌ی R خالص
   g_xo[m].t0 = TimeCurrent();
   g_xo[m].tBar = (datetime)(((long)TimeCurrent() / 60) * 60 + 60);        // از کندل M1 بعدی
  }
void XlAdd(const int id, const int typ, const int kind, const int a, const int dir, const int al, const int alT, const int src, const int q, const int tk, const int why,
           const double e0, const double slO, const double slS, const double tg, const double p0, const double zt, const double zb)
  {
   if(!TsResearchOn()) return;
   if(!InpXl) return;
   int n = ArraySize(g_xl);
   if(n >= 400) { XlFinish(0); n = ArraySize(g_xl); }
   ArrayResize(g_xl, n + 1);
   g_xl[n].id = id;
   g_xl[n].slR = g_xlSlR; g_xlSlR = 0.0;                              // 14.134
   g_xl[n].t0 = TimeCurrent();
   g_xl[n].typ = typ; g_xl[n].a = a; g_xl[n].kind = kind; g_xl[n].dir = dir; g_xl[n].al = al; g_xl[n].at = alT; g_xl[n].src = src; g_xl[n].q = q;
   g_xl[n].tk = tk; g_xl[n].why = why; g_xl[n].n = g_mtLegN;
   MqlDateTime tm; TimeToStruct(TimeCurrent(), tm);
   g_xl[n].hr = tm.hour;
   g_xl[n].dow = tm.day_of_week;
   g_xl[n].h4 = MtTrendTf(InpBigTF); g_xl[n].h1 = MtTrendTf(PERIOD_H1);
   g_xl[n].atr15 = MtAtr(g_hAtr15); g_xl[n].atrD = MtAtr(g_hAtrD);
   g_xl[n].dOp = iOpen(_Symbol, PERIOD_D1, 0); g_xl[n].pdh = iHigh(_Symbol, PERIOD_D1, 1); g_xl[n].pdl = iLow(_Symbol, PERIOD_D1, 1);
   g_xl[n].e0 = e0; g_xl[n].slO = slO; g_xl[n].slS = slS; g_xl[n].tg = tg; g_xl[n].p0 = p0; g_xl[n].zt = zt; g_xl[n].zb = zb;
   g_xl[n].a1 = MtAtr(hAtr); g_xl[n].aS = MtAtr(hAtrS);
   g_xl[n].sp = SymbolInfoDouble(_Symbol, SYMBOL_ASK) - SymbolInfoDouble(_Symbol, SYMBOL_BID);
   g_xl[n].mf = 0.0; g_xl[n].ma = 0.0; g_xl[n].ms = 0.0;
   for(int k = 0; k < 2; k++) { g_xl[n].hw[k] = 0.0; g_xl[n].st[k] = 0; }
   for(int k = 0; k < 96; k++) g_xl[n].pb[k] = 0;
   for(int k = 0; k < MT_NT; k++) g_xl[n].tl[k] = -1;
   for(int k = 0; k < MT_ND; k++) { g_xl[n].dr[k] = 0.0; g_xl[n].dd[k] = false; }
   XlFeat(n, dir, zt, zb);                                          // 14.98 ویژگی‌های پژوهشی ورود
   XoAdd(n);                                                        // 14.134 نتیجه‌ی مجازی
  }
//--- 14.98 کنترل پژوهشی: ورود مجازی با همان فاصله استاپ D؛ kind 1 = آینه (جهت مخالف)، 2 = تصادفی (همان جهت، دقیقه‌ای دیگر)
void XlCtlNow(const int kind, const int typ, const int dir, const double D)
  {
   double e = (dir > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_ASK) : SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(e <= 0.0 || D <= 0.0) return;
   double a15 = MtAtr(g_hAtr15);
   double sl = e - dir * D;
   double slw = (InpXlWide > 0.0 && a15 > 0.0) ? sl - dir * InpXlWide * a15 : sl;
   g_ctlN++;
   XlAdd(1000000 + g_ctlN, 10 * (kind + 1) + typ, 2, 0, dir, 1, 0, 0, -1, 0, 99, e, sl, slw, e + dir * InpMtSajTP * D, 0.0, 0.0, 0.0);
  }
void XlCtlSchedule(const int typ, const int dir, const double D)
  {
   int m = ArraySize(g_ctlT);
   ArrayResize(g_ctlT, m + 1); ArrayResize(g_ctlDir, m + 1); ArrayResize(g_ctlTyp, m + 1); ArrayResize(g_ctlD, m + 1);
   g_ctlT[m] = TimeCurrent() + 60 * (1 + MathRand() % 120);
   g_ctlDir[m] = dir; g_ctlTyp[m] = typ; g_ctlD[m] = D;
  }
void XlCtlTick()
  {
   if(!TsResearchOn()) return;
   int m = ArraySize(g_ctlT);
   if(m == 0) return;
   datetime now = TimeCurrent();
   for(int i = m - 1; i >= 0; i--)
     {
      if(g_ctlT[i] > now) continue;
      XlCtlNow(2, g_ctlTyp[i], g_ctlDir[i], g_ctlD[i]);
      int n = ArraySize(g_ctlT);
      if(i != n - 1) { g_ctlT[i] = g_ctlT[n - 1]; g_ctlDir[i] = g_ctlDir[n - 1]; g_ctlTyp[i] = g_ctlTyp[n - 1]; g_ctlD[i] = g_ctlD[n - 1]; }
      ArrayResize(g_ctlT, n - 1); ArrayResize(g_ctlDir, n - 1); ArrayResize(g_ctlTyp, n - 1); ArrayResize(g_ctlD, n - 1);
     }
  }
void XlTick()
  {
   if(!TsResearchOn()) return;
   int n = ArraySize(g_xl);
   if(n == 0) return;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID), ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(bid <= 0.0 || ask <= 0.0) return;
   datetime now = TimeCurrent();
   for(int i = n - 1; i >= 0; i--)
     {
      int age = (int)(now - g_xl[i].t0);
      int dir = g_xl[i].dir;
      double px = (dir > 0) ? bid : ask;                 // قیمت خروج واقعی (شامل اسپرد)
      double mv = (px - g_xl[i].e0) * dir;
      if(mv > g_xl[i].mf) g_xl[i].mf = mv;
      if(-mv > g_xl[i].ma) g_xl[i].ma = -mv;
      double Do = MathAbs(g_xl[i].e0 - g_xl[i].slO), Ds = MathAbs(g_xl[i].e0 - g_xl[i].slS);
      for(int m2 = 0; m2 < 2; m2++)                                   // مسیر برای شبیه‌سازی مدیریت
        {
         double Dm = (m2 == 0) ? Do : Ds;
         if(Dm <= 0.0) continue;
         double rr2 = mv / Dm;
         if(rr2 > g_xl[i].hw[m2])
           {
            g_xl[i].hw[m2] = rr2;
            int ns = (int)MathMin(47.0, MathFloor(rr2 / 0.25));
            if(ns > g_xl[i].st[m2]) g_xl[i].st[m2] = ns;
           }
         else
           {
            int v = (int)MathMin(99.0, (g_xl[i].hw[m2] - rr2) * 10.0);
            int ix = m2 * 48 + g_xl[i].st[m2];
            if(v > (int)g_xl[i].pb[ix]) g_xl[i].pb[ix] = (uchar)v;
           }
        }
      if(g_xl[i].tl[0] < 0 && (px - g_xl[i].slO) * dir <= 0.0) g_xl[i].tl[0] = age;
      if(g_xl[i].tl[1] < 0 && mv > g_xl[i].ms) g_xl[i].ms = mv;                       // 14.79 سود پیش از SL
      if(g_xl[i].tl[1] < 0 && (px - g_xl[i].slS) * dir <= 0.0) g_xl[i].tl[1] = age;
      double tg = g_xl[i].tg;
      if(tg > 0.0 && (tg - g_xl[i].e0) * dir > 0.0)
        {
         double path = (tg - g_xl[i].e0) * dir;
         if(g_xl[i].tl[2] < 0 && (tg - px) * dir <= 0.0) g_xl[i].tl[2] = age;
         if(g_xl[i].tl[3] < 0 && mv >= 0.5 * path) g_xl[i].tl[3] = age;
        }
      if(g_xl[i].tl[3] >= 0 && g_xl[i].tl[4] < 0 && mv <= 0.0 && age > g_xl[i].tl[3]) g_xl[i].tl[4] = age;
      if(g_xl[i].tl[5] >= 0 && g_xl[i].tl[11] < 0 && mv <= 0.0 && age > g_xl[i].tl[5]) g_xl[i].tl[11] = age;
      if(g_xl[i].tl[8] >= 0 && g_xl[i].tl[12] < 0 && mv <= 0.0 && age > g_xl[i].tl[8]) g_xl[i].tl[12] = age;
      for(int m = 1; m <= 3; m++)
        {
         if(Do > 0.0 && g_xl[i].tl[4 + m] < 0 && mv >= m * Do) g_xl[i].tl[4 + m] = age;
         if(Ds > 0.0 && g_xl[i].tl[7 + m] < 0 && mv >= m * Ds) g_xl[i].tl[7 + m] = age;
        }
      for(int k = 0; k < MT_ND; k++)
         if(!g_xl[i].dd[k] && age >= g_mtChk[k] * 60) { g_xl[i].dr[k] = mv; g_xl[i].dd[k] = true; }
      if(age >= InpXlHours * 3600) XlFinish(i);
     }
  }

//+------------------------------------------------------------------+
//| باز کردن معامله مربی (ریسک ثابت)                                  |
//+------------------------------------------------------------------+
//--- حجم از ریسک ثابت؛ 0 = ممکن نیست
bool   g_rsZone = false, g_rsSweep = false, g_rsSweepHtf = false;   // 14.104 دلیل شامل لمس ناحیه HTF / گرب نقدینگی (RsEval پر می‌کند)
double g_mtRsMul = 1.0;   // 14.102 ضریب ریسک از امتیاز جهت
//--- 14.115 تریلینگ نوسانی بدون تارگت (تنها حالت)
int g_hAtrS = INVALID_HANDLE, g_hAtrTl = INVALID_HANDLE;
//--- آزمایشگاه تریلینگ: هر معامله واقعی هم‌زمان با ۴۰ ترکیب تریل مجازی (شروع × فاصله × کف) دنبال می‌شود؛ خروجی خط TLX (راهنما: TLXH)
#define TLX_NA 4
#define TLX_ND 6
#define TLX_NF 2
#define TLX_N 48
#define PTH_MAX 12000    // 14.116 حداکثر کندل M1 ثبت‌شده برای هر معامله
#define PTH_CTX 20       // 14.116 کندل‌های تایم‌فریم ساختار پیش از ورود (برای تریل ساختاری آفلاین)
struct TlxRec
  {
   int      id, dir, nopen;
   double   e0, d0, cost0, comm, hwUsd;
   datetime t0;
   double   sl[TLX_N], r[TLX_N];
   bool     done[TLX_N];
   //--- 14.116 مسیر قیمت (R×100) روی M1 تا پایان همه ترکیب‌ها
   datetime pt0, pcur, ctx0;
   int      pn, chi, clo, ctxN;
   bool     ptr;
   double   a15, aT0;
   ushort   pm[PTH_MAX];
   short    ph[PTH_MAX], pl[PTH_MAX], pa[PTH_MAX], pcl[PTH_MAX];   // 14.176 pcl = Close هر M1 (R×100)
   int      lrq;
   short    cx[2 * PTH_CTX];
  };
TlxRec g_tlx[];
double g_tlxA[TLX_NA] = {2.0, 3.0, 4.0, 6.0};      // 14.140 ATR تایم‌فریم ساختار (M15): معادل H1 قبلی ×۲
double g_tlxD[TLX_ND] = {4.0, 6.0, 8.0, 10.0, 12.0, 16.0};   // 14.132 افق مسیر تا d=8 (برای سنجش تریل پهن‌تر از ۴)
void TlxInit()
  {
   if(!TsResearchOn()) return;
   if(!InpTLLab) return;
   for(int f = 0; f < TLX_NF; f++)
     {
      string t = "";
      for(int d = 0; d < TLX_ND; d++)
         for(int a = 0; a < TLX_NA; a++)
            t += StringFormat(" a%.1f/d%.1f/f%d", g_tlxA[a], g_tlxD[d], f);
      /*P294*/{if(TsLogAllowed(3,53)) PrintFormat("TrueSMC TLXH%d | order (start/dist in ATR of struct TF; f1 = floor entry+cost):%s", f, t);}   // 14.116 دو خط کوتاه ASCII
     }
  }
void TlxOpen(const int id, const int dir, const double ep, const double sl)
  {
   if(!TsResearchOn()) return;
   if(!InpTLLab) return;
   double d0 = MathAbs(ep - sl);
   if(d0 <= 0.0) return;
   int m = ArraySize(g_tlx);
   ArrayResize(g_tlx, m + 1);
   g_tlx[m].id = id; g_tlx[m].dir = dir; g_tlx[m].e0 = ep; g_tlx[m].d0 = d0;
   g_tlx[m].cost0 = MtCost(); g_tlx[m].hwUsd = 0.0; g_tlx[m].t0 = TimeCurrent(); g_tlx[m].nopen = TLX_N;
   double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE), ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   g_tlx[m].comm = (tv > 0.0) ? InpRkCommLot * ts / tv : 0.0;
   for(int c = 0; c < TLX_N; c++) { g_tlx[m].sl[c] = sl; g_tlx[m].r[c] = 0.0; g_tlx[m].done[c] = false; }
   g_tlx[m].pt0 = 0; g_tlx[m].pcur = 0; g_tlx[m].pn = 0; g_tlx[m].chi = 0; g_tlx[m].clo = 0; g_tlx[m].ptr = false;
   g_tlx[m].a15 = MtAtr(g_hAtr15); g_tlx[m].aT0 = MtAtr(g_hAtrTl);
   g_tlx[m].ctx0 = 0; g_tlx[m].ctxN = 0;
   MqlRates rt[];
   ArraySetAsSeries(rt, false);
   int got = CopyRates(_Symbol, InpStructTF, 0, PTH_CTX, rt);
   if(got > 0)
     {
      if(got > PTH_CTX) got = PTH_CTX;
      g_tlx[m].ctx0 = rt[0].time; g_tlx[m].ctxN = got;
      for(int k = 0; k < got; k++)
        {
         g_tlx[m].cx[2 * k]     = (short)MathRound(MathMax(-30000.0, MathMin(30000.0, (rt[k].high - ep) / d0 * 100.0)));
         g_tlx[m].cx[2 * k + 1] = (short)MathRound(MathMax(-30000.0, MathMin(30000.0, (rt[k].low  - ep) / d0 * 100.0)));
        }
     }
  }
//--- 14.116 ثبت مسیر: بالاترین/پایین‌ترین سود (R×100) هر کندل M1 تا پایان همه ترکیب‌ها؛ خروجی خطوط PTH/PTHC/PTHB برای xl_path.py
void PthPush(const int i, const double aT)
  {
   int k = g_tlx[i].pn;
   if(k >= PTH_MAX) { g_tlx[i].ptr = true; return; }
   long mm = ((long)g_tlx[i].pcur - (long)g_tlx[i].pt0) / 60;
   if(mm > 65535) mm = 65535;
   g_tlx[i].pm[k] = (ushort)mm;
   g_tlx[i].ph[k] = (short)g_tlx[i].chi;
   g_tlx[i].pl[k] = (short)g_tlx[i].clo;
   g_tlx[i].pcl[k] = (short)g_tlx[i].lrq;
   g_tlx[i].pa[k] = (short)MathMin(32000.0, MathMax(0.0, aT / _Point));   // 14.134 ATR به پوینت (برای نمادهای غیرطلا)
   g_tlx[i].pn = k + 1;
  }
void PthTick(const int i, const double prof, const datetime bt, const double aT)
  {
   double d0 = g_tlx[i].d0;
   if(d0 <= 0.0 || bt <= 0) return;
   int rq = (int)MathRound(prof / d0 * 100.0);
   if(rq > 30000) rq = 30000;
   if(rq < -30000) rq = -30000;
   if(g_tlx[i].pcur == 0)
     { g_tlx[i].pt0 = bt; g_tlx[i].pcur = bt; g_tlx[i].chi = rq; g_tlx[i].clo = rq; g_tlx[i].lrq = rq; return; }
   if(bt != g_tlx[i].pcur)
     {
      PthPush(i, aT);
      g_tlx[i].pcur = bt; g_tlx[i].chi = rq; g_tlx[i].clo = rq; g_tlx[i].lrq = rq;
      return;
     }
   g_tlx[i].lrq = rq;
   if(rq > g_tlx[i].chi) g_tlx[i].chi = rq;
   if(rq < g_tlx[i].clo) g_tlx[i].clo = rq;
  }
void PthPrint(const int i, const int endf)      // endf: 0 طبیعی | 1 بستن اجباری (جمعه/۱۵روز) | 2 پایان تست (ناتمام)
  {
   if(g_tlx[i].pcur != 0) PthPush(i, MtAtr(g_hAtrTl));
   int id = g_tlx[i].id;
   /*P294*/{if(TsLogAllowed(3,54)) PrintFormat("TrueSMC PTH | id=%d d=%d e=%.5f D=%.5f t0=%s a15=%.5f aT=%.5f cost=%.5f comm=%.5f n=%d end=%d tr=%d tf=%d pt=%.8f sym=%s",
               id, g_tlx[i].dir, g_tlx[i].e0, g_tlx[i].d0, TimeToString(g_tlx[i].pt0, TIME_DATE | TIME_MINUTES), g_tlx[i].a15, g_tlx[i].aT0,
               g_tlx[i].cost0, g_tlx[i].comm, g_tlx[i].pn, endf, (int)g_tlx[i].ptr, (int)PeriodSeconds(InpStructTF), _Point, _Symbol);}
   if(g_tlx[i].ctxN > 0)
     {
      string s = "";
      for(int k = 0; k < g_tlx[i].ctxN; k++) s += StringFormat(" %d:%d", (int)g_tlx[i].cx[2 * k], (int)g_tlx[i].cx[2 * k + 1]);
      /*P294*/{if(TsLogAllowed(3,55)) PrintFormat("TrueSMC PTHC | id=%d t=%s |%s", id, TimeToString(g_tlx[i].ctx0, TIME_DATE | TIME_MINUTES), s);}
     }
   for(int b = 0; b < g_tlx[i].pn; b += 14)
     {
      string s2 = "";
      int e = MathMin(g_tlx[i].pn, b + 14);
      for(int k = b; k < e; k++) s2 += StringFormat(" %d:%d:%d", (int)g_tlx[i].pm[k], (int)g_tlx[i].ph[k], (int)g_tlx[i].pl[k]);
      /*P294*/{if(TsLogAllowed(3,56)) PrintFormat("TrueSMC PTHB | id=%d k=%d a=%d |%s", id, b / 14, (int)g_tlx[i].pa[b], s2);}
      if(InpPthClose)                                                                                   // 14.176 Close هر دقیقه (برای مدل‌سازی خروج با کندل برگشتی)
        {
         string s3 = "";
         for(int k = b; k < e; k++) s3 += StringFormat(" %d", (int)g_tlx[i].pcl[k]);
         /*P294*/{if(TsLogAllowed(3,57)) PrintFormat("TrueSMC PTHK | id=%d k=%d |%s", id, b / 14, s3);}
        }
     }
  }
void TlxFlushRest()                              // پایان تست: مسیر معاملاتی که هنوز تمام نشده‌اند
  {
   for(int i = ArraySize(g_tlx) - 1; i >= 0; i--) PthPrint(i, 2);
  }
void XoFinish(const int i, const double mv, const int endf)
  {
   int n = ArraySize(g_xo);
   if(i < 0 || i >= n) return;
   double R = mv / g_xo[i].D - g_xo[i].commR;
   /*P294*/{if(TsLogAllowed(3,58)) PrintFormat("TrueSMC XLO | id=%d typ=%d a=%d why=%d d=%d hr=%d dow=%d h4=%d h1=%d | R=%.2f mfe=%.2f hold=%d end=%d | D=%.5f e=%.5f a15=%.5f aD=%.5f sp=%.5f | er1=%.2f er4=%.2f dev=%.2f | cst=%.5f aT=%.5f | sym=%s",
               g_xo[i].id, g_xo[i].typ, g_xo[i].a, g_xo[i].why, g_xo[i].dir, g_xo[i].hr, g_xo[i].dow, g_xo[i].h4, g_xo[i].h1,
               R, g_xo[i].hw / g_xo[i].D, (int)((TimeCurrent() - g_xo[i].t0) / 60), endf,
               g_xo[i].D, g_xo[i].e0, g_xo[i].a15, g_xo[i].aD, g_xo[i].sp, g_xo[i].er1, g_xo[i].er4, g_xo[i].dev, g_xo[i].cst, g_xo[i].aTs, _Symbol);}
   if(i != n - 1) g_xo[i] = g_xo[n - 1];
   ArrayResize(g_xo, n - 1);
  }
void XoBar()
  {
   if(!TsResearchOn()) return;
   int n = ArraySize(g_xo);
   if(n == 0) return;
   datetime bt = iTime(_Symbol, PERIOD_M1, 1);
   double h = iHigh(_Symbol, PERIOD_M1, 1), l = iLow(_Symbol, PERIOD_M1, 1), c = iClose(_Symbol, PERIOD_M1, 1);
   if(bt <= 0 || h <= 0.0 || l <= 0.0) return;
   double aT = MtAtr(g_hAtrTl);
   bool fri = MtFriClose();
   for(int i = n - 1; i >= 0; i--)
     {
      if(bt < g_xo[i].tBar) continue;
      int dir = g_xo[i].dir;
      double hp = (dir > 0) ? h - g_xo[i].e0 : g_xo[i].e0 - l;
      if(hp > g_xo[i].hw) g_xo[i].hw = hp;
      if(InpTLActAtr > 0.0 && aT > 0.0 && g_xo[i].hw >= InpTLActAtr * aT)
        {
         double w = g_xo[i].e0 + dir * (g_xo[i].hw - InpTLDistAtr * aT);
         if((w - g_xo[i].vsl) * dir > 0.0) g_xo[i].vsl = w;
        }
      bool hit = (dir > 0) ? (l <= g_xo[i].vsl) : (h >= g_xo[i].vsl);
      if(hit) { XoFinish(i, (g_xo[i].vsl - g_xo[i].e0) * dir, 0); continue; }
      if(g_xo[i].tgt > 0.0 && ((dir > 0) ? (h >= g_xo[i].tgt) : (l <= g_xo[i].tgt))) { XoFinish(i, (g_xo[i].tgt - g_xo[i].e0) * dir, 3); continue; }   // 14.138 رسیدن به تارگت
      if(fri || (TimeCurrent() - g_xo[i].t0 > 15 * 86400)) XoFinish(i, (c - g_xo[i].e0) * dir, 1);
     }
  }
void XoFlush()
  {
   double c = iClose(_Symbol, PERIOD_M1, 1);
   for(int i = ArraySize(g_xo) - 1; i >= 0; i--) XoFinish(i, (c - g_xo[i].e0) * g_xo[i].dir, 2);
  }
void TlxTick()
  {
   if(!TsResearchOn()) return;
   int n = ArraySize(g_tlx);
   if(n == 0) return;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID), ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(bid <= 0.0 || ask <= 0.0) return;
   double aT = MtAtr(g_hAtrTl);
   bool fri = MtFriClose();
   datetime now = TimeCurrent();
   datetime bt = iTime(_Symbol, PERIOD_M1, 0);
   for(int i = n - 1; i >= 0; i--)
     {
      int dir = g_tlx[i].dir;
      double px = (dir > 0) ? bid : ask;
      double prof = (px - g_tlx[i].e0) * dir;
      if(prof > g_tlx[i].hwUsd) g_tlx[i].hwUsd = prof;
      PthTick(i, prof, bt, aT);                                  // 14.116 مسیر قیمت
      bool force = fri || (now - g_tlx[i].t0 > 15 * 86400);
      for(int c = 0; c < TLX_N; c++)
        {
         if(g_tlx[i].done[c]) continue;
         if(force || (px - g_tlx[i].sl[c]) * dir <= 0.0)
           {
            g_tlx[i].done[c] = true;
            g_tlx[i].r[c] = (prof - g_tlx[i].comm) / g_tlx[i].d0;
            g_tlx[i].nopen--;
            continue;
           }
         if(aT <= 0.0) continue;
         int ia = c % TLX_NA, id2 = (c / TLX_NA) % TLX_ND, f = c / (TLX_NA * TLX_ND);
         if(g_tlx[i].hwUsd < g_tlxA[ia] * aT) continue;
         double want = g_tlx[i].e0 + dir * (g_tlx[i].hwUsd - g_tlxD[id2] * aT);
         if(f == 1)
           {
            double fl = g_tlx[i].e0 + dir * g_tlx[i].cost0;
            if((fl - want) * dir > 0.0) want = fl;
           }
         if((want - g_tlx[i].sl[c]) * dir > 0.0) g_tlx[i].sl[c] = want;
        }
      if(g_tlx[i].nopen <= 0)
        {
         string t = "";
         for(int c = 0; c < TLX_N; c++) t += StringFormat(" %.2f", g_tlx[i].r[c]);
         /*P294*/{if(TsLogAllowed(3,59)) PrintFormat("TrueSMC TLX | id=%d d=%d hw=%.2f |%s", g_tlx[i].id, dir, g_tlx[i].hwUsd / g_tlx[i].d0, t);}
         PthPrint(i, force ? 1 : 0);                             // 14.116
         int m2 = ArraySize(g_tlx);
         if(i != m2 - 1) g_tlx[i] = g_tlx[m2 - 1];
         ArrayResize(g_tlx, m2 - 1);
        }
     }
  }
//--- فیلتر رنج (مرحله ۸): کندل‌های ریز تایم‌فریم ساختار نسبت به ATR50 همان تایم‌فریم
bool MtRangeBad()
  {
   if(InpFlRangeK <= 0.0 || InpFlRangeN < 2) return false;
   double a = MtAtr(g_hAtrS);
   if(a <= 0.0) return false;
   double sum = 0.0;
   for(int k = 1; k <= InpFlRangeN; k++)
     {
      double h = iHigh(_Symbol, InpStructTF, k), l = iLow(_Symbol, InpStructTF, k);
      if(h <= 0.0 || l <= 0.0) return false;
      sum += h - l;
     }
   return (sum / InpFlRangeN) < InpFlRangeK * a;
  }
//--- مومنتوم خلاف جهت (مرحله ۱۱): ساختار خلاف جهت ورود + حرکت خالص N کندل اخیر ساختار خلاف جهت ≥ K × ATR50
bool MtMomBad(const int dir)
  {
   if(InpFlMomMode <= 0 || InpFlMomN < 2 || InpFlMomK <= 0.0) return false;
   double a = MtAtr(g_hAtrS);
   CTsmcEngine *E = MtEng();
   if(a <= 0.0 || E == NULL) return false;
   double c1 = iClose(_Symbol, InpStructTF, 1), c0 = iClose(_Symbol, InpStructTF, 1 + InpFlMomN);
   if(c1 <= 0.0 || c0 <= 0.0) return false;
   double mom = (c1 - c0) / a;
   return (E.mTrend == -dir && dir * mom <= -InpFlMomK);
  }
double g_elSig = 0.0, g_elPrevE = 0.0, g_elBalPk = 0.0; datetime g_elBar = 0;   // 14.161 نوسان منحنی سبد
double g_elLed = 0.0, g_elLedRef = 0.0, g_elBase = 0.0, g_elPeak = 0.0;   // 14.132 دفتر سود/زیان همین نماد (چندنمادی)
bool   g_elArm = false;
int    g_elN = 0;
double g_ddHwm = 0.0;                                    // 14.129 اوج بالانس
double MtDdMul()
  {
   if(InpDisableDdBrakes || InpNoLocks || !InpDdThrOn) return 1.0;                          // 14.169
   double b = AccountInfoDouble(ACCOUNT_BALANCE);
   if(b > g_ddHwm) g_ddHwm = b;
   if(g_ddHwm <= 0.0) return 1.0;
   double dd = (1.0 - b / g_ddHwm) * 100.0;
   if(InpDdLin) return MathMax(InpDdLinFloor, 1.0 - dd / MathMax(InpDdLinSpan, 0.1));   // 14.163 خطی
   return (dd > InpDdT2) ? InpDdM2 : (dd > InpDdT1) ? InpDdM1 : 1.0;
  }
double MtEqMul()                                         // 14.166 همراستا با اکوییتی: شناور منفی → حجم کمتر | شناور مثبت/صفر → حجم عادی (بدون تقویت)
  {
   if(InpDisableDdBrakes || InpNoLocks || !InpEqAlign) return 1.0;                          // 14.169
   double b = AccountInfoDouble(ACCOUNT_BALANCE), e = AccountInfoDouble(ACCOUNT_EQUITY);
   if(b <= 0.0 || e >= b) return 1.0;
   double fl = (e - b) / b * 100.0;                                   // درصد منفی
   return MathMax(InpEqAlignFloor, 1.0 + fl / MathMax(InpEqAlignSpan, 0.1));
  }
double MtStreakMul()                                     // 14.163 بعد از N ضرر پیاپی ریسک کم می‌شود
  {
   return (!InpDisableDdBrakes && !InpNoLocks && InpStreakN > 0 && g_stkLoss >= InpStreakN) ? InpStreakMul : 1.0;   // 14.169
  }
double g_cuHwm = 0.0;                                     // 14.177 قله‌ی بالانس برای کوشن
double g_eqBkHwm = 0.0;                                   // 14.280 قله‌ی اکوییتی برای ترمز منحنی سرمایه
double MtEqBrake()                                        // 14.280 ترمز منحنی سرمایه (مستقل از InpNoLocks): افت اکوییتی از قله → ریسک کم تا بازگشت
  {
   if(InpDisableDdBrakes || !InpEqBrakeOn) return 1.0;
   double eq = AccountInfoDouble(ACCOUNT_EQUITY);
   if(eq <= 0.0) return 1.0;
   if(eq > g_eqBkHwm) g_eqBkHwm = eq;
   if(g_eqBkHwm <= 0.0) return 1.0;
   double dd = (1.0 - eq / g_eqBkHwm) * 100.0;
   if(InpEqBrakeDd2 > 0.0 && dd >= InpEqBrakeDd2) return 0.4;
   if(InpEqBrakeDd1 > 0.0 && dd >= InpEqBrakeDd1) return 0.6;
   return 1.0;
  }
double MtCushionMul()                                    // 14.177 ضریب ریسک بر پایه‌ی فاصله‌ی بالانس تا کف حفاظتی (φ·قله)؛ ≤۱، بدون تقویت
  {
   if(InpDisableDdBrakes || !InpCushionOn) return 1.0;
   double b = AccountInfoDouble(ACCOUNT_BALANCE);
   if(b <= 0.0) return 1.0;
   if(g_cuHwm <= 0.0)
     {
      g_cuHwm = b;
      if(!MQLInfoInteger(MQL_TESTER) && GlobalVariableCheck("TSMC_CU_HWM_" + (string)AccountInfoInteger(ACCOUNT_LOGIN)))
         g_cuHwm = MathMax(b, GlobalVariableGet("TSMC_CU_HWM_" + (string)AccountInfoInteger(ACCOUNT_LOGIN)));
     }
   if(b > g_cuHwm)
     {
      g_cuHwm = b;
      if(!MQLInfoInteger(MQL_TESTER)) GlobalVariableSet("TSMC_CU_HWM_" + (string)AccountInfoInteger(ACCOUNT_LOGIN), g_cuHwm);
     }
   double phi = MathMin(MathMax(InpCushionPhi, 0.0), 0.99);
   double m = ((b - phi * g_cuHwm) / b) / (1.0 - phi);
   return MathMin(1.0, MathMax(MathMin(MathMax(InpCushionMin, 0.0), 1.0), m));
  }
bool MtDlBlocked()                                       // 14.163 سقف زیان روزانه (روز سرور)
  {
   if(InpNoLocks || InpDayLossR <= 0.0) return false;                // 14.169
   MqlDateTime tm; TimeToStruct(TimeCurrent(), tm);
   int day = tm.year * 400 + tm.day_of_year;
   if(day != g_dlDay) { g_dlDay = day; g_dlR = 0.0; }
   return g_dlR <= -InpDayLossR;
  }
double g_mtCarry = 0.0, g_mtCarryNew = -1.0;   // 14.152 باقی‌مانده‌ی ریسک (پول) برای معامله‌ی بعدی
bool g_mtForcedMin = false;                // 14.152 حجم آخر = حداقل حجم اجباری
double g_mtBank = 0.0, g_mtBankNew = -1.0;  // 14.154 بانک ریسک (پول)
bool g_mtSmall = false;                    // 14.155 حالت حساب کوچک فعال است (آخرین MtLot)
double g_mtRiskNom = 0.0;                   // 14.154 ریسک هدف (پول) آخرین محاسبه‌ی MtLot
bool g_mtBankSkip = false;                 // 14.154 این نامزد فقط به‌خاطر نرسیدن ریسک به حداقل حجم رد شد
bool MtCentAcct()                          // 14.155 حساب سنت؟ (ارز حساب مثل USC/EUC یا حرف کوچک c یا کلمه‌ی CENT)
  {
   string cur = AccountInfoString(ACCOUNT_CURRENCY), u = cur;
   StringToUpper(u);
   if(u == "USC" || u == "EUC" || u == "GBC" || u == "JPC" || u == "AUC" || u == "CHC" || StringFind(u, "CENT") >= 0) return true;
   int n = StringLen(cur);
   return (n == 3 && StringGetCharacter(cur, 2) == 'c');
  }
bool MtSmallMode()                         // 14.155 بالانس ≤ حد و حساب سنت نیست
  {
   return InpSmallAuto && AccountInfoDouble(ACCOUNT_BALANCE) <= InpSmallBal && !MtCentAcct();
  }
double MtLot(const double e, const double sl, double &riskM, const int role = 0)
  {
   // R7 all new entries: same configured percent of current balance. Role is audit-only.
   // Do not consume/reset old carry or bank; do not force minimum or split into risk stages.
   g_mtForcedMin=false;g_mtSmall=false;g_mtCarryNew=-1.0;g_mtBankNew=-1.0;g_mtBankSkip=false;
   double factor117=Ts117SizeFactor();
   double budget=TsEntryBudget7()*factor117;g_mtRiskNom=budget;riskM=0;
   if(TsLogAllowed(1) && TsEntryIndex55(g_entryScope55) && g_entry55[g_entryScope55].typ==6)
      PrintFormat("TrueSMC SCENARIO117_SIZE | entry=%d factor=%.2f basePct=%.4f budget=%.4f revision=%I64d",g_entryScope55,factor117,InpMtRisk,budget,g117Revision);
   double tick=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   double tv=MathMax(SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE),SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE_LOSS));
   if(!MathIsValidNumber(e) || !MathIsValidNumber(sl) || e<=0 || sl<=0 || e==sl
      || !MathIsValidNumber(tick) || !MathIsValidNumber(tv) || tick<=0 || tv<=0 || budget<=0) return 0;
   double per=MathAbs(e-sl)/tick*tv+MathMax(0.0,InpRkCommLot);
   double mx=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double v=TsRiskBudgetVolume(mx,budget,per,SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP),SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN),mx);
   riskM=v*per;
   if(TsLogAllowed(1) && TsEntryIndex55(g_entryScope55) && g_entry55[g_entryScope55].typ==6)
      PrintFormat("TrueSMC SCENARIO117_SIZE_RESULT | entry=%d factor=%.2f perLot=%.4f lot=%.8f actualRisk=%.4f",g_entryScope55,factor117,per,v,riskM);
   if(TsLogAllowed(1,501)) PrintFormat("TrueSMC R7_SIZE | role=%d basis=CURRENT_BALANCE balance=%.4f targetPct=%.4f budget=%.4f entry=%.8f realSL=%.8f perLotInclCost=%.4f lot=%.8f plannedRisk=%.4f roleStageContextScaling=OFF round=DOWN",role,AccountInfoDouble(ACCOUNT_BALANCE),InpMtRisk,budget,e,sl,per,v,riskM);
   return v;
  }
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_ZoneOwner.mqh>
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_MajorChExit.mqh>
int MtEntry291Why(const int dir,const double distance,const bool bypassStrategy=false);

void MtDraw(const int id, const bool buy, const double e0, const double sl, const double tp, const string txt, const bool taken)
  {
   if(!TsTesterUi()) return;
   if(!InpMtDraw || (!taken && !InpShowRejected)) return;
   datetime t = TimeCurrent();
   string base = "TSEA_MT_" + IntegerToString(id);
   color cA = taken ? (buy ? clrDodgerBlue : clrOrangeRed) : clrSilver;
   ObjectCreate(0, base + "_a", buy ? OBJ_ARROW_BUY : OBJ_ARROW_SELL, 0, t, e0);
   ObjectSetInteger(0, base + "_a", OBJPROP_COLOR, cA);
   ObjectSetInteger(0, base + "_a", OBJPROP_WIDTH, taken ? 2 : 1);
   ObjectSetString(0, base + "_a", OBJPROP_TOOLTIP, txt);
   if(!taken) return;
   datetime t2 = t + 4 * 3600;
   ObjectCreate(0, base + "_sl", OBJ_TREND, 0, t, sl, t2, sl);
   ObjectSetInteger(0, base + "_sl", OBJPROP_COLOR, clrRed);
   ObjectSetString(0, base + "_sl", OBJPROP_TOOLTIP, "Exact fixed broker SL; no extra ticks or widening");
   ObjectSetInteger(0, base + "_sl", OBJPROP_STYLE, STYLE_DOT);
   ObjectSetInteger(0, base + "_sl", OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, base + "_sl", OBJPROP_BACK, true);
   if(tp > 0.0)
     {
      ObjectCreate(0, base + "_tp", OBJ_TREND, 0, t, tp, t2, tp);
      ObjectSetInteger(0, base + "_tp", OBJPROP_COLOR, clrLimeGreen);
      ObjectSetString(0, base + "_tp", OBJPROP_TOOLTIP, "Reference / virtual profit target only - NOT a broker TP");
      ObjectSetInteger(0, base + "_tp", OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, base + "_tp", OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, base + "_tp", OBJPROP_BACK, true);
     }
   ObjectCreate(0, base + "_t", OBJ_TEXT, 0, t, e0);
   ObjectSetString(0, base + "_t", OBJPROP_TEXT, "  " + txt);
   ObjectSetInteger(0, base + "_t", OBJPROP_COLOR, cA);
   ObjectSetInteger(0, base + "_t", OBJPROP_FONTSIZE, 8);
   ObjectSetInteger(0, base + "_t", OBJPROP_ANCHOR, ANCHOR_LEFT);
  }

//--- ارسال سفارش مارکت؛ خروجی: شماره پوزیشن (0 = ناموفق)
int g_mtLastSendWhy=0;
ulong MtSend(const bool buy, const double lot, const double sl, const double tp, const string cm, const double plannedTarget377=0.0)
  {
   g_mtLastSendWhy=0;
   if(!g_exactReady377 || !TsExactSame377(sl,g_exactSL377) || !TsExactSame377(tp,g_exactTP377))
     {g_mtLastSendWhy=68;return 0;}
   bool strategyBypass5=g_exactReady377 && TsExactStrategyReceipt5(g_pePermit);
   if(!strategyBypass5 && !ChOriginAllowed357(InpChOriginOnly,g_chOrigin357)) { g_chBlocked357++;g_mtLastSendWhy=68;return 0; } //357 final AUTO send boundary
   double executable=SymbolInfoDouble(_Symbol,buy?SYMBOL_ASK:SYMBOL_BID);
   if(!MathIsValidNumber(executable) || !MathIsValidNumber(sl) || executable<=0.0 || sl<=0.0 || (executable-sl)*(buy?1:-1)<=0.0) { g_mtLastSendWhy=17;return 0; }
   if(strategyBypass5) g_chStage377="FINAL_QUOTE";
   g_mtLastSendWhy=MtEntry291Why(buy?1:-1,MathAbs(executable-sl),strategyBypass5);
   if(g_mtLastSendWhy!=0) return 0;
   if(strategyBypass5) g_chStage377="ACCOUNT_CYCLE_OR_SCHEDULE";
   if(!TsAutoEntryAllowed()) { g_mtLastSendWhy=68;return 0; }
   g_mtLastSendWhy=strategyBypass5?0:AxEntryWhy(MathAbs(executable-sl));
   if(g_mtLastSendWhy!=0) return 0;
   double sendLot=TsEntryRiskLot(lot,executable,sl); // fresh executable price; every AUTO MtSend path
   if(sendLot<=0) {g_mtLastSendWhy=8;return 0;}
   uint rc = 0;
   // EXACT2: pass fixed exact real broker SL and TP. No naked fallback.
   double initialServerSL=sl; // exact broker SL, never a sizing-only zero
   /*P294*/{if(TsLogAllowed(2,60)) PrintFormat("TrueSMC MT_OPEN_POLICY | legacyNoInitialSLInput=%d referenceSL=%.5f callerRequestedSL=%.5f effectiveSL=SEE_TRADE_SL362_SEND lot=%.4f cm=%s | sym=%s",(int)InpNoInitialSL,sl,initialServerSL,lot,cm,_Symbol);}
   bool ok = TsGuardedAutoMarket(g_mt, buy, sendLot, initialServerSL, tp, cm, sl, rc, plannedTarget377);   //377 planned target is distinct from caller-suppressed execution/virtual TP
   if(!ok || (rc != TRADE_RETCODE_DONE && rc != TRADE_RETCODE_DONE_PARTIAL))
     {
      /*P294*/{if(rc!=0 && TsLogAllowed(0,61)) PrintFormat("TrueSMC MT | send fail rc=%u brokerResultValid=%d (rc0=LOCAL_NO_REQUEST)",rc,(int)(rc!=0));}
      return 0;
     }
   ulong deal = g_mt.ResultDeal(), tk = 0;
   if(HistoryDealSelect(deal)) tk = (ulong)HistoryDealGetInteger(deal, DEAL_POSITION_ID);
   if(tk == 0) tk = g_mt.ResultOrder();
   if(TsLogAllowed(1,373)) PrintFormat("TrueSMC CH_ORIGIN357_FILL | enabled=%d origin=%d ticket=%I64u cm=%s",(int)InpChOriginOnly,g_chOrigin357,tk,cm);
   TsRememberTarget(tk,tp); // range/fixed TP becomes virtual and net-profit guarded
   return tk;
  }

//+------------------------------------------------------------------+
//| نامزد ورود: قوانین → (ورود) → ثبت در آزمایشگاه خروج                 |
//+------------------------------------------------------------------+
//  typ: 1 EX | 2 MPL | 3 DP | 4 فلیپ (لمس) | 5 SCOB M15 | 6 SCOB M1 | 7 چاک ماژور M1 ماشه‌دار | 8 سشن | 9 PD | 10 فیبو (14.79: نوع 11 و 12 نقدینگی کلاسیک و خط روند حذف شد)
//--- شروع زمینه: تارگت ساختار M15 + سطح Failed (لبه دور ناحیه یا اکستریم نقدینگی)
int  g_mtLastDir = 0;        // 14.140 آخرین جهت زمینه (برای تشخیص عوض‌شدن جهت با چاک مادر)
datetime g_mtFlipT = 0;
void MtCloseCounter(const int newDir, const datetime before = 0)   // بستن همه‌ی معاملات این نماد که خلاف جهت جدید زمینه‌اند
  {
   if(InpPeOn && InpPeHedge) return; // 14.288 opposite positions have independent lifecycles; do NOT close on direction events
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)(InpMagic + 11)) continue;
      if(StringFind(PositionGetString(POSITION_COMMENT), "MT:11:") == 0) continue;   // 14.174 معاملات سویپ رنج به جهت ماژور وابسته نیستند
      if(before > 0 && (datetime)PositionGetInteger(POSITION_TIME) >= before) continue;   // 14.263 شبکه‌ی ایمنی: فقط معاملاتی که قبل از چاک ماژور باز شده‌اند
      long ty = PositionGetInteger(POSITION_TYPE);
      if((newDir > 0 && ty == POSITION_TYPE_SELL) || (newDir < 0 && ty == POSITION_TYPE_BUY))
        {
         bool ok = TsClose(g_mt,tk);
         /*P294*/{if(TsLogAllowed(2,62)) PrintFormat("TrueSMC MT | جهت عوض شد → بستن معامله خلاف جهت #%I64u | %s", tk, ok ? "ok" : "خطا");}
        }
     }
  }
int g_mtMajDir = 0; datetime g_mtMajT = 0;   // 14.263 جهت و زمان آخرین چاک ماژور تایم‌فریم ورود
void MtCloseOppPositions(const int newDir, const string reason)
  {
   if(InpPeOn && InpPeHedge) return; // 14.288 opposite positions have independent lifecycles; do NOT close on direction events
   if(newDir == 0) return;
   for(int i=PositionsTotal()-1; i>=0; i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      long mg=PositionGetInteger(POSITION_MAGIC);
      if(mg!=(long)(InpMagic+11) && mg!=(long)InpMagic) continue;
      long ty=PositionGetInteger(POSITION_TYPE);
      bool opposite=(newDir>0 && ty==POSITION_TYPE_SELL) || (newDir<0 && ty==POSITION_TYPE_BUY);
      if(opposite)
        {
         bool ok=TsClose(g_mt,tk);
         /*P294*/{if(TsLogAllowed(2,63)) PrintFormat("TrueSMC EXIT-CH | %s → بستن معامله خلاف جهت #%I64u | %s", reason, tk, ok?"ok":"خطا");}
        }
     }
  }
void MtMajClose(const int dir)   // 14.263 تنها مسیر بستن معاملات با تغییر جهت: چاک ماژور مخالف (مینور/ساب‌مینور/اسکوب/BOS هرگز نمی‌بندند)
  {
   if(dir == 0) return;
   g_mtMajDir = dir; g_mtMajT = TimeCurrent(); g_mtFlipT = TimeCurrent();
   MtCloseOppPositions(dir, "چاک ماژور مخالف تایم‌فریم ورود");
   if(InpKidCounter || InpDirFlipClose) MtCloseCounter(dir);
  }
ulong g_mtMotherTk = 0;   // 14.82 بلیت معامله مادر (چاک ماشه‌دار ۱ دقیقه)؛ با بسته‌شدنش همه ورودهای زمینه بسته می‌شوند
void MtGovCloseAll();
bool g_mtUndet = false;   // 14.81 ناحیه منبع Failed شده و هنوز چاک ماژور ۱ دقیقه رخ نداده = جهت نامشخص، ورود SCOB/لمس ممنوع
int  g_mtSoft = 0;        // 14.143 جهت آخرین زمینه (مادر) که تمام شد؛ اسکوب‌ها (بچه‌ها) تا چاک ماشه‌دار بعدی با همین جهت کار می‌کنند
int  g_mtSoftN = 0;       // 14.143 تعداد نامزد/ورودی که با جهت نرم بررسی شد (آمار)
bool g_mtMomFlip = false;    // 14.148 مادر فعلی از ماشه‌ی فلیپ‌زون است (سقف استاپ بزرگ‌تر)
int g_mtChAny = 0;      // 14.254 جهت آخرین چاک هر سطح (ماژور/مینور/ساب‌مینور) تایم‌فریم ورود؛ 0 = هنوز چاکی دیده نشده
int g_mtMiLast = 0, g_mtSiLast = 0;   // 14.254 آخرین جهت غیرصفر ساختار مینور / ساب‌مینور تایم‌فریم ورود
int g_mtKdLast = 0;       // 14.145 آخرین جهت ساختار ماژور تایم‌فریم ورود که دیده شد
int MtKD()                // 14.270 جهت اسکوب‌ها/اوردرهای معلق = Big Picture روزانه؛ تایم‌فریم ورود حق تغییر زمینه را ندارد
  {
   return MtBigPictureDir();
  }
bool g_mtFailZ = false;   // 14.81 منبع زمینه ناحیه است (Failed با سایه) یا نقدینگی (Failed با Close)
void MtCtxSet(const int dir, const double failLv, const double org, const bool zone = true, const bool majClose = false)
  {
   if(majClose) MtMajClose(dir);                                   // 14.263 فقط چاک ماژور ماشه‌دار معاملات خلاف جهت را می‌بندد (SCOB مادر دیگر نمی‌بندد)
   else if(g_mtLastDir != dir) g_mtFlipT = TimeCurrent();
   g_mtLastDir = dir;
   g_mtFailZ = zone;
   if(g_mtCtx != dir) g_mtCtxN = 0;                         // 14.113 زمینه تازه: شمارنده صفر
   g_mtCtx = dir;
   g_mtOrg = org;
   g_mtSoft = dir;                                         // 14.143
   g_mtFailL = failLv;
   g_mtTgtL = ManTarget(0, dir > 0);
   MtLegSync();
   /*P294*/{if(TsLogAllowed(2,64)) PrintFormat("TrueSMC MT | زمینه %s | تارگت %s | Failed %s", dir > 0 ? "خرید" : "فروش", DoubleToString(g_mtTgtL, _Digits), DoubleToString(failLv, _Digits));}
  }
void MtPendClearAll(const string why);
bool MtHoldFree() { return (InpNoLocks || (InpTLMode == 2 && !InpHoldCaps)); }   // 14.165 حالت نگهداری بدون سقف‌های بستن سبد
void MtCtxEnd(const string why)
  {
   // 14.270 زمینه فقط با تغییر Big Picture روزانه عوض می‌شود؛ رویدادهای تایم‌فریم ورود، Failed، تارگت یا بسته‌شدن مادر آن را پایان نمی‌دهند.
   if(g_mtCtx != 0)
      /*P294*/{if(TsLogAllowed(2,65)) PrintFormat("TrueSMC MT | حفظ زمینه روزانه %s؛ رویداد غیرروزانه نادیده گرفته شد: %s", g_mtCtx > 0 ? "خرید" : "فروش", why);}
  }
//--- 14.79 سقف (خرید) / کف (فروش) ساختار یک موتور؛ لگ باز هم‌جهت = اکستریم همان لگ (همان منطق ManTarget)
CTsmcEngine *ExactOwner377(const int kind,const int level)
  {
   CChain *chain=kind==0?gChA:gChB;if(chain==NULL) return NULL;
   if(level==0) return chain.Maj();if(level==1) return chain.mi;if(level==2) return chain.si;
   return NULL;
  }
double ExactStructureStop377(CTsmcEngine *owner,const bool buy)
  {
   if(owner==NULL || !(buy?owner.mLOn:owner.mHOn)) return 0;
   double boundary=buy?owner.mL:owner.mH;
   return (!IsNa(boundary) && TsExactPositive377(boundary))?boundary:0;
  }
double ExactStructureTarget377(CTsmcEngine *owner,const bool buy)
  {
   if(owner==NULL || !(buy?owner.mHOn:owner.mLOn)) return 0;
   double boundary=buy?owner.mH:owner.mL;
   return (!IsNa(boundary) && TsExactPositive377(boundary))?boundary:0;
  }
// CH6 and53 FLIP return: opposite high/low of exact native owner, including its open leg.
// Called live at the entry instant; CopyRates shift0 supplies only the observed HTF prefix.
// Never query a completed historical HTF candle to reconstruct its earlier intrabar extreme.
double ChOwnerTarget6(CTsmcEngine *owner,const bool buy,const datetime asof,string &mode)
  {
   mode="OWNER_OR_TIME_UNAVAILABLE";
   if(owner==NULL || asof!=TimeCurrent() || PeriodSeconds(owner.tf)<=0) return 0;
   int last=owner.cur;
   if(last<0 || last>=ArraySize(owner.T) || owner.T[last]+PeriodSeconds(owner.tf)>asof) return 0;
   bool openLeg=buy?(owner.mTrend==1 && !owner.mHOn):(owner.mTrend==-1 && !owner.mLOn);
   if(!openLeg)
     {
      mode="CONFIRMED_OWNER_LEVEL";
      return ExactStructureTarget377(owner,buy); // same layer only, no alternate target
     }
   mode="OPEN_OWNER_EXTREME_UNAVAILABLE";
   if(owner.exBar<0 || owner.exBar>last || !TsExactPositive377(owner.exLvl) || IsNa(owner.exLvl)) return 0;
   if(!Ts71Live((int)owner.tf)) {mode="OPEN_OWNER_LAST_EFFECTIVE_EXTREME_INSIDE71";return owner.exLvl;}
   MqlRates observed[];
   if(CopyRates(_Symbol,owner.tf,0,1,observed)!=1 || ArraySize(observed)!=1) {mode="LIVE_HTF_PREFIX_UNAVAILABLE";return 0;}
   if(observed[0].time>asof || observed[0].time<owner.T[last]
      || observed[0].time+PeriodSeconds(owner.tf)<=asof
      || !TsExactPositive377(observed[0].high) || !TsExactPositive377(observed[0].low)
      || observed[0].high<observed[0].low) {mode="INVALID_OR_NONCURRENT_HTF_PREFIX";return 0;}
   mode="OPEN_OWNER_LEG_ASOF_ENTRY";
   return buy?MathMax(owner.exLvl,observed[0].high):MathMin(owner.exLvl,observed[0].low);
  }
//54 Flip target belongs to its frozen pre-contact departure, not a later live leg.
double TsScobTarget53(CTsmcEngine *owner,const bool buy,const int src,string &mode,const int source54=-1)
  {
   mode="CONFIRMED_OWNER_LEVEL";
   if(src!=2)
     {
      double target=ExactStructureTarget377(owner,buy);
      if(TsExactPositive377(target)) return target;
      //55 Same-owner open leg AS OF this native confirmation, then frozen in receipt.
      return ChOwnerTarget6(owner,buy,TimeCurrent(),mode);
     }
   mode="FROZEN_FLIP_DEPARTURE54_OR_EXPIRED";
   if(owner==NULL || !TsScFlip54(source54)) return 0;
   int c=g_scSources47[source54].context;
   if(c<0 || c>=ArraySize(g_scOwners47) || g_scOwners47[c].engine!=owner || g_scSources47[source54].dir!=(buy?1:-1)) return 0;
   return TsScFlipTarget54(source54); // zero/missing/hit: reject, NO confirmed/live target fallback
  }
double MtStructTg(CTsmcEngine *E, const bool buy)
  {
   if(E == NULL) return 0.0;
   double t = NA_D;
   if(buy) t = (E.mTrend == 1 && !E.mHOn && !IsNa(E.exLvl)) ? E.exLvl : E.mH;
   else    t = (E.mTrend == -1 && !E.mLOn && !IsNa(E.exLvl)) ? E.exLvl : E.mL;
   return IsNa(t) ? 0.0 : NormalizeDouble(t, _Digits);
  }
//--- 14.79 نزدیک‌ترین ناحیه روبرو (EX / DP / ENG / فلیپ) روی همه ساختارهای تایم‌فریم ساختار و بالاتر؛ 0 = راه باز
double MtObsZone(const bool buy, const double e, string &lab)
  {
   lab = "";
   if(gChA == NULL) return 0.0;
   double mind = MinTpDist(), best = 0.0;
   CTsmcEngine *L[]; int add = 0;
   ArrayResize(L, 3 + 3 * gChA.n);
   L[add++] = gChA.Maj(); L[add++] = gChA.mi; L[add++] = gChA.si;
   for(int k = 0; k < gChA.n; k++) { L[add++] = gChA.e[k]; L[add++] = gChA.m[k]; L[add++] = gChA.s[k]; }
   for(int j = 0; j < add; j++)
     {
      if(L[j] == NULL) continue;
      string lb = "";
      double v = ObsOne(L[j], buy, e, mind, lb, L[j].tfNm, true);
      if(v > 0.0 && (best == 0.0 || (buy ? v < best : v > best))) { best = v; lab = lb; }
     }
   return best;
  }
//--- 14.79 تارگت ساختاری:
//    ۱) سقف/کف خود ساختاری که ستاپ را ساخت (SCOB M15 = سطح خودش | SCOB M1 = سطح خودش روی M1 | چاک M1 = ساختار ماژور M15 | سشن/PD/فیبو = تارگت خودشان)
//       اگر سطح خودش معتبر نبود (پشت ورود)، سطح‌های بالاتر همان زنجیره به ترتیب
//    ۲) اگر در مسیر تا آن تارگت ناحیه روبرو هست، تارگت = همان ناحیه
//    ۳) هیچ‌کدام نبود = 0 (ورود رد می‌شود)
double MtTgtX(const int typ, const int kind, const int a, const bool buy, const double e0, const double fixT, string &lab)
  {
   double own = 0.0;
   lab = "";
   if(typ >= 8) { own = fixT; lab = "own-fix"; }
   else
     {
      CChain *ch = (typ == 6 || (InpPeOn && typ == 4 && kind == 1)) ? gChB : gChA;
      int lv = (typ == 5 || typ == 6 || (InpPeOn && typ >= 1 && typ <= 4)) ? a : 0;
      if(ch != NULL)
         for(int q = lv; q >= 0 && own == 0.0; q--)
           {
            CTsmcEngine *E = (q == 0) ? ch.Maj() : (q == 1) ? ch.mi : ch.si;
            double t = MtStructTg(E, buy);
            if(t > 0.0 && (t - e0) * (buy ? 1.0 : -1.0) > MinTpDist()) { own = t; lab = StringFormat("own-L%d", q); }
           }
     }
   string ol = "";
   double ob = MtObsZone(buy, e0, ol);
   if(ob > 0.0 && (own <= 0.0 || (buy ? ob < own : ob > own)))
     {
      lab = "obs " + ol;
      return NormalizeDouble(ob, _Digits);
     }
   return own;
  }

//--- 14.237 تعداد معامله‌های باز این اکسپرت (همه‌ی نمادها)؛ پله‌های ورود پله‌ای/اضافه‌شده که کامنت یکسان دارند یک معامله حساب می‌شوند
int MtOpenTrades()
  {
   string keys[]; int n = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)(InpMagic + 11)) continue;
      string cm = PositionGetString(POSITION_COMMENT);
      string k = (cm == "") ? IntegerToString((long)tk) : PositionGetString(POSITION_SYMBOL) + "|" + cm;
      bool f = false;
      for(int j = 0; j < n; j++)
         if(keys[j] == k) { f = true; break; }
      if(!f) { ArrayResize(keys, n + 1); keys[n] = k; n++; }
     }
   return n;
  }
//--- 14.132 ریسک باز مجموع همه‌ی نمادها/نمونه‌های اکسپرت (دلار، تا استاپ فعلی؛ استاپ در سود = صفر)
double MtPfRisk()
  {
   double s = 0.0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)(InpMagic + 11)) continue;
      string sy = PositionGetString(POSITION_SYMBOL);
      double sl = PositionGetDouble(POSITION_SL), op = PositionGetDouble(POSITION_PRICE_OPEN), vol = PositionGetDouble(POSITION_VOLUME);
      double tv = SymbolInfoDouble(sy, SYMBOL_TRADE_TICK_VALUE), ts = SymbolInfoDouble(sy, SYMBOL_TRADE_TICK_SIZE);
      if(sl <= 0.0 || tv <= 0.0 || ts <= 0.0) continue;
      double dir = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) ? 1.0 : -1.0;
      double dist = (op - sl) * dir;
      if(dist > 0.0) s += dist / ts * tv * vol;
     }
   return s;
  }
bool MtHrLow()
  {
   if(!InpHrLowOn) return false;
   MqlDateTime tm; TimeToStruct(TimeCurrent(), tm);
   return (tm.hour >= InpHrLoA && tm.hour < InpHrLoB) || (tm.hour >= InpHrLo2A && tm.hour < InpHrLo2B);
  }
//--- 14.95 ریسک باز فعلی (دلار) گروه مادر/بچه: فقط معاملاتی که هنوز پارشال 1R نشده‌اند (بعد از پارشال بدترین حالت صفر است)؛ سشن/PD/فیبو شمرده نمی‌شوند
double MtOpenRisk()
  {
   double s = 0.0;
   for(int i = ArraySize(g_mtP) - 1; i >= 0; i--)
      if(g_mtP[i].typ < 8 && !g_mtP[i].part && PositionSelectByTicket(g_mtP[i].tk)) s += g_mtP[i].riskM;
   return s;
  }
//--- 14.138 تارگت بچه‌ها: سقف/کف مقابل ساختار ماژور تایم‌فریم ورود (نه تایم‌فریم ساختار)
double MtKidTg(const bool buy)
  {
   CTsmcEngine *E1 = (gChB != NULL) ? gChB.Maj() : NULL;
   return MtStructTg(E1, buy);
  }
double MtPbRR(const bool buy, const double e, const double sl)   // 14.244 ریوارد (۱:N) از قیمت e تا تارگت ساختار M15، نسبت به حدضرر
  {
   double tg = MtStructTg(MtEng(), buy), dd = MathAbs(e - sl);
   int d = buy ? 1 : -1;
   if(tg <= 0.0 || dd <= 0.0 || (tg - e) * d <= 0.0 || (e - sl) * d <= 0.0) return 0.0;
   return MathAbs(tg - e) / dd;
  }
bool MtScAllowed(const int a)       // 14.137 M1: فقط ماژور | بالاتر از M1: ماژور + مینور + ساب‌مینور
  {
   bool hi = (PeriodSeconds(InpEntryTF) > 60);
   return (a == 0) || (a == 1 && InpMtMinorKid && hi) || (a == 2 && InpMtSubKid && hi);
  }
//+------------------------------------------------------------------+
//| 14.168 XLG: ویژگی‌های گراف برای هر نامزد (هم‌راستایی تایم‌فریم‌ها، موقعیت پرمیوم/دیسکانت، فاصله تا نقدینگی‌ها، سوییپ، مومنتوم، ساختار، حالت ریسک)
//|           فاصله‌ها بر حسب ATR15 و علامت‌دار نسبت به جهت معامله: مثبت = نقدینگی جلوی معامله، منفی = پشت معامله
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| 14.174 کانال رنج (M15) و استراتژی آزمایشی سویپ سقف/کف (نوع 11)       |
//|  رنج: پنجره‌ی InpRgBars کندل M15 (بعد از InpRgSweepBars کندل اخیر)؛ عرض بین کف/سقف ضریبی از ATR15؛  |
//|  جابه‌جایی خالص کم؛ هر دو لبه حداقل InpRgMinTouch بار لمس شده.                                    |
//+------------------------------------------------------------------+
bool MtExt(const int typ, const bool buy, const double sl, const double tp);   // پیش‌اعلان
datetime g_rgLastT = 0; double g_rgLastLvl = 0.0; int g_rgLastDir = 0;
int g_rgPdir = 0; double g_rgPext = 0.0, g_rgPlvl = 0.0, g_rgPhh = 0.0, g_rgPll = 0.0; datetime g_rgPt = 0;   // 14.175 سویپ دیده‌شده و منتظر تأیید چاک تایم‌فریم ورود
ENUM_TIMEFRAMES RgTF() { return (InpRgTF == PERIOD_CURRENT) ? InpStructTF : InpRgTF; }                  // 14.175 رنج در تایم‌فریم ساختار
double RgAtr(const ENUM_TIMEFRAMES tf)                                                                    // میانگین TR ۱۴ کندل بسته‌ی تایم‌فریم رنج
  {
   double s = 0.0; int c = 0;
   for(int k = 1; k <= 14; k++)
     {
      double h = iHigh(_Symbol, tf, k), l = iLow(_Symbol, tf, k), pc = iClose(_Symbol, tf, k + 1);
      if(h <= 0.0 || l <= 0.0 || pc <= 0.0) continue;
      s += MathMax(h - l, MathMax(MathAbs(h - pc), MathAbs(l - pc))); c++;
     }
   return (c > 0) ? s / c : 0.0;
  }
bool RgFind(double &hh, double &ll, double &a15)
  {
   hh = 0.0; ll = 0.0;
   ENUM_TIMEFRAMES tf = RgTF();
   a15 = RgAtr(tf);
   if(a15 <= 0.0 || InpRgBars < 8) return false;
   int s0 = InpRgSweepBars + 1, n = InpRgBars;
   double hi[], lo[], cl[];
   ArraySetAsSeries(hi, true); ArraySetAsSeries(lo, true); ArraySetAsSeries(cl, true);
   if(CopyHigh(_Symbol, tf, s0, n, hi) != n || CopyLow(_Symbol, tf, s0, n, lo) != n || CopyClose(_Symbol, tf, s0, n, cl) != n) return false;
   hh = hi[ArrayMaximum(hi, 0, n)]; ll = lo[ArrayMinimum(lo, 0, n)];
   double w = hh - ll;
   if(w < InpRgMinW * a15 || w > InpRgMaxW * a15) return false;
   if(MathAbs(cl[0] - cl[n - 1]) > InpRgMaxDisp * w) return false;            // رونددار نباشد
   int tT = 0, tB = 0, lastT = -99, lastB = -99, gap = MathMax(2, n / 24);
   for(int k = 0; k < n; k++)
     {
      if(hi[k] >= hh - 0.12 * w && k - lastT >= gap) { tT++; lastT = k; }
      if(lo[k] <= ll + 0.12 * w && k - lastB >= gap) { tB++; lastB = k; }
     }
   return (tT >= InpRgMinTouch && tB >= InpRgMinTouch);
  }
void RgFire(const int dir, const double ext, const double lvl, const double hh, const double ll, const double a15)
  {
   double w = hh - ll, cst = MtCost();
   double e0 = (dir > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_ASK) : SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double sl = (dir > 0) ? ext - InpRgSlAtr * a15 - cst : ext + InpRgSlAtr * a15 + cst;
   double tp = (dir > 0) ? ll + InpRgTpFrac * w : hh - InpRgTpFrac * w;
   if(tp <= 0.0 || (tp - e0) * dir <= 0.0 || (e0 - sl) * dir <= 0.0) return;
   double rr = MathAbs(tp - e0) / MathAbs(e0 - sl);
   if(rr < InpRgMinRR) return;
   g_rgLastDir = dir; g_rgLastLvl = lvl; g_rgLastT = TimeCurrent(); g_rgPdir = 0;
   /*P294*/{if(TsLogAllowed(2,66)) PrintFormat("TrueSMC RG | سویپ %s رنج %s | سقف %.2f کف %.2f عرض %.1fATR | اکستریم %.2f | ورود %.2f SL %.2f TP %.2f RR %.2f تأیید=%d | sym=%s", dir < 0 ? "سقف" : "کف", TfName(RgTF()), hh, ll, w / a15, ext, e0, sl, tp, rr, (int)InpRgConf, _Symbol);}
   MtExt(11, dir > 0, sl, tp);
  }
void RgScan()
  {
   if(!InpRgOn) return;
   for(int i = ArraySize(g_mtP) - 1; i >= 0; i--)
      if(g_mtP[i].typ == 11 && PositionSelectByTicket(g_mtP[i].tk)) return;      // هم‌زمان فقط یک معامله‌ی رنج
   // --- مرحله‌ی تأیید: سویپ قبلاً دیده شده؛ چاک ماژور تایم‌فریم ورود هم‌جهت معامله بعد از سویپ
   if(g_rgPdir != 0)
     {
      if(TimeCurrent() - g_rgPt > (datetime)(InpRgConfH * 3600)) { g_rgPdir = 0; }
      else
        {
         double e = (g_rgPdir > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_ASK) : SymbolInfoDouble(_Symbol, SYMBOL_BID);
         bool broke = (g_rgPdir < 0 && e > g_rgPext) || (g_rgPdir > 0 && e < g_rgPext);                 // اکستریم سویپ شکسته شد: سویپ نبود، بریک‌اوت بود
         if(broke) { g_rgPdir = 0; }
         else if(g_mtKdLast == g_rgPdir && g_mtFlipT > g_rgPt) { double a = RgAtr(RgTF()); RgFire(g_rgPdir, g_rgPext, g_rgPlvl, g_rgPhh, g_rgPll, a); return; }
        }
     }
   double hh, ll, a15;
   if(!RgFind(hh, ll, a15)) return;
   double w = hh - ll;
   ENUM_TIMEFRAMES tf = RgTF();
   double c1 = iClose(_Symbol, tf, 1);
   double mxH = 0.0, mnL = 1e18;
   for(int k = 1; k <= InpRgSweepBars; k++)
     {
      double h = iHigh(_Symbol, tf, k), l = iLow(_Symbol, tf, k);
      if(h > mxH) mxH = h;
      if(l > 0.0 && l < mnL) mnL = l;
     }
   if(c1 <= 0.0 || mxH <= 0.0 || mnL >= 1e17) return;
   int dir = 0; double ext = 0.0, lvl = 0.0;
   if(mxH > hh + 0.02 * a15 && c1 < hh && mxH - hh <= 0.35 * w) { dir = -1; ext = mxH; lvl = hh; }       // سقف سویپ شد و برگشت زیر سقف → فروش
   else if(mnL < ll - 0.02 * a15 && c1 > ll && ll - mnL <= 0.35 * w) { dir = 1; ext = mnL; lvl = ll; }   // کف سویپ شد و برگشت بالای کف → خرید
   if(dir == 0) return;
   if(g_rgLastDir == dir && MathAbs(g_rgLastLvl - lvl) < 0.15 * w && TimeCurrent() - g_rgLastT < 6 * 3600) return;   // همین سویپ قبلاً ترید شده
   if(g_rgPdir == dir && MathAbs(g_rgPlvl - lvl) < 0.15 * w) return;                                      // همین سویپ منتظر تأیید است
   if(InpRgConf)
     {
      g_rgPdir = dir; g_rgPext = ext; g_rgPlvl = lvl; g_rgPhh = hh; g_rgPll = ll; g_rgPt = TimeCurrent();
      if(g_mtKdLast == dir && g_mtFlipT > 0 && TimeCurrent() - g_mtFlipT < 2 * 3600) g_rgPt = g_mtFlipT - 1;   // چاک هم‌جهت درست همین حوالی رخ داده بود
      return;
     }
   RgFire(dir, ext, lvl, hh, ll, a15);
  }
//--- 14.197 سویپ استخر نقدینگی برابر (EQH/EQL) در رنج؛ شبیه‌سازی M1 طلا/برنت (اسپرد کامل): هرچه لمس بیشتر، لبه قوی‌تر
datetime g_eqBar = 0; int g_eqSince = 99;
void EqScan()
  {
   if(!InpEqOn) return;
   if(MtFriNoEntry() || MtFriClose()) return;                                       // 14.199 آخر هفته ورود جدید نه
   ENUM_TIMEFRAMES tf = InpEqTF;
   datetime b0 = iTime(_Symbol, tf, 0);
   if(b0 == 0 || b0 == g_eqBar) return;
   g_eqBar = b0; g_eqSince++;
   for(int i = ArraySize(g_mtP) - 1; i >= 0; i--)
      if(g_mtP[i].typ == 11 && PositionSelectByTicket(g_mtP[i].tk)) return;       // هم‌زمان فقط یک معامله‌ی رنج
   if(g_eqSince < InpEqCool) return;
   int W = InpEqW;
   if(W < 12) return;
   double er = MtEr(tf, InpEqErN);
   if(er < 0.0 || er >= InpEqErMax) return;
   MqlRates r[];
   ArraySetAsSeries(r, true);
   if(CopyRates(_Symbol, tf, 1, W + 1, r) != W + 1) return;                         // r[0] = آخرین کندل بسته
   double a = RgAtr(tf);
   if(a <= 0.0) return;
   double hh = r[1].high, ll = r[1].low;
   for(int k = 2; k <= W; k++) { if(r[k].high > hh) hh = r[k].high; if(r[k].low < ll) ll = r[k].low; }
   double w = hh - ll;
   if(w < InpEqMinW * a || w > InpEqMaxW * a * MathSqrt(W / 12.0)) return;
   int dir = 0;
   if(r[0].high > hh && r[0].close < hh && r[0].close < r[0].open) dir = -1;       // سقف سویپ شد و کندل نزولی بسته شد زیر سقف
   else if(r[0].low < ll && r[0].close > ll && r[0].close > r[0].open) dir = 1;
   if(dir == 0) return;
   int tc = 0;
   for(int k = 1; k <= W; k++)
      if((dir < 0 && r[k].high > hh - InpEqTol * a) || (dir > 0 && r[k].low < ll + InpEqTol * a)) tc++;
   if(tc < InpEqMinTouch) return;
   double cst = MtCost();
   double e0 = (dir > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_ASK) : SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double sl = (dir > 0) ? r[0].low - InpEqSlAtr * a - cst : r[0].high + InpEqSlAtr * a + cst;
   double tp = (dir > 0) ? ll + InpEqTpFrac * w : hh - InpEqTpFrac * w;
   if(tp <= 0.0 || (tp - e0) * dir <= 0.0 || (e0 - sl) * dir <= 0.0) return;
   g_eqSince = 0;
   /*P294*/{if(TsLogAllowed(2,67)) PrintFormat("TrueSMC EQ | استخر %s سویپ شد (لمس=%d) | سقف %.2f کف %.2f عرض %.1fATR ER=%.2f | ورود %.2f SL %.2f TP %.2f | sym=%s", dir < 0 ? "سقف" : "کف", tc, hh, ll, w / a, er, e0, sl, tp, _Symbol);}
   MtExt(11, dir > 0, sl, tp);
  }
int g_d1f = INVALID_HANDLE, g_d1s = INVALID_HANDLE;
int D1TrendDir()   // 14.200 جهت ترند روزانه: EMA50 در برابر EMA200 روی آخرین D1 بسته‌شده (+1 صعودی، -1 نزولی، 0 نامشخص)
  {
   if(g_d1f == INVALID_HANDLE) { g_d1f = iMA(_Symbol, PERIOD_D1, 50, 0, MODE_EMA, PRICE_CLOSE); g_d1s = iMA(_Symbol, PERIOD_D1, 200, 0, MODE_EMA, PRICE_CLOSE); }
   double a[1], b[1];
   if(g_d1f == INVALID_HANDLE || g_d1s == INVALID_HANDLE || CopyBuffer(g_d1f, 0, 1, 1, a) != 1 || CopyBuffer(g_d1s, 0, 1, 1, b) != 1) return 0;
   return a[0] > b[0] ? 1 : (a[0] < b[0] ? -1 : 0);
  }
bool MtKidFilterBad(const int typ, const int dir, const double e0)   // 14.173 فیلتر ورود فقط برای بچه‌ها (مادر دست‌نخورده)؛ از لاگ ۲۰۲۳–۲۰۲۶: در هر دو نیمه‌ی زمانی ضررده
  {
   if(InpKidMaxExtPWH > 0.0 && (typ == 6 || typ == 7))   // 14.235 تعقیب قیمت دور از های هفته‌ی قبل (واحد ATR15، علامت‌دار در جهت معامله؛ همان dPWH لاگ XLG)
     {
      double pwhX = iHigh(_Symbol, PERIOD_W1, 1), a15X = MtAtr(g_hAtr15);
      if(pwhX > 0.0 && a15X > 0.0 && (pwhX - e0) * dir / a15X <= -InpKidMaxExtPWH) return true;
     }
   if(!InpKidFilter || typ != 6) return false;
   // 14.270 جهت روزانه‌ی مجازکننده‌ی معامله از Big Picture/ChoCh می‌آید؛ فیلتر EMA روزانه نباید آن را وتو کند.
   if(InpKidRangeSkip) { double rh, rl, ra; if(RgFind(rh, rl, ra) && (e0 - rl) / MathMax(rh - rl, _Point) > -0.05 && (e0 - rl) / MathMax(rh - rl, _Point) < 1.05) return true; }   // 14.174 اختیاری: بچه‌ها داخل رنج باز نشوند
   if(InpKidSkipBosSub && g_jBrk[2] == "B") return true;                                   // آخرین شکست ساب‌مینور BOS (نه ChoCh) بوده: ورود دیرهنگام
   if(InpKidSkipSellLow > 0.0 && dir < 0)                                                  // فروش در انتهای پایین رنج هفته‌ی قبل
     {
      double pwh = iHigh(_Symbol, PERIOD_W1, 1), pwl = iLow(_Symbol, PERIOD_W1, 1);
      if(pwh > pwl && (e0 - pwl) / (pwh - pwl) <= InpKidSkipSellLow) return true;
     }
   if(InpKidSkipHr >= 0)
     {
      MqlDateTime dt; TimeToStruct(TimeCurrent(), dt);
      if(dt.hour == InpKidSkipHr) return true;
     }
   return false;
  }
string CndAn(const ENUM_TIMEFRAMES tf, const int sh, const double atr, const int dir, const double e0)   // 14.176 آناتومی کندل: دامنه/ATR، سایه‌ی بالا، سایه‌ی پایین، بدنه، جای Close، فاصله‌ی ورود تا اکستریم (ATR)
  {
   double o = iOpen(_Symbol, tf, sh), h = iHigh(_Symbol, tf, sh), l = iLow(_Symbol, tf, sh), c = iClose(_Symbol, tf, sh);
   double rg = h - l;
   if(rg <= 0.0 || atr <= 0.0) return "0,0,0,0,0,0";
   double uw = (h - MathMax(o, c)) / rg, lw = (MathMin(o, c) - l) / rg, bd = MathAbs(c - o) / rg, cp = (c - l) / rg;
   double dx = (dir > 0) ? (e0 - l) / atr : (h - e0) / atr;
   return StringFormat("%.2f,%.2f,%.2f,%.2f,%.2f,%.2f", rg / atr, uw, lw, bd, cp, dx);
  }
void XlGraph(const int id, const int dir, const double e0)
  {
   if(!TsResearchOn()) return;
   if(!InpXlg) return;
   double a15 = MtAtr(g_hAtr15);
   if(a15 <= 0.0 || e0 <= 0.0) return;
   int tfs[6] = {PERIOD_D1, PERIOD_H4, PERIOD_H1, PERIOD_M15, PERIOD_M5, PERIOD_M1};
   string trs = ""; int nal = 0, nop = 0;
   for(int k = 0; k < 6; k++)
     {
      int tr = MtTrendTf((ENUM_TIMEFRAMES)tfs[k]);
      trs += (k > 0 ? "," : "") + IntegerToString(tr);
      if(k < 5 && tr == dir) nal++;
      if(k < 5 && tr == -dir) nop++;
     }
   double pdh = iHigh(_Symbol, PERIOD_D1, 1), pdl = iLow(_Symbol, PERIOD_D1, 1), dop = iOpen(_Symbol, PERIOD_D1, 0);
   double pwh = iHigh(_Symbol, PERIOD_W1, 1), pwl = iLow(_Symbol, PERIOD_W1, 1), wop = iOpen(_Symbol, PERIOD_W1, 0);
   int h24 = iHighest(_Symbol, PERIOD_H1, MODE_HIGH, 24, 1), l24 = iLowest(_Symbol, PERIOD_H1, MODE_LOW, 24, 1);
   int h120 = iHighest(_Symbol, PERIOD_H1, MODE_HIGH, 120, 1), l120 = iLowest(_Symbol, PERIOD_H1, MODE_LOW, 120, 1);
   if(h24 < 0 || l24 < 0 || h120 < 0 || l120 < 0 || pdh <= 0.0 || pwh <= 0.0) return;
   double hh24 = iHigh(_Symbol, PERIOD_H1, h24), ll24 = iLow(_Symbol, PERIOD_H1, l24);
   double hh120 = iHigh(_Symbol, PERIOD_H1, h120), ll120 = iLow(_Symbol, PERIOD_H1, l120);
   double lv[14]; int nl = 0;                                   // سطوح نقدینگی: دیروز، هفته قبل، ۲۴ و ۱۲۰ کندل H1، سشن‌ها
   lv[nl++] = pdh; lv[nl++] = pdl; lv[nl++] = pwh; lv[nl++] = pwl; lv[nl++] = hh24; lv[nl++] = ll24; lv[nl++] = hh120; lv[nl++] = ll120;
   string ses = "";
   for(int k = 0; k < SES_N; k++)
      if(g_sesHas[k] && g_sesH[k] > 0.0)
        {
         lv[nl++] = g_sesH[k]; lv[nl++] = g_sesL[k];
         ses += (ses == "" ? "" : ";") + StringFormat("%d:%.2f/%.2f", k, (g_sesH[k] - e0) * dir / a15, (g_sesL[k] - e0) * dir / a15);
        }
   double nlA = 99.0, nlB = 99.0; int nA3 = 0;
   for(int k = 0; k < nl; k++)
     {
      double d = (lv[k] - e0) * dir / a15;
      if(d > 0.05) { if(d < nlA) nlA = d; if(d <= 3.0) nA3++; }
      else if(d < -0.05) { if(-d < nlB) nlB = -d; }
     }
   int p15h = iHighest(_Symbol, PERIOD_M15, MODE_HIGH, 90, 7), p15l = iLowest(_Symbol, PERIOD_M15, MODE_LOW, 90, 7);
   int r15h = iHighest(_Symbol, PERIOD_M15, MODE_HIGH, 6, 1), r15l = iLowest(_Symbol, PERIOD_M15, MODE_LOW, 6, 1);
   int swH = 0, swL = 0;                                        // سوییپ M15: سایه بالای/زیر اکستریم ~۱ روز قبل و بسته‌شدن برگشتی
   if(p15h >= 0 && r15h >= 0 && iHigh(_Symbol, PERIOD_M15, r15h) > iHigh(_Symbol, PERIOD_M15, p15h) && iClose(_Symbol, PERIOD_M15, 1) < iHigh(_Symbol, PERIOD_M15, p15h)) swH = 1;
   if(p15l >= 0 && r15l >= 0 && iLow(_Symbol, PERIOD_M15, r15l) < iLow(_Symbol, PERIOD_M15, p15l) && iClose(_Symbol, PERIOD_M15, 1) > iLow(_Symbol, PERIOD_M15, p15l)) swL = 1;
   double m12 = (iClose(_Symbol, PERIOD_M5, 1) - iClose(_Symbol, PERIOD_M5, 13)) * dir / a15;
   double m48 = (iClose(_Symbol, PERIOD_M5, 1) - iClose(_Symbol, PERIOD_M5, 49)) * dir / a15;
   double c[]; ArraySetAsSeries(c, true);
   double s50 = 0.0, s200 = 0.0;bool s200Ready=false;
   if(CopyClose(_Symbol, PERIOD_H1, 1, 200, c) == 200)
     {
      double sm = 0.0;
      for(int k = 0; k < 200; k++) { sm += c[k]; if(k == 49) s50 = (e0 - sm / 50.0) * dir / a15; }
      s200 = (e0 - sm / 200.0) * dir / a15;s200Ready=true;
     }
   bool pbData=s200Ready && iClose(_Symbol,PERIOD_M5,1)>0.0 && iClose(_Symbol,PERIOD_M5,49)>0.0;
   /*P294*/{if(TsLogAllowed(2,68)) PrintFormat("TrueSMC ENTRY_PROFILE | id=%d valid=%d pullback=%d m48=%.5f s200=%.5f action=LABEL_ONLY | sym=%s",id,(int)pbData,(int)(pbData && m48<=-0.31 && s200>=0.0),m48,s200,_Symbol);}
   string jb = "";
   for(int q = 0; q < 3; q++)
      jb += (q > 0 ? "," : "") + (g_jBrk[q] == "" ? "-" : g_jBrk[q]) + ":" + IntegerToString(g_jBrkT[q] > 0 ? (int)((TimeCurrent() - g_jBrkT[q]) / 60) : 0);
   double rgH = 0.0, rgL = 0.0, rgA = 0.0; bool rgOk = RgFind(rgH, rgL, rgA);
   double bal = AccountInfoDouble(ACCOUNT_BALANCE), eq = AccountInfoDouble(ACCOUNT_EQUITY);
   int nb = 0, ns = 0;
   for(int k = PositionsTotal() - 1; k >= 0; k--)
      if(PositionGetSymbol(k) == _Symbol) { if(PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) nb++; else ns++; }
   /*P294*/{if(TsLogAllowed(3,69)) PrintFormat("TrueSMC XLG | id=%d | tr=%s nal=%d nop=%d | pdr=%.2f pwr=%.2f r24=%.2f r120=%.2f | dPDH=%.2f dPDL=%.2f dPWH=%.2f dPWL=%.2f dDO=%.2f dWO=%.2f | nlA=%.2f nlB=%.2f nA3=%d | swH=%d swL=%d | m12=%.2f m48=%.2f s50=%.2f s200=%.2f | jb=%s | ses=%s | stk=%d lad=%d ddm=%.2f eqm=%.2f fl=%.2f dayR=%.2f nb=%d ns=%d rg=%d rgw=%.2f rgp=%.2f anE=%s anS=%s anM=%s cu=%.2f",
               id, trs, nal, nop,
               (pdh > pdl) ? (e0 - pdl) / (pdh - pdl) : 0.5, (pwh > pwl) ? (e0 - pwl) / (pwh - pwl) : 0.5,
               (hh24 > ll24) ? (e0 - ll24) / (hh24 - ll24) : 0.5, (hh120 > ll120) ? (e0 - ll120) / (hh120 - ll120) : 0.5,
               (pdh - e0) * dir / a15, (pdl - e0) * dir / a15, (pwh - e0) * dir / a15, (pwl - e0) * dir / a15, (dop - e0) * dir / a15, (wop - e0) * dir / a15,
               nlA, nlB, nA3, swH, swL, m12, m48, s50, s200, jb, ses == "" ? "-" : ses,
               g_stkLoss, g_mtLad, MtDdMul(), MtEqMul(), bal > 0.0 ? (eq - bal) / bal * 100.0 : 0.0, g_dlR, nb, ns, rgOk ? 1 : 0, rgOk ? (rgH - rgL) / rgA : 0.0, rgOk ? (e0 - rgL) / MathMax(rgH - rgL, _Point) : 0.5,
               CndAn(InpEntryTF, 1, a15, dir, e0), CndAn(InpStructTF, 1, a15, dir, e0), CndAn(PERIOD_M1, 1, a15, dir, e0), MtCushionMul());}
  }
//--- 14.192 فیلتر معامله‌ی مجازی: دفتر نتیجه‌ی بچه‌ها (واقعی + مجازی)، پنجره‌ی N، بازگشت نرم
double g_ppR[];                                   // نتیجه‌ی بچه‌ها به R (به ترتیب بسته‌شدن)
bool   g_ppOff = false; int g_ppCnt = 0;          // فیلتر بسته است؟ | ورودهای ردشده از زمان بسته‌شدن
struct MtPp { int id, dir; double e0, D, vsl, hw, commR; datetime t0, tBar; };
MtPp g_pp[];
void PpPush(const double r)
  {
   int n = ArraySize(g_ppR);
   if(n >= 200) { for(int i = 1; i < n; i++) g_ppR[i - 1] = g_ppR[i]; n--; ArrayResize(g_ppR, n); }
   ArrayResize(g_ppR, n + 1); g_ppR[n] = r;
  }
double PpSum()
  {
   int n = ArraySize(g_ppR), N = MathMax(3, InpPaperN);
   if(n < N) return 0.0;
   double s = 0.0;
   for(int i = n - N; i < n; i++) s += g_ppR[i];
   return s;
  }
bool PpBlocked()                                  // true = این بچه فقط مجازی ثبت شود
  {
   if(!InpPaperOn) return false;
   double s = PpSum();
   if(g_ppOff)
     {
      if(s > -InpPaperLossR || (InpPaperReopen > 0 && g_ppCnt >= InpPaperReopen))
        {
         g_ppOff = false;
         /*P294*/{if(TsLogAllowed(2,70)) PrintFormat("TrueSMC PAPER | فیلتر باز شد | جمع %d نتیجه‌ی اخیر %+.2fR | ردشده %d | sym=%s", InpPaperN, s, g_ppCnt, _Symbol);}
         RepAdd(StringFormat("🧪Paper filter OPEN (%+.1fR)", s));
        }
     }
   else if(s <= -InpPaperLossR)
     {
      g_ppOff = true; g_ppCnt = 0;
      /*P294*/{if(TsLogAllowed(2,71)) PrintFormat("TrueSMC PAPER | فیلتر بسته شد (ورود بچه رد می‌شود) | جمع %d نتیجه‌ی اخیر %+.2fR ≤ −%.1f | sym=%s", InpPaperN, s, InpPaperLossR, _Symbol);}
      RepAdd(StringFormat("🧪Paper filter BLOCK kids (%+.1fR)", s));
     }
   return g_ppOff;
  }
void PpAdd(const int id, const int dir, const double e0, const double sl)
  {
   double D = MathAbs(e0 - sl);
   if(D <= 0.0 || (e0 - sl) * dir <= 0.0 || ArraySize(g_pp) >= 200) return;
   g_ppCnt++;
   int m = ArraySize(g_pp);
   ArrayResize(g_pp, m + 1);
   g_pp[m].id = id; g_pp[m].dir = dir; g_pp[m].e0 = e0; g_pp[m].D = D; g_pp[m].vsl = sl; g_pp[m].hw = 0.0;
   g_pp[m].commR = MtCost() / D; g_pp[m].t0 = TimeCurrent(); g_pp[m].tBar = iTime(_Symbol, PERIOD_M1, 0);
   /*P294*/{if(TsLogAllowed(2,72)) PrintFormat("TrueSMC PAPERV | ورود مجازی id=%d d=%d e=%.5f sl=%.5f D=%.5f | sym=%s", id, dir, e0, sl, D, _Symbol);}
  }
void PpFinish(const int i, const double mv, const int why)   // why 0 استاپ | 3 چاک ماژور مخالف | 2 پایان
  {
   int n = ArraySize(g_pp);
   if(i < 0 || i >= n) return;
   double R = mv / g_pp[i].D - g_pp[i].commR;
   PpPush(R);
   /*P294*/{if(TsLogAllowed(2,73)) PrintFormat("TrueSMC PAPERV | خروج مجازی id=%d | R=%+.2f hw=%.2f end=%d | جمع پنجره %+.2fR | sym=%s", g_pp[i].id, R, g_pp[i].hw / g_pp[i].D, why, PpSum(), _Symbol);}
   if(i != n - 1) g_pp[i] = g_pp[n - 1];
   ArrayResize(g_pp, n - 1);
  }
void PpBar()                                      // هر کندل M1 بسته: استاپ و سربه‌سر مجازی (همان قانون نگهداری: سربه‌سر در InpHoldBeR)
  {
   int n = ArraySize(g_pp);
   if(n == 0) return;
   datetime bt = iTime(_Symbol, PERIOD_M1, 1);
   double h = iHigh(_Symbol, PERIOD_M1, 1), l = iLow(_Symbol, PERIOD_M1, 1);
   if(bt <= 0 || h <= 0.0 || l <= 0.0) return;
   for(int i = n - 1; i >= 0; i--)
     {
      if(bt < g_pp[i].tBar) continue;
      int dir = g_pp[i].dir;
      double hp = (dir > 0) ? h - g_pp[i].e0 : g_pp[i].e0 - l;
      if(hp > g_pp[i].hw) g_pp[i].hw = hp;
      bool hit = (dir > 0) ? (l <= g_pp[i].vsl) : (h >= g_pp[i].vsl);
      if(hit) { PpFinish(i, (g_pp[i].vsl - g_pp[i].e0) * dir, 0); continue; }
      if(InpHoldBeR > 0.0 && g_pp[i].hw >= InpHoldBeR * g_pp[i].D)
        {
         double w = g_pp[i].e0 + dir * MtCost();
         if((w - g_pp[i].vsl) * dir > 0.0) g_pp[i].vsl = w;
        }
     }
  }
void PpFlip(const int nt)                         // چاک ماژور تایم‌فریم ورود جهت را عوض کرد: مجازی‌های مخالف در قیمت فعلی بسته می‌شوند
  {
   double c = iClose(_Symbol, PERIOD_M1, 1);
   if(c <= 0.0) return;
   for(int i = ArraySize(g_pp) - 1; i >= 0; i--)
      if(g_pp[i].dir != nt) PpFinish(i, (c - g_pp[i].e0) * g_pp[i].dir, 3);
  }
double g_mtErNow = -1.0;   // 14.194 آخرین ER رژیم (هنگام ارزیابی نامزد)
//--- 14.278 سیستم زمینه‌ی ۹لایه‌ی وزنی: 3 تایم‌فریم (روزانه > ساختار > ورود) × 3 لایه (ماژور > مینور > ساب‌مینور)
//    امتیاز هر تایم‌فریم = 5×ماژور + 2×مینور + 1×ساب‌مینور (بازه ‎−8..+8)؛ امتیاز کل S = 12×روزانه + 4×ساختار + 1×ورود (بازه ‎−136..+136).
//    |S| ≥ InpCtxDead → جهت = علامت S؛ کمتر → نردبان ارجحیت: اولین لایه‌ی غیرصفر از بالا (روزانه ماژور → روزانه مینور → روزانه ساب → ساختار ماژور → ... → ورود ساب‌مینور).
//    نکته‌ی کلیدی: تعارض لایه‌ها دیگر معامله را قطع نمی‌کند (قبلاً امتیاز به صفر می‌رسید و اکسپرت هفته‌ها بی‌معامله می‌ماند)؛ تعارض فقط ریسک را کم می‌کند.
int g_mtCtxDir = 0;        // 14.278 جهت زمینه‌ی فعلی (کش آخرین محاسبه)
int g_mtCtxState = 0;      // 14.278 وضعیت زمینه: 0 = هیچ لایه‌ای معروف نیست | 1 = STRONG | 2 = MED | 3 = WEAK | 4 = نردبان ارجحیت
int g_mtCtxS = 0;          // 14.278 امتیاز کل زمینه (‎−136..+136)
int g_mtCtxB = 0, g_mtCtxSt = 0, g_mtCtxEn = 0;   // 14.278 امتیاز سه تایم‌فریم (روزانه/ساختار/ورود)
#define C_CTX_FULL 68      // 14.278 آستانه‌ی STRONG (|S| ≥ نصف بیشینه)
#define C_CTX_MED  41      // 14.278 آستانه‌ی MED (|S| ≥ ۳۰٪ بیشینه)
int TfDir(CTsmcEngine *E) { return (E != NULL) ? E.mTrend : 0; }
int TfScore9(CTsmcEngine *M, CTsmcEngine *m, CTsmcEngine *s) { return 5 * TfDir(M) + 2 * TfDir(m) + TfDir(s); }
string MtCtxStateName(const int st) { return st == 1 ? "STRONG" : st == 2 ? "MED" : st == 3 ? "WEAK" : st == 4 ? "FALLBACK" : "NONE"; }
int MtCtxState() { return g_mtCtxState; }
int MtCtxScore() { return g_mtCtxS; }
int MtCtxLadder()          // 14.278 نردبان ارجحیت: اولین لایه‌ی غیرصفر از بالا به پایین (تایم‌فریم بالاتر مقدم؛ ماژور مقدم بر مینور)
  {
   if(gChA != NULL)
     {
      int kb = gChA.FindE(InpBigTF);
      int d;
      if(kb >= 0)
        {
         d = TfDir(gChA.e[kb]); if(d != 0) return d;
         d = TfDir(gChA.m[kb]); if(d != 0) return d;
         d = TfDir(gChA.s[kb]); if(d != 0) return d;
        }
      d = TfDir(gChA.Maj()); if(d != 0) return d;
      d = TfDir(gChA.mi);    if(d != 0) return d;
      d = TfDir(gChA.si);    if(d != 0) return d;
     }
   if(gChB != NULL)
     {
      int d = TfDir(gChB.Maj()); if(d != 0) return d;
      d = TfDir(gChB.mi);        if(d != 0) return d;
      d = TfDir(gChB.si);        if(d != 0) return d;
     }
   return 0;
  }
void MtCtxCalc()           // 14.278 محاسبه‌ی زمینه: امتیاز وزنی ۹لایه؛ در ناحیه‌ی مرده از نردبان ارجحیت
  {
   g_mtCtxB = 0; g_mtCtxSt = 0; g_mtCtxEn = 0; g_mtCtxS = 0; g_mtCtxState = 0; g_mtCtxDir = 0;
   if(gChA == NULL || gChB == NULL) return;
   int kb = gChA.FindE(InpBigTF);
   g_mtCtxB  = (kb >= 0) ? TfScore9(gChA.e[kb], gChA.m[kb], gChA.s[kb]) : 0;
   g_mtCtxSt = TfScore9(gChA.Maj(), gChA.mi, gChA.si);
   g_mtCtxEn = TfScore9(gChB.Maj(), gChB.mi, gChB.si);
   g_mtCtxS = 12 * g_mtCtxB + 4 * g_mtCtxSt + g_mtCtxEn;
   if(InpCtxModel == 0)                                     // مدل قدیمی 14.275: امتیاز خام + آستانه (رفتار قبلی برای مقایسه)
     {
      int thr = MathMax(8, InpDirHyst);
      g_mtCtxDir = (g_mtCtxS >= thr) ? 1 : (g_mtCtxS <= -thr) ? -1 : 0;
      g_mtCtxState = (g_mtCtxDir != 0) ? 3 : 0;
      return;
     }
   if(MathAbs(g_mtCtxS) >= InpCtxDead)
     {
      g_mtCtxDir = (g_mtCtxS > 0) ? 1 : -1;
      int ab = MathAbs(g_mtCtxS);
      g_mtCtxState = (ab >= C_CTX_FULL) ? 1 : (ab >= C_CTX_MED) ? 2 : 3;
     }
   else
     {
      g_mtCtxDir = MtCtxLadder();
      g_mtCtxState = (g_mtCtxDir != 0) ? 4 : 0;
     }
  }
double MtCtxRiskScale(const int dir)   // 14.278 ضریب ریسک ورود بر اساس وضعیت زمینه و هم‌جهتی تایم‌فریم ساختار
  {
   if(InpFixedRoleSizing328) return 1.0; //328 no legacy fallback volume penalty
   if(AcIsActive()) return AcRiskFor(dir); // 14.283 replace, do not stack legacy daily penalties
   if(InpCtxModel == 0 || dir == 0 || g_mtCtxState == 0) return 1.0;
   double m = (g_mtCtxState == 4) ? InpCtxFbRisk : 1.0;
   if(InpCtxMinS > 0 && MathAbs(g_mtCtxS) < InpCtxMinS && InpCtxWeakRisk > 0.0) m *= InpCtxWeakRisk;   // 14.280 زیر گیت کیفیت زمینه (|S|<InpCtxMinS): ریسک نصف/کمتر؛ 0 = اصلاً ورود نیست (why=61 در MtCand)
   if(InpCtxH1Mode == 1 && g_mtCtxSt != 0 && g_mtCtxSt * dir < 0) m *= InpCtxPbRisk;   // پولبک در روند: ساختار مشخص و مخالف → ریسک کمتر (نه رد)
   return m;
  }
int MtBigPictureDir()     // 14.278: جهت مجاز ورود — امتیاز وزنی ۹لایه؛ در ناحیه‌ی مرده از نردبان ارجحیت (قبلتر: 14.275 فقط امتیاز خام + آستانه)
  {
   MtCtxCalc(); // preserve legacy score for diagnostics and mode 0/1
   return AcIsActive() ? AcDirection() : g_mtCtxDir;
  }
void MtBigCtxSync()
  {
   int bp = MtBigPictureDir();
   if(bp == g_mtCtx) { g_mtSoft = bp; return; }
   int old = g_mtCtx;
   MtPendClearAll(AcIsActive() ? "تغییر زمینه تطبیقی فعال" : "تغییر Big Picture روزانه");
   g_mtCtx = bp;
   g_mtSoft = bp;
   g_mtCtxN = 0;
   g_mtTgtL = 0.0; g_mtFailL = 0.0; g_mtOrg = 0.0; g_mtFailZ = false;
   g_mtUndet = false;
   g_mtLegN = 0;
   g_mtLeg = "";
   if(bp != 0)
      /*P294*/{if(TsLogAllowed(2,74)) PrintFormat("TrueSMC MT | زمینه مجاز فعال شد: %s | legacyS=%d Big=%+d Str=%+d Ent=%+d legacyState=%s | مرجع=%s | زمینه قبلی: %s | بدون انتظار برای هم‌جهتی تایم‌فریم ورود | sym=%s", bp > 0 ? "خرید" : "فروش", g_mtCtxS, g_mtCtxB, g_mtCtxSt, g_mtCtxEn, MtCtxStateName(g_mtCtxState), TfName(InpBigTF), old > 0 ? "خرید" : old < 0 ? "فروش" : "نامشخص", _Symbol);}
   else
      /*P294*/{if(TsLogAllowed(2,75)) PrintFormat("TrueSMC MT | زمینه مجاز فعلاً بدون جهت است؛ داده/شواهد کافی برای ورود جدید نیست | sym=%s", _Symbol);}
  }
int MtEntry291Why(const int dir,const double distance,const bool bypassStrategy)
  {
   if(dir!=1 && dir!=-1) return 64;
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID),ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   if(!MathIsValidNumber(bid) || !MathIsValidNumber(ask) || bid<=0.0 || ask<bid) return 64;
   if(bypassStrategy) return 0; // CH4 keep quote/side validity; skip strategy pending/direction/friction vetoes
   if(McPendingDir(dir)) return 67;
   int why=ZoEntryWhy(dir,MtBigPictureDir());if(why!=0) return why;
   if(InpFrictionOn)
     {
      double tv=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE),ts=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
      if(!MathIsValidNumber(tv) || !MathIsValidNumber(ts) || tv<=0.0 || ts<=0.0) return 64;
     }
   double cost=MtCost();if(!MathIsValidNumber(cost)) return 64;
   return ZoCostWhy(InpFrictionOn,cost,distance,InpFrictionMax);
  }

bool MtCand(const int typ, const int kind, const int a, const int dir, const int src, const int q,
            const double zt, const double zb, const double slO, const double slS, const double tgFix = 0.0)
  {
   if(!Ts71Live((int)InpEntryTF)) {g_chStage377="INSIDE71_WAIT_FOR_MOTHER_ESCAPE";return false;}
   if(!TsEntryPermit55(dir,typ)) {g_peRouteBlocked++;g_chStage377="ENTRY55_NO_LIVE_NATIVE_CONFIRMATION";return false;}
   if(!g_peTouchProof9) {g_peRouteBlocked++;return false;} // L9 no context-only AUTO candidate
   if(typ==5 || (typ==6 && kind!=1)) { g_peRouteBlocked++;return false; } // E8 final candidate family fence
   bool triggeredCh377=TsExactTriggeredCh377(g_pePermit,typ);
   bool scob5=TsExactScob5(g_pePermit,typ);
   bool strategyBypass5=triggeredCh377 || scob5;
   //45 Independent of exact-strategy bypass, AUTO mode and exit regime.
   if(!TsDirPermit45(dir,"CANDIDATE")) {g_chStage377="SCENARIO47_PERMISSION";return false;}
   if(strategyBypass5) g_chStage377="ORIGIN_AND_EXACT_SCOPE";
   if(!strategyBypass5 && !ChOriginAllowed357(InpChOriginOnly,g_chOrigin357)) { g_chBlocked357++;return false; } // SC5 confirmed routes bypass strategy origin filter
   if(!g_exactReady377) {if(strategyBypass5) g_chStage377="MISSING_CONFIRMED_SL_OR_TARGET";return false;}
   if(!TsExactReceipt377(InpStructuralSL,g_pePermit,typ)) return false;
   if(!PeRoute(InpPeOn,g_pePermit,typ,src)) { g_peRouteBlocked++; return false; }
   if(MtFriNoEntry() || MtFriClose()) { AcEarlySkip(typ, dir, 23); g_mtCnt[23]++; return false; }   // 14.277 آخرهفته: هیچ ورود جدیدی (weekend) — جلوگیری از گپ آخرهفته
   bool buy = (dir > 0);
   g_alZt = zt; g_alZb = zb;
   g_mtErNow = (typ == 6 && InpRegOn) ? MtEr(InpRegTF, InpRegN) : -1.0;   // 14.194                                // 14.163
   double e0 = buy ? SymbolInfoDouble(_Symbol, SYMBOL_ASK) : SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(e0 <= 0.0) { AcEarlySkip(typ, dir, -2); return false; }
   if(!InpTestC_RR46 && !TsResearchPermit46(buy,typ,kind,a,0.0,0.0,"CANDIDATE"))
     {g_chStage377="TEST46_ENTRY_VETO";return false;}
   if(strategyBypass5) g_chStage377="EXACT_PRICE_VALIDATION";
   double exactSL377=0,exactTP377=0;
   double exactBid377=SymbolInfoDouble(_Symbol,SYMBOL_BID),exactAsk377=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   if(!TsExactPlan377(buy,g_exactBoundary377,g_exactTarget377,exactBid377,exactAsk377,
                     SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE),_Point,_Digits,
                     (double)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL),exactSL377,exactTP377,triggeredCh377))
     {if(TsLogAllowed(1,492)) PrintFormat("TrueSMC EXACT377_BLOCK | reason=%s boundary=%.8f structureTarget=%.8f minExecutableRR=%.4f",g_exactWhy377,g_exactBoundary377,g_exactTarget377,InpMinExecutableRR56);if(strategyBypass5) g_chStage377="EXACT_PRICE_"+g_exactWhy377;return false;}
   if(InpTestC_RR46 && !TsResearchPermit46(buy,typ,kind,a,exactSL377,exactTP377,"CANDIDATE"))
     {g_chStage377="TEST46_ENTRY_VETO";return false;}
   g_exactSL377=exactSL377;g_exactTP377=exactTP377;
   CTsmcEngine *E = MtEng();
   int Dt = (E != NULL) ? E.mTrend : 0;
   // 14.269: فیلتر جهت ورود فقط از Big Picture روزانه تغذیه می‌شود.
   // Big Picture = آخرین ChoCh روزانه در سطوح ماژور/مینور/ساب‌مینور؛ جهت نامشخص یعنی عدم ورود.
   MtBigCtxSync();
   int BP = MtBigPictureDir();
   bool motherScob = (typ == 5 && (InpMtScob15 || InpPeOn) && BP == dir); // تشخیص مادر برای مدیریت معامله؛ زمینه را Big Picture روزانه تعیین می‌کند
   MtLegSync();
   CTsmcEngine *sMaj = (gChA != NULL) ? gChA.Maj() : NULL;
   int D = (sMaj != NULL) ? sMaj.mTrend : 0; // جهت ماژور تایم‌فریم ساختار؛ فقط برای محاسبات داخلی/مبدأ، نه فیلتر ورود
   int al = (BP == 0) ? 0 : (BP == dir ? 1 : -1);
   if(typ == 6 && BP != 0 && BP != g_mtCtx) g_mtSoftN++;   // نامزد مخالف زمینه‌ی فعال نسبت به جهت Big Picture
   int alT = (Dt == 0) ? 0 : (Dt == dir ? 1 : -1);        // هم‌جهتی با ساختار تایم‌فریم ورود (فقط برای تحلیل)
   double tg = (g_mtCtx == dir && g_mtTgtL > 0.0) ? g_mtTgtL : ManTarget(0, buy);   // همه ورودهای زمینه تارگت مشترک
   if(typ >= 8) tg = tgFix;                                // تارگت مخصوص هر ستاپ
   string tgLab = "";
   tg = MtTgtX(typ, kind, a, buy, e0, (typ >= 8) ? tgFix : 0.0, tgLab);   // 14.79 خروج ساختاری: نزدیک‌ترین ناحیه روبرو، وگرنه سقف/کف ساختار مولد
   if(tg > 0.0 && (tg - e0) * dir <= 0.0) tg = 0.0;
   if(InpMtPure && !InpMtPureFix && typ == 7)             // 14.106 تارگت = سقف/کف مقابل ساختار M15 که مادر را ساخت
     {
      double tm = MtStructTg(E, buy);
      tg = (tm > 0.0 && (tm - e0) * dir > 0.0) ? tm : 0.0;
      tgLab = "M15-struct";
     }
   double referenceTarget377 = tg; //377 preserve real structural target independently of trail/noTP execution policy
   double rrS = 0.0;                                       // 14.110 ریوارد تا سقف/کف ساختار M15 (حداقل ریوارد ناحیه)
   if(InpMtPure && InpMtDirOnly && (typ == 6 || typ == 7))   // 14.114 فاصله تا سقف/کف ساختار برای چاک و اسکوب
     {
      double tmS = (typ == 6 && InpKidTgt) ? MtKidTg(buy) : MtStructTg(E, buy);   // 14.138 بچه: ساختار تایم‌فریم ورود
      referenceTarget377 = (tmS > 0.0 && (tmS - e0) * dir > 0.0) ? tmS : 0.0; //377 same structural level as existing rrS
      if(tmS > 0.0 && (tmS - e0) * dir > 0.0 && MathAbs(e0 - slS) > 0.0) rrS = MathAbs(tmS - e0) / MathAbs(e0 - slS);
     }
   if(InpMtPure && InpMtPureFix && (typ == 7 || (InpMtDirOnly && typ == 6)) && (e0 - slS) * dir > 0.0)    // 14.108 ریوارد ثابت 1:N
     {
      if(typ == 6 && InpKidTgt)                                                   // 14.138 بچه: تارگت = سقف/کف مقابل ساختار
        {
         double tmK = MtKidTg(buy);
         tg = (tmK > 0.0 && (tmK - e0) * dir > 0.0) ? tmK : 0.0;
         tgLab = "entry-struct";
        }
      else { tg = 0.0; tgLab = "trail"; }                                         // مادر: بدون تارگت
     }                                                           // 14.115 بدون تارگت؛ خروج فقط با SL اولیه یا تریلینگ ATR
   bool flipZ = (typ == 6 && src == 2 && InpFlipScobOn);          // 14.228 ورود فلیپ‌زون: ریوارد ≥ InpFlipMinRR تا سقف/کفِ برگشت، بدون تارگت
   double rrF = 0.0, flLvl = 0.0;   // 14.232 flLvl = سقف/کفِ مقابل (مبنای ریوارد و نقطه‌ی سربه‌سر فلیپ)
   if(flipZ)
     {
      double tmF = MtKidTg(buy);
      double ddF = MathAbs(e0 - slS);
      if(tmF > 0.0 && (tmF - e0) * dir > 0.0 && ddF > 0.0) { rrF = MathAbs(tmF - e0) / ddF; flLvl = tmF; }
     }
   double tgStr = tg;                                      // 14.99 مانع ساختاری روبرو (پیش از جایگزینی با تارگت ثابت R)
   if(InpMtExitSaj && !InpMtPure && (e0 - slS) * dir > 0.0)                  // 14.90 خروج سجاد: تارگت ثابت InpMtSajTP برابر ریسک (نه ساختاری)
     { tg = e0 + dir * InpMtSajTP * MathAbs(e0 - slS); tgLab = "fixedR"; }
   if(tg > 0.0) referenceTarget377 = tg; //377 retain final known plan before noTP suppression
   if(flipZ) referenceTarget377 = flLvl; //377 existing flip RR structural level, NOT an invented target
   if(flipZ && InpFlipNoTp) { tg = 0.0; tgLab = "flip-notp"; }          // 14.228 تارگت ثابت نمی‌گذاریم (خروج: حدضرر یا چاک ماژور مخالف)
   double p0 = (g_mtCtx == dir && g_mtOrg > 0.0) ? g_mtOrg : MtP0(E, D != 0 ? D : Dt);   // مبدأ = اکستریم واکنش همین زمینه
   double sl = exactSL377; // exact raw owner/source boundary +/- ONE spread
   tg=exactTP377;tgStr=tg;referenceTarget377=tg;tgLab="exact-owner-structure";
   double exactRisk377=MathAbs(e0-sl);
   rrS=exactRisk377>0?MathAbs(tg-e0)/exactRisk377:0;rrF=rrS;flLvl=tg;
   if(typ >= 1 && typ <= 12) g_mtCand[typ - 1]++;
   int why = 0;
   double dd = MathAbs(e0 - sl);
   double rr = (tg > 0.0 && dd > 0.0) ? MathAbs(tg - e0) / dd : 0.0;
   double obsR = (tgStr > 0.0 && dd > 0.0) ? MathAbs(tgStr - e0) / dd : 99.0;
   g_xlObs = obsR;
   double a15m = MtAtr(g_hAtr15);
   string rsT = ""; double rsD = 0.0, rsO = 0.0; bool rsH = false;
   if(InpRsOn) RsEval(dir, typ, a, rsT, rsD, rsO, rsH);                  // 14.100 دلیل و امتیاز ورود
   bool typeOn = InpPeOn ? PeRoute(true,g_pePermit,typ,src) : (typ == 6 && InpAllScobTrade) ? true :
                 (InpMtPure ? ((InpMtDirOnly ? ((typ == 7 && InpMtCh) || (typ == 6 && MtScAllowed(a) && InpMtScob1)) : (typ == 7 && InpMtCh)) || (typ == 8 && InpMtOnSes) || (typ == 11 && (InpRgOn || InpEqOn))) : (typ == 5) ? InpMtScob15 : (typ == 6) ? InpMtScob1 : (typ == 7) ? InpMtCh : (typ == 8) ? InpMtOnSes : false);   // 14.272 حالت همه SCOBها: هر سطح SCOB تایم‌فریم ورود فعال است
   if(!strategyBypass5 && typ == 8) why = 11;                                                               // 14.261 ورود سشن (نوع 8) کاملاً حذف
   else if(MtMarketClosed()) why = 54;                                                        // بازار بسته: محدودیت غیرقابل دور زدن بروکر
   else if(!typeOn) why = 11;
   else if(!gAuto && (InpPeOn || !(typ == 6 && InpAllScobTrade))) why = 13;
   else if(!InpAllScobTrade && g_govBlock) why = 19;
   else if(!InpAllScobTrade && g_dcBlock) why = 43;
   else if(!strategyBypass5 && !InpUnlimitedEntries && !InpAllScobTrade && InpMaxOpenTrades > 0 && MtOpenTrades() >= InpMaxOpenTrades) why = 53;   // 14.237 سقف معامله‌ی هم‌زمان
       else if(!InpAllScobTrade && MtDlBlocked()) why = 45;                           // 14.163 سقف زیان روزانه                              // 14.141 سقف سود روزانه
         else if(!strategyBypass5 && !InpAllScobTrade && typ == 6 && a > 1 && !MtScAllowed(a)) why = 3;                       // 14.86 SCOB M1: ماژور + مینور (ساب‌مینور خاموش)
   // 14.270/14.273 فیلترهای زمینه/ماشه‌ی تایم‌فریم ورود حذف شدند؛ Bias فعلی Big روزانه تنها مرجع سمت معامله است.
      else if(!strategyBypass5 && al == 0) why = 18;
      else if(!strategyBypass5 && al != 1) why = 1;   // فقط SCOB خلاف Bias روزانه رد می‌شود
      else if(!strategyBypass5 && !AcIsActive() && InpCtxModel == 0 && InpCtxH1Mode == 2 && MtTrendTf(InpStructTF) != 0 && MtTrendTf(InpStructTF) != dir) why = 60;   // 14.278 وتوی سخت ساختار فقط در مدل قدیمی با InpCtxH1Mode=2 (رفتار 14.277). در مدل جدید مخالفت ساختار = نصف ریسک (MtCtxRiskScale)، نه رد — وتوی قبلی در ۲۰ روز ژانویه ۲۰۲۵ همه‌ی ۳۶ ورود هم‌جهت را رد کرده بود
      else if(!strategyBypass5 && !AcIsActive() && !MtRqSoftOn() && InpCtxModel != 0 && InpCtxMinS > 0 && InpCtxWeakRisk <= 0.0 && MathAbs(g_mtCtxS) < InpCtxMinS) why = 61;   // 14.280 گیت کیفیت زمینه در حالت سخت (InpCtxWeakRisk=0): |S| زیر آستانه → ورود رد (با InpCtxWeakRisk>0 همین ورودها با ریسک کمتر گرفته می‌شوند)
      else if(!strategyBypass5 && !InpFixedRoleSizing328 && !AcIsActive() && InpCtxModel != 0 && InpRqOn && (InpRqMode == 1 || InpRqMode == 2) && InpCtxMinS > 0 && MathAbs(g_mtCtxS) < InpCtxMinS) why = 61; // legacy modes only; soft mode never rejects on quality
      else if(!strategyBypass5 && !InpFixedRoleSizing328 && !AcIsActive() && InpCtxModel != 0 && InpRqOn && InpRqMode == 1 && !MtRegOk(e0)) why = 62;   // 14.281 حالت سخت: زمینه قوی ولی ER روزانه یا فاصله از SMA200 ساعته زیر آستانه → رد (داده: ترکیب A → 21,018$ با DD 15.1% در برابر 16,828$ با DD 24.3%)
      else if((e0 - sl) * dir <= 0.0) why = 17;
   else
     {
      double stl = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
      double spr = SymbolInfoDouble(_Symbol, SYMBOL_ASK) - SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double minD = 0.0; // exact plan already validated actual broker distances; no hidden +2points
      // Exact prices were validated; no broker-minimum stop widening.
      if(!strategyBypass5 && dd < minD) why = 9;
      else if((why=MtEntry291Why(dir,dd,strategyBypass5))!=0) { }
      else if(!strategyBypass5 && (why=AxEntryWhy(dd))!=0) { }
      else if(!strategyBypass5 && typ <= 7 && !InpAllScobTrade && InpQualFilt && (why = MtQualWhy(a15m)) != 0) { }   // 14.265 با InpAllScobTrade فیلتر هزینه‌ی سنگین (58) هم خاموش                                                         // 14.259 هزینه‌ی سنگین (58)
      else if(!strategyBypass5 && typ <= 7 && !InpAllScobTrade && InpMinRR2 > 0.0 && dd > 0.0 && MtRR2Bad(buy, dir, typ, e0, dd, E)) why = 59;                                 // 14.259 حداقل ریوارد
      else if(!strategyBypass5 && !InpAllScobTrade && InpCostAtrMax > 0.0 && a15m > 0.0 && MtCost() > InpCostAtrMax * (g_nestFill ? InpNestLoose : 1.0) * a15m) why = 49;                                  // 14.178 هزینه (اسپرد+کمیسیون) نسبت به ATR15 این نماد؛ برای همه‌ی انواع از جمله مادر
      else if(!strategyBypass5 && !InpAllScobTrade && InpMtPure && InpMtDirOnly && typ == 6 && InpMtKidBigK > 0.0 && MtAtr(hAtr) > 0.0 && dd > InpMtKidBigK * MtAtr(hAtr)) why = 35;   // 14.110 استاپ بزرگ نسبت به M1
      else if(!strategyBypass5 && !InpAllScobTrade && !(InpMotherAlways && typ == 7) && typ == 7 && InpMtBigSlAtr > 0.0 && a15m > 0.0 && dd > ((g_mtMomFlip && InpFlipSlBigAtr > 0.0) ? InpFlipSlBigAtr : InpMtBigSlAtr) * a15m) why = 41;   // 14.148 مادر فلیپ‌زون سقف جدا   // 14.114 استاپ چاک بزرگ: ورود نه، منتظر اسکوب برگشتی
      else if(!strategyBypass5 && !InpAllScobTrade && typ == 6 && src == 2 && !InpFlipScobOn) why = 52;   // 14.227 اسکوب ناحیه‌ی فلیپ‌زون ورود: لبه‌ی منفی پایدار → ردشده (نتیجه‌ی مجازی همچنان در لاگ XL/XLO ثبت می‌شود)
      else if(!strategyBypass5 && !InpAllScobTrade && MtKidFilterBad(typ, dir, e0)) why = 47;                                                                             // 14.173 فیلتر بچه‌ها
      else if(!strategyBypass5 && !InpAllScobTrade && typ == 6 && InpKidMinSlK > 0.0 && dd < InpKidMinSlK * MtCost()) why = 37;             // 14.145 استاپ بچه خیلی کوچک
      else if(!strategyBypass5 && !InpAllScobTrade && !(InpMotherAlways && typ == 7) && InpFlMinSlK > 0.0 && dd < InpFlMinSlK * MtCost()) why = 37;                              // 14.115 استاپ کمتر از K برابر هزینه (اسپرد+کمیسیون)
      else if(!strategyBypass5 && !InpAllScobTrade && !(InpMotherAlways && typ == 7) && InpFlMinAtrK > 0.0 && a15m > 0.0 && a15m < InpFlMinAtrK * MtCost()) why = 38;           // 14.115 ATR15 کمتر از K برابر هزینه
      else if(!strategyBypass5 && !InpAllScobTrade && !(InpMotherAlways && typ == 7) && typ != 11 && MtRangeBad()) why = 39;                                                                 // 14.114 بازار رنج/فشرده
      else if(!strategyBypass5 && !InpAllScobTrade && !(InpMotherAlways && typ == 7) && InpFlMomMode == 1 && MtMomBad(dir)) why = 40;                                           // 14.114 مومنتوم خلاف جهت
      else if(!strategyBypass5 && !InpAllScobTrade && !InpMtPure && typ <= 7 && InpMtMinSlAtr > 0.0 && a15m > 0.0 && dd < InpMtMinSlAtr * a15m) why = 28;   // 14.99 استاپ کوچک‌تر از کف ATR15
      else if(!strategyBypass5 && !InpAllScobTrade && !InpMtPure && typ <= 7 && (InpMtObsMother || typ != 7) && InpMtMinObsR > 0.0 && obsR < InpMtMinObsR) why = 29;                       // 14.99 مانع ساختاری روبرو نزدیک‌تر از کف
      else if(!strategyBypass5 && !InpAllScobTrade && !InpMtPure && InpMtMaxCostR > 0.0 && MtCost() > InpMtMaxCostR * dd) why = 26;   // 14.96 هزینه (اسپرد+کمیسیون) بیش از این کسر R = ورود رد
      else if(!strategyBypass5 && !InpAllScobTrade && !InpMtPure && InpRsOn && InpRsNeedHtf && !rsH) why = 31;                                             // 14.100 دلیل بدون آیتم تایم‌فریم بالاتر
      else if(!strategyBypass5 && !InpAllScobTrade && !(InpMotherAlways && typ == 7) && typ == 7 && InpFlipNeedSweep && InpRsOn && !g_rsSweepHtf) why = 33;                   // 14.107 مادر بدون سویپ نقدینگی تایم‌فریم بالاتر
      else if(!strategyBypass5 && !InpAllScobTrade && !InpMtPure && InpRsOn && InpRsGate && !(g_rsZone || g_rsSweep)) why = 32;                           // 14.104 دروازه A+
      else if(!strategyBypass5 && !InpAllScobTrade && !(InpMotherAlways && typ == 7) && typ != 11 && InpRsOn && InpRsScoreOn && rsD - rsO < InpRsMin) why = 30;                                              // 14.100 امتیاز ورودی کم
      else if(!strategyBypass5 && !InpAllScobTrade && g_pbFill && typ == 7 && MtPbRR(buy, e0, slS) < InpPbMinRR) why = 4;   // 14.244 اوردر پولبک مادر: ریوارد از قیمت فعال‌شدن تا تارگت ساختار M15
      else if(!strategyBypass5 && !InpAllScobTrade && flipZ && MathMax(InpKidMinRR, InpFlipMinRR) > 0.0 && rrF < MathMax(InpKidMinRR, InpFlipMinRR)) why = 4;   // 14.250 حداقل ریوارد ۰ = خاموش |    // 14.234 فلیپ: حداقل ریوارد جدا (۲.۵)،   // 14.232 حداقل ریوارد فلیپ = همان بچه‌ها                                                                                // 14.228 فلیپ‌زون: ریوارد کمتر از 1:5 تا سقف/کف برگشت = رد
      else if(!strategyBypass5 && !InpAllScobTrade && !flipZ && !(InpMotherAlways && typ == 7) && !(typ == 6 && InpKidMinRR <= 0.0) && typ < 8 && (InpMtPure && InpMtDirOnly ? rrS : rr) < (InpMtPure ? ((typ == 6 && InpKidTgt) ? InpKidMinRR : InpTLRoomR) : InpMtMinRR)) why = 4;   // 14.117 سشن: حداقل RR مخصوص خودش نه اتاق ساختار   // 14.115 حداقل فاصله تا سقف/کف ساختار
      else
        {
         if(!InpPeOn && !InpAllScobTrade) // hybrid uses exact-event dedup; different triggers are independent
         for(int i = ArraySize(g_mtP) - 1; i >= 0; i--)
            if(g_mtP[i].dir == dir && TimeCurrent() - g_mtP[i].t0 < 60 && MathAbs(g_mtP[i].sl0 - sl) < 0.5 * dd) { why = 10; break; }
        }
     }
   int id = ++g_mtId;
   ulong tk = 0;
   double riskM = 0.0, acApplied = -1.0, acNominal = -1.0, acVolume = 0.0;
   int acForced = -1;
   if(why == 0)
     {
      int role = (typ == 7 || motherScob) ? 0 : (typ == 11 ? 3 : (typ >= 8 ? 2 : 1));
      g_mtRsMul = 1.0;
      g_mtCtxMul = AcIsActive() ? AcRiskFor(dir) : ((InpCtxModel != 0) ? MtCtxRiskScale(dir) : 1.0);       // 14.278 ضریب ریسک وضعیت زمینه (قابل بازگشت با InpCtxModel=0)
      if(!InpFixedRoleSizing328 && !AcIsActive() && InpCtxModel != 0 && InpRqOn && InpRqMode == 2) g_mtCtxMul *= MtRegQ(e0);   // 14.281 حالت پلکانی: زمینه قوی بدون روندِ تأییدشده → ریسک × InpRqTierRisk (داده: 20,703$ با DD 16.9% در برابر 16,828$ با DD 24.3%)
      double rqEr = -1.0, rqTr = -1.0, rqMul = 1.0;
      if(!InpFixedRoleSizing328 && !AcIsActive() && MtRqSoftOn())
        {
         rqEr = MtRegEr(); rqTr = MtRegTrRaw(e0);
         rqMul = MtRqSoftScale((double)MathAbs(g_mtCtxS), rqEr, rqTr);
         // Keep legacy context penalties; clamp custom zero/negative settings to a nonzero context scale.
         // The configured soft floor bounds rqMul, NOT final account risk after all existing controls.
         g_mtCtxMul = MathMax(0.01, MathMin(1.0, g_mtCtxMul)) * rqMul;
        }
      if(!InpMtPure && InpRsOn && InpRsVolOn && InpRsVolHi > InpRsVolLo)                                  // 14.102 امتیاز → ضریب ریسک (خطی، بین کف و سقف)
        {
         double u = MathMax(0.0, MathMin(1.0, ((rsD - rsO) - InpRsVolLo) / (InpRsVolHi - InpRsVolLo)));
         g_mtRsMul = InpRsVolMin + u * (InpRsVolMax - InpRsVolMin);
        }
      if(InpFlMomMode == 2 && MtMomBad(dir)) g_mtRsMul = InpFlMomRisk;
      if(typ == 6 && src == 2 && InpFlipRiskK > 0.0 && InpFlipRiskK < 1.0) g_mtRsMul *= InpFlipRiskK;   // 14.141 اسکوبِ فلیپ‌زون تایم‌فریم ورود: ریسک کمتر (پیش‌فرض نصف)
      if(MtHrLow()) g_mtRsMul *= InpHrLowMul;                                                             // 14.132 ساعت کم‌بازده                                    // 14.115 مومنتوم خلاف: ریسک کم
      if(InpNoLocks) g_mtRsMul = 1.0;                                                                     // 14.169 هیچ ضریب کاهش/افزایش ریسکی (ساعت کم‌بازده، مومنتوم، فلیپ‌زون، امتیاز)
      if(InpFixedRoleSizing328) { g_mtCtxMul=1.0; g_mtRsMul=1.0; } //328 reset adaptive factors BEFORE authorized stage shares
      bool prbTyp = (role == 0 && !InpMomSingle) || (InpPrbKids && typ == 6);                                              // 14.169 ورود پله‌ای: مادر (و اختیاری بچه‌ها)
      bool prb = (!InpPeOn && InpPrbOn && InpPrbL1 > 0.0 && InpPrbL1 < 1.0 && prbTyp && (tg <= 0.0 || (InpHoldNoTp && InpTLMode == 2))) && !g_nestFill;   // 14.134 | 14.169 | 14.187 ورود باکس کوچک تک‌پله است در حالت نگهداری TP نیست پس همیشه پله‌ای
      prb=false;g_mtRsMul=1.0;g_mtCtxMul=1.0; // R7 same full budget per entry, no staged/probe sizing
      if(prb) g_mtRsMul *= InpPrbL1;
      if(g_nestFill) g_mtRsMul *= InpPrbL2;                                                              // 14.187 سهم ریسک پله‌ی باکس کوچک
      if(strategyBypass5) {g_mtCtxMul=1.0;g_mtRsMul=1.0;} // CH4 no strategy-derived zero sizing; MtLot financial brakes/budget retained
      acApplied = g_mtCtxMul;
      double lot = MtLot(e0, sl, riskM, role);
      bool unitMode = false; int pmaxU = 1; double plotU = 0.0, lotTotU = 0.0, riskFullU = 0.0;
      if((lot <= 0.0 || g_mtForcedMin) && prb)                                                           // سهم پله‌ی اول زیر حداقل حجم
        {
         prb = false; g_mtRsMul /= InpPrbL1; lot = MtLot(e0, sl, riskM, role);                           // حجم کامل
         double vU = MathMax(SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP), SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN));
         int nU = (InpPrbUnits && lot > 0.0 && !g_mtForcedMin && vU > 0.0) ? (int)MathMin(MathMax(2, MathMin(3, InpPrbSteps)), MathFloor(lot / vU + 1e-9)) : 1;
         if(nU >= 2) { unitMode = true; prb = true; pmaxU = nU; plotU = vU; lotTotU = lot; riskFullU = riskM; lot = vU; }   // 14.172 حالت واحد: هر پله = حداقل حجم (مثلاً ۰٫۰۲ کل → ۰٫۰۱ + ۰٫۰۱)
        }
      acForced = lot > 0.0 ? (g_mtForcedMin ? 1 : 0) : -1;
      acNominal = lot > 0.0 ? g_mtRiskNom : -1.0; acVolume = lot;
      if(!AcIsActive() && MtRqSoftOn() && InpRqLog)
         /*P294*/{if(TsLogAllowed(2,77)) PrintFormat("TrueSMC RQ | id=%d typ=%d mode=3 S=%d er=%.5f tr=%.5f mul=%.5f ctx=%.5f data=%d target$=%.2f lotRisk$=%.2f lot=%.4f minForced=%d | sym=%s",
                     id, typ, g_mtCtxS, rqEr, rqTr, rqMul, g_mtCtxMul, (rqEr >= 0.0 && rqTr >= 0.0) ? 1 : 0,
                     g_mtRiskNom, riskM, lot, g_mtForcedMin ? 1 : 0, _Symbol);}
      if(lot <= 0.0) { why = 8; if(InpRiskBank && InpMinLotOn && g_mtBankSkip && g_mtRiskNom > 0.0) g_mtBank = MathMin(g_mtBank + g_mtRiskNom, InpBankMaxMul * TsCycleBasis370() * InpMtRisk / 100.0); }   // 14.154 یک ریسک هدف به بانک
      else if(!strategyBypass5 && !InpUnlimitedEntries && !InpAllScobTrade && typ != 11 && InpMtPure && InpMtDirOnly && InpTLMaxCtx > 0 && g_mtCtxN >= InpTLMaxCtx) why = 24;   // 14.115 سقف ورود در هر زمینه؛ 0 = نامحدود
      else if(!InpUnlimitedEntries && !InpAllScobTrade && !InpMtPure && role == 1 && InpMtMaxRisk > 0.0 && MtOpenRisk() + riskM > TsCycleBasis370() * InpMtMaxRisk / 100.0) why = 25;
      else if(!InpUnlimitedEntries && !InpAllScobTrade && InpPfMaxRisk > 0.0 && !(g_mtForcedMin && (g_mtSmall || InpMinLotForce)) && MtPfRisk() + riskM > TsCycleBasis370() * InpPfMaxRisk / 100.0) why = 42;   // 14.132 سقف ریسک باز مجموع نمادها   // 14.95 سقف ریسک باز همزمان
      else if(!strategyBypass5 && !InpAllScobTrade && typ == 6 && InpRegOn && InpRegMinEr > 0.0 && g_mtErNow >= 0.0 && g_mtErNow < InpRegMinEr) why = 51;   // 14.194 رژیم رنج/چاپی: ER پایین
      else if(!strategyBypass5 && !InpAllScobTrade && typ == 6 && PpBlocked()) { why = 50; PpAdd(id, dir, e0, sl); }                                          // 14.192 فیلتر معامله‌ی مجازی: ورود بچه ردشد؛ نتیجه‌اش مجازی دنبال می‌شود
      else
        {
         string cm = StringFormat("MT:%d:%d:%d", typ, buy ? 1 : 0, id);
         if(g_mtForcedMin) /*P294*/{if(TsLogAllowed(2,78)) PrintFormat("TrueSMC LOT | حداقل حجم %.2f اجباری | ریسک واقعی %.2f (%.2f%% بالانس) | هدف %.2f%% | بانک بعد از ورود %.2f | sym=%s", lot, riskM, riskM / MathMax(1.0, AccountInfoDouble(ACCOUNT_BALANCE)) * 100.0, InpMtRisk * g_mtRsMul * g_mtCtxMul, g_mtBankNew >= 0.0 ? g_mtBankNew : g_mtBank, _Symbol);}
         if(strategyBypass5) g_chStage377="SEND_BOUNDARY";
         TsResearchScope46(typ,kind,a); //46 context lives ONLY around this synchronous candidate send
         tk = MtSend(buy, lot, sl, tg, cm, referenceTarget377);   //377 preserve the candidate raw target BEFORE execution TP suppression
         TsResearchClear46(); // missing context in any other AUTO route fails D closed
         if(tk == 0) why = g_mtLastSendWhy!=0?g_mtLastSendWhy:15;
         else
           {
            if(g_mtCarryNew >= 0.0) g_mtCarry = g_mtCarryNew;   // 14.152
            if(g_mtBankNew >= 0.0) g_mtBank = MathMin(g_mtBankNew, InpBankMaxMul * TsCycleBasis370() * InpMtRisk / 100.0);   // 14.154
            double ep=e0,brokerTP367=0,brokerSL367=0,brokerRR367=0;
            bool brokerKnown367=PositionSelectByTicket(tk);
            if(brokerKnown367)
              {ep=PositionGetDouble(POSITION_PRICE_OPEN);brokerTP367=PositionGetDouble(POSITION_TP);brokerSL367=PositionGetDouble(POSITION_SL);brokerRR367=TsObservedRR367(dir,ep,brokerSL367,brokerTP367);}
            int m = ArraySize(g_mtP);
            ArrayResize(g_mtP, m + 1);
            g_mtP[m].tk = tk; g_mtP[m].id = id; g_mtP[m].typ = typ; g_mtP[m].dir = dir;
            g_mtP[m].tpKnown367=brokerKnown367;g_mtP[m].e0 = ep; g_mtP[m].sl0 = sl; g_mtP[m].tp = brokerTP367; g_mtP[m].riskM = MathMax(unitMode ? riskFullU : (prb ? riskM / InpPrbL1 : riskM), 0.01);
            AxRefresh();g_mtP[m].axEntryAtr=AxFresh()?MathMax(g_axFeature.atr,g_axFeature.atrLong):0.0;
            g_mtP[m].axPeakAtr=g_mtP[m].axEntryAtr;g_mtP[m].axLogBar=0;g_mtP[m].axState=-1;
            g_mtP[m].slv = false; g_mtP[m].added = !prb; g_mtP[m].pst = 1; g_mtP[m].pmax = prb ? (unitMode ? (g_nestNext ? MathMin(pmaxU, 2) : pmaxU) : (g_nestNext ? 2 : MathMax(2, MathMin(3, InpPrbSteps)))) : 1; g_mtP[m].nst = (g_nestNext && prb); g_mtP[m].plot = unitMode ? plotU : 0.0; g_mtP[m].mtk = 0; g_mtP[m].lotFull = unitMode ? lotTotU : (prb ? lot / InpPrbL1 : lot);
            g_mtP[m].flvl = (typ == 6 && src == 2 && InpFlipScobOn) ? flLvl : 0.0; g_mtP[m].fbe = false;   // 14.232
            g_mtP[m].pk = 0.0; g_mtP[m].ld = -99.0; g_mtP[m].beC = 0.0; g_mtP[m].be = false; g_mtP[m].part = false; g_mtP[m].pdone = false; g_mtP[m].hwm = 0.0; g_mtP[m].t0 = TimeCurrent(); g_mtP[m].ctT = 0; g_mtP[m].rk = InpMtRisk; // R7 nominal configured percent, no legacy role multiplier   // 14.278 rk شامل ضریب وضعیت زمینه
            if((typ == 7 || motherScob) && !(g_nestFill && g_mtMotherTk != 0)) g_mtMotherTk = tk;   // 14.84 | 14.187 باکس کوچک مادر موجود را عوض نمی‌کند
            if(typ <= 7) g_mtLegN++;
            g_mtCtxN++;

/*R67_OBSERVER_BEGIN*/
            if(g_r67File!=INVALID_HANDLE) {TsR67Row("FILL",g_r67TF,a,dir,TimeCurrent(),g_scScopeSource47,g_scScopeEvent47,"ACTUAL_BROKER_OBSERVED",id,0,ep,brokerSL367,brokerTP367,lot,riskM,brokerRR367,StringFormat("ticket=%I64u;typ=%d;known=%d",tk,typ,(int)brokerKnown367));TsR67Flush();}
/*R67_OBSERVER_END*/
            TlxOpen(id, dir, ep, sl);
            TgSigOpen(id, dir, ep, sl);                       // 14.213 ردیاب سیگنال تلگرام                         // 14.115 دنبال‌کردن ۴۰ ترکیب تریل مجازی
            if(typ >= 1 && typ <= 12) g_mtTaken[typ - 1]++;
            /*P294*/{if(TsLogAllowed(1,79)) PrintFormat("TrueSMC MT | OPEN id=%d typ=%d a=%d d=%d e=%.5f sl=%.5f tp=%.5f lot=%.2f risk$=%.2f rr=%.2f leg#%d src=%d q=%d tg=%s rsx=%.2f rk=%.2f room=%.2f tpKnown=%d planTP=%.5f planRR=%.2f",
                        id, typ, a, dir, ep, brokerSL367, brokerTP367, lot, riskM, brokerRR367, g_mtLegN, src, q, tgLab, g_mtRsMul, g_mtP[m].rk, rrS,(int)brokerKnown367,tg,rr);}
            AlSend(2, AlEntryMsg(dir, g_alZb, g_alZt, ep, sl, g_alFromPend ? 2 : 0, tg, false));   // 14.163 قالب جدید | 14.198 رنج: تارگت واقعی
            PzAdd(StringFormat("%s %s", dir > 0 ? "BUY" : "SELL", g_alFromPend ? "pending filled" : "entered"), 3);   // 14.192
            AlSticker(dir);
           }
        }
     }
   //--- 14.85 معامله مادر (چاک ماشه‌دار ۱ دقیقه یا SCOB M15 شروع‌کننده زمینه) رد شد (مثلاً ریوارد زیر ۱:۲) و مادر بازی نیست:
   //    زمینه شروع نمی‌شود؛ تا مادر معتبر شناسایی نشود هیچ ورودی (SCOB/لمس) باز نمی‌شود
   if(!InpMtPure && why != 0 && why != 11 && why != 13 && why != 14 && why != 34 && (typ == 7 || motherScob) && g_mtMotherTk == 0 && g_mtCtx != 0)   // 14.112 why=34 (مادر فقط جهت) زمینه را نگه می‌دارد
     {
      /*P294*/{if(TsLogAllowed(2,80)) PrintFormat("TrueSMC MT | مادر %s رد شد (%s) → زمینه شروع نشد؛ منتظر مادر با ریوارد ≥ %.1f", typ == 7 ? "چاک ماشه‌دار" : "SCOB M15", MtWhy(why), InpMtMinRR);}
      // 14.270 رد شدن ستاپ مادر، زمینه‌ی روزانه را پاک نمی‌کند.
     }
   if(why != 0 && (typ == 6 || typ == 7 || typ >= 8 || (al == 1 && typ >= 5)))      // 14.273 تمام ردهای SCOB، حتی رد جهت/نوع، همان لحظه لاگ می‌شوند
      /*P294*/{if(TsLogAllowed(2,81)) PrintFormat("TrueSMC MT | REJECT %s typ=%d d=%d e=%.2f sl=%.2f tp=%.2f dd=%.2f rr=%.2f min=%.2f cost=%.2f prog=%.2f leg=%d",
                  MtWhy(why), typ, dir, e0, sl, tg, dd, rr, InpMtMinRR, MtCost(), MtProgress(dir, e0, p0, tg), g_mtLegN);}
   if(strategyBypass5) {if(tk!=0) g_chStage377="BROKER_FILL_REPORTED";else if(why!=15 && why!=68 && why!=17) g_chStage377=StringFormat("CANDIDATE_REJECT_%d",why);}
   AcCandidate(id, typ, dir, BP, why, tk, e0, sl, riskM, acApplied, acForced, acNominal, acVolume);
   g_mtCnt[why]++;
   if(TsResearchOn())
     {
   double slLab = slS;                                                                 // 14.98 لاب: نسخه دوم استاپ = پهن‌تر (اکستریم + InpXlWide×ATR15)؛ ss در خط XLV (استاپ معامله واقعی همان slS است)
   if(InpXlWide > 0.0) { double a15x = MtAtr(g_hAtr15); if(a15x > 0.0) slLab = buy ? slO - InpXlWide * a15x : slO + InpXlWide * a15x; }
   g_xlSlR = sl;                                                                       // 14.134 استاپ واقعی (برای نتیجه‌ی مجازی)
   XlAdd(id, typ, kind, a, dir, al, alT, src, q, (why == 0) ? 1 : 0, why, e0, slO, slLab, tg, p0, zt, zb);
   XlGraph(id, dir, e0);                                                               // 14.168 ویژگی‌های گراف (خط XLG)
   if(InpXl && InpXlCtl && typ >= 5 && typ <= 7 && al == 1 && why != 11 && why != 13 && why != 14 && MathAbs(e0 - slO) > 0.0)   // 14.98 کنترل‌ها: آینه + تصادفی
     {
      XlCtlNow(1, typ, -dir, MathAbs(e0 - slO));
      XlCtlSchedule(typ, dir, MathAbs(e0 - slO));
     }
     }
   if(InpRsOn && ((typ >= 5 && typ <= 7 && al == 1) || typ >= 8) && why != 11 && why != 13 && why != 14)
      /*P294*/{if(TsLogAllowed(2,82)) PrintFormat("TrueSMC RSN | id=%d | typ=%d d=%d | sd=%.0f so=%.0f htf=%d | %s | geo=%s", id, typ, dir, rsD, rsO, (int)rsH, rsT, g_rsGeo);}   // 14.179 هندسه برای آزمون اشتراک ناحیه‌ها   // 14.100 دلیل ورود هر نامزد (ردشده هم)
   string tx = StringFormat("MT%d%s rr=%.1f %s", typ, (a > 0 && typ >= 5) ? StringFormat("/L%d", a) : "", rr, why == 0 ? "" : MtWhy(why));
   if(why == 0 || (InpMtDraw && (al == 1 || typ == 7) && why != 11 && why != 13 && why != 14)) MtDraw(id, buy, e0, sl, tg, tx, why == 0);
   return (why == 0);
  }
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_PoiEntry.mqh>

//--- سشن (8) / سقف-کف روز قبل (9) / فیبو Open روزانه (10): ورود آماده خودشان با تارگت خودشان
bool MtExt(const int typ, const bool buy, const double sl, const double tp)
  {
   return MtCand(typ, 2, 0, buy ? 1 : -1, 0, -1, 0.0, 0.0, sl, sl, tp);
  }

//--- 14.137 اوردر نرم‌افزاری SCOB (ری‌تست): نگه‌داشته می‌شود تا ناحیه لمس شود؛ حذف اگر زمینه تمام شد، ساختار ماژور مقصد شکست، قیمت از استاپ گذشت یا مهلت تمام شد
struct MtPend
  {
   int      typ, kind, a, dir, src, q, id;
   double   zt, zb, slO, slS, tgt;
   datetime t0;
   bool     pb;     // 14.244 اوردر پولبک مادر
  };
MtPend g_pd[];
int g_pdId = 0;
void MtPendRemove(const int i)
  {
   int n = ArraySize(g_pd);
   if(i < 0 || i >= n) return;
   if(i != n - 1) g_pd[i] = g_pd[n - 1];
   ArrayResize(g_pd, n - 1);
  }
void MtPendDel(const int i, const string why)
  {
   /*P294*/{if(TsLogAllowed(2,83)) PrintFormat("TrueSMC PEND | حذف #%d typ=%d a=%d d=%d | %s | ناحیه %.5f-%.5f | sym=%s", g_pd[i].id, g_pd[i].typ, g_pd[i].a, g_pd[i].dir, why, g_pd[i].zb, g_pd[i].zt, _Symbol);}
   AlSend(4, StringFormat("🗑 اوردر لغو شد | %s\n%s | ناحیه %s - %s\nدلیل: %s", _Symbol, AlDir(g_pd[i].dir), AlPx(g_pd[i].zb), AlPx(g_pd[i].zt), why));
   MtPendRemove(i);
  }
void MtPendClearAll(const string why)       // 14.144 حذف همه‌ی اوردرهای باز (پایان زمینه)
  {
   for(int i = ArraySize(g_pd) - 1; i >= 0; i--) MtPendDel(i, why);
  }
//--- 14.74 چاک ماژور تایم‌فریم ورود بعد از ماشه (برخورد POI یا سویپ نقدینگی HTF)؛ SL پشت اکستریم گرب | استاندارد: پشت لبه دور ناحیه
bool     g_rfOn = false, g_rfBuy = false;                  // 14.109 ورود اصلاح‌شده در انتظار (استاپ اولیه بزرگ بود)
double   g_rfSl0 = 0.0;
int      g_rfQ = 0, g_rfBars = 0;
bool g_rfPoi = false;                                              // 14.186 ورودِ اصلاح‌شده هم‌نوع ماشه‌ی POI (بدون ضدگرب)
void MtChCand(const bool buy, const double extreme, const double farEdge, const int q, const double flipFar, const bool poi)
  {
   if(InpPeOn) return; // no legacy triggered-CH entry/context side effects in hybrid
   if(IsNa(extreme)) return;
   if(q == 4) return;                                                  // 14.260 ماشه‌ی سویپ سشن: نه ورود، نه تغییر زمینه، نه بستن معاملات باز
   double avg = (flipFar > 0.0 || poi) ? 0.0 : MathMax(InpMtSlVolK, InpMtSlVolKm) * EntryAvgRange(30);   // 14.147 بافر ضدگرب مادر؛ 14.149 مادر فلیپ‌زون بدون بافر ضدگرب (یک پیپ عبور = Failed)
   double buf = SlBuf() + avg;
   double slO = buy ? extreme - buf : extreme + buf;
   double slS = slO;
   if(InpMtPure)                                                                  // 14.106 SL پشت ساختار M1: دورترین بین اکستریم گرب و سوینگ ماژور M1 (کف/سقف ساختار)
     {
      CTsmcEngine *E1 = (gChB != NULL) ? gChB.Maj() : NULL;
      double sw = (E1 == NULL) ? NA_D : (buy ? E1.mL : E1.mH);
      double base = extreme;
      if(!IsNa(sw) && sw > 0.0) base = buy ? MathMin(extreme, sw) : MathMax(extreme, sw);
      slO = buy ? base - buf : base + buf;
      slS = slO;
     }
   else if(!InpMtSlTight && !IsNa(farEdge) && farEdge > 0.0) slS = buy ? MathMin(slO, farEdge - buf) : MathMax(slO, farEdge + buf);   // 14.93 حالت تنگ: فقط پشت اکستریم گرب، بدون لبه دور ناحیه
   if(flipFar > 0.0) { slO = buy ? flipFar - SlBuf() : flipFar + SlBuf(); slS = slO; }   // 14.149 مادر فلیپ‌زون: استاپ = لبه‌ی دور فلیپ‌زون + اسپرد (SlBuf) فقط؛ نه پشت ساختار ورود، نه بافر ضدگرب
   int bpDir = MtBigPictureDir();
   int chDir = buy ? 1 : -1;
   if(bpDir == 0 || bpDir != chDir)
     {
      AcPreFilter(7, chDir, bpDir, slS);
      /*P294*/{if(TsLogAllowed(2,84)) PrintFormat("TrueSMC FILTER | رد چاک ماشه‌دار: جهت %s با زمینه مجاز %s همسو نیست | sym=%s",
                  chDir > 0 ? "خرید" : "فروش", bpDir > 0 ? "خرید" : bpDir < 0 ? "فروش" : "نامشخص", _Symbol);}
      g_nestNext = false;
      return;
     }
   MtBigCtxSync(); // 14.270 چاک تایم‌فریم ورود فقط ستاپ می‌سازد؛ زمینه را تغییر نمی‌دهد.
   g_nestNext = MtNestTry(buy, q);                                                // 14.187 ناحیه‌ی تو در تو: پله‌ی دوم = اوردر در کوچک‌ترین باکس؛ پله‌ی اول مارکت؛ پله‌ی سوم در InpPrbK
   g_rfPoi = poi;
   // 14.271: هیچ ورود هم‌جهت Big Picture روزانه به انتظار REFINE/هم‌جهتی ساختار تایم‌فریم ورود موکول نمی‌شود.
   // حدضرر همان استاپ ستاپ جاری است؛ کنترل‌های معتبر ریسک و حداقل فاصله در MtCand همچنان اعمال می‌شوند.
   g_rfOn = false;
   if(InpPbOn && !g_nestNext && !InpAllScobTrade)                                                      // 14.244 ریوارد کم در لحظه‌ی چاک → چک ورود پولبک (InpPbPct٪ از اکستریم گرب تا سطح شکست چاک)
     {
      int dirP = buy ? 1 : -1;
      double bidP = SymbolInfoDouble(_Symbol, SYMBOL_BID), askP = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      double eM = buy ? askP : bidP;
      double tgP = MtStructTg(MtEng(), buy);
      double ddM = MathAbs(eM - slS);
      bool okM = (eM > 0.0 && tgP > 0.0 && (tgP - eM) * dirP > 0.0 && ddM > 0.0 && (eM - slS) * dirP > 0.0);
      double rrM = okM ? MathAbs(tgP - eM) / ddM : 0.0;
      if(rrM < InpPbMinRR)
        {
         double endP = (g_pbBrk > 0.0) ? g_pbBrk : eM;
         double lvl = NormalizeDouble(extreme + (endP - extreme) * InpPbPct / 100.0, _Digits);
         bool farther = (eM > 0.0) && (buy ? lvl < eM : lvl > eM);
         double ddP = MathAbs(lvl - slS);
         bool okP = (farther && tgP > 0.0 && (tgP - lvl) * dirP > 0.0 && ddP > 0.0 && (lvl - slS) * dirP > 0.0);
         double rrP = okP ? MathAbs(tgP - lvl) / ddP : 0.0;
         /*P294*/{if(TsLogAllowed(2,85)) PrintFormat("TrueSMC PB | %s ریوارد مارکت %.2f < %.1f | پولبک %.0f%%: سطح %.5f (اکستریم %.5f، شکست چاک %.5f) استاپ %.5f تارگت %.5f ریوارد %.2f | sym=%s",
                     buy ? "خرید" : "فروش", rrM, InpPbMinRR, InpPbPct, lvl, extreme, endP, slS, tgP, rrP, _Symbol);}
         if(okP && rrP >= InpPbMinRR && ArraySize(g_pd) < 24)
           {
            for(int k = ArraySize(g_pd) - 1; k >= 0; k--)
               if(g_pd[k].pb) MtPendDel(k, "چاک ماشه‌دار تازه جایگزین شد");
            int np = ArraySize(g_pd);
            ArrayResize(g_pd, np + 1);
            g_pdId++;
            g_pd[np].typ = 7; g_pd[np].kind = 1; g_pd[np].a = 0; g_pd[np].dir = dirP; g_pd[np].src = 1; g_pd[np].q = q;
            g_pd[np].id = g_pdId; g_pd[np].zt = lvl; g_pd[np].zb = lvl; g_pd[np].slO = slO; g_pd[np].slS = slS;
            g_pd[np].tgt = tgP; g_pd[np].t0 = TimeCurrent(); g_pd[np].pb = true;
            /*P294*/{if(TsLogAllowed(2,86)) PrintFormat("TrueSMC PEND | ثبت #%d typ=7 پولبک d=%d | سطح %.5f | استاپ %.5f | ریوارد %.2f | ابطال با شکست %.5f | sym=%s", g_pdId, dirP, lvl, slS, rrP, tgP, _Symbol);}
            AlSend(2, AlEntryMsg(dirP, lvl, lvl, lvl, slS, 1, 0.0, (InpNoInitialSL && !InpTradeSLTest)));
            PzAdd(StringFormat("%s pullback %s", buy ? "BUY" : "SELL", DoubleToString(lvl, _Digits)), 3);
            AlSticker(dirP);
            g_nestNext = false;
            return;
           }
         if(InpPbRejectLow)
           {
            g_mtCnt[44]++;
            /*P294*/{if(TsLogAllowed(2,87)) PrintFormat("TrueSMC MT | REJECT pb-rr-low typ=7 d=%d e=%.2f sl=%.2f rrMarket=%.2f rrPullback=%.2f min=%.1f | sym=%s", dirP, eM, slS, rrM, rrP, InpPbMinRR, _Symbol);}
            g_nestNext = false;
            return;
           }
        }
     }
   g_mtMomFlip = (flipFar > 0.0);
   MtCand(7, 1, 0, buy ? 1 : -1, 1, q, extreme, extreme, slO, slS);
   g_nestNext = false;
   g_mtMomFlip = false;
  }
//--- 14.109 هر کندل بسته M1: ورود اصلاح‌شده (SL پشت سوینگ ماژور تازه M1) وقتی استاپ کوچک شد
void MtRefineTick()
  {
   // 14.271: ورودهای هم‌جهت Big Picture روزانه نباید برای تأیید ساختار/سوینگ تایم‌فریم ورود معطل شوند.
   g_rfOn = false;
  }

//--- 14.238 تایم‌فریم شمارش عمر اوردر معلق: دستی (InpPendHtf) یا خودکار = نزدیک‌ترین تایم‌فریم استاندارد بالاتر از تایم‌فریم ورود
ENUM_TIMEFRAMES MtPendHtf()
  {
   if(InpPendHtf != PERIOD_CURRENT) return InpPendHtf;
   ENUM_TIMEFRAMES tl[] = {PERIOD_M1, PERIOD_M2, PERIOD_M3, PERIOD_M4, PERIOD_M5, PERIOD_M6, PERIOD_M10, PERIOD_M12, PERIOD_M15, PERIOD_M20, PERIOD_M30,
                           PERIOD_H1, PERIOD_H2, PERIOD_H3, PERIOD_H4, PERIOD_H6, PERIOD_H8, PERIOD_H12, PERIOD_D1, PERIOD_W1};
   int es = PeriodSeconds(InpEntryTF);
   for(int k = 0; k < ArraySize(tl); k++)
      if(PeriodSeconds(tl[k]) > es) return tl[k];
   return InpEntryTF;
  }
void MtPendTick()
  {
   int n = ArraySize(g_pd);
   if(n == 0) return;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID), ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(bid <= 0.0 || ask <= 0.0) return;
   bool fri = MtFriClose();
   for(int i = n - 1; i >= 0; i--)
     {
      int dir = g_pd[i].dir;
      double px = (dir > 0) ? ask : bid;
      if(fri) { MtPendDel(i, "پایان هفته"); continue; }
      if(g_dcBlock) { MtPendDel(i, "سقف سود روزانه"); continue; }
      if(MtDlBlocked()) { MtPendDel(i, "سقف زیان روزانه"); continue; }   // 14.163
      if(MtKD() == 0 || (!InpKidCounter && MtKD() != dir)) { MtPendDel(i, "زمینه تمام شد یا عوض شد"); continue; }
      if(g_pd[i].dir != MtKD() && g_pd[i].t0 < g_mtFlipT) { MtPendDel(i, "جهت عوض شد (خلاف جهت جدید)"); continue; }
      bool price71=Ts71Live((int)InpEntryTF);
      if(price71 && !InpAllScobTrade && g_pd[i].tgt > 0.0 && (g_pd[i].tgt - px) * dir <= 0.0) { MtPendDel(i, "ساختار ماژور شکست بی‌آنکه اوردر فعال شود"); continue; }
      if(price71 && (px - g_pd[i].slS) * dir <= 0.0) { MtPendDel(i, "قیمت از استاپ گذشت"); continue; }
       if(g_pd[i].pb)                                                         // 14.244 عمر اوردر پولبک مادر (کندل تایم‌فریم ورود)
         {
          if(InpPbMaxBars > 0 && (TimeCurrent() - g_pd[i].t0) > (long)InpPbMaxBars * (long)PeriodSeconds(InpEntryTF))
            { MtPendDel(i, StringFormat("مهلت پولبک تمام شد: %d کندل %s بدون برگشت قیمت", InpPbMaxBars, EnumToString(InpEntryTF))); continue; }
         }
       else if(InpAllScobTrade) { }                                                  // 14.265 اوردر اسکوب مهلت ندارد؛ فقط با تغییر جهت / عبور قیمت از استاپ حذف می‌شود
       else if(InpPendMaxBars > 0)                                                 // 14.238 مهلت = N کندل تایم‌فریم بالاتر (بعد از بررسی شکست ساختار/استاپ تا دلیل حذف درست ثبت شود)
         {
          ENUM_TIMEFRAMES htf = MtPendHtf();
          if((TimeCurrent() - g_pd[i].t0) > (long)InpPendMaxBars * (long)PeriodSeconds(htf))
            { MtPendDel(i, StringFormat("مهلت تمام شد: %d کندل %s بدون برگشت قیمت", InpPendMaxBars, EnumToString(htf))); continue; }
         }
       else if((TimeCurrent() - g_pd[i].t0) > (long)(InpScMaxH * 3600.0 * (double)PeriodSeconds(InpStructTF) / 900.0)) { MtPendDel(i, "مهلت تمام شد"); continue; }   // روش قدیمی
      if(!price71) continue; //71 no queued fill from an internal live candle
      bool touch = (dir > 0) ? (ask <= g_pd[i].zt) : (bid >= g_pd[i].zb);
      if(!touch) continue;
      MtPend p = g_pd[i];
      MtPendRemove(i);
      /*P294*/{if(TsLogAllowed(2,88)) PrintFormat("TrueSMC PEND | فعال #%d typ=%d a=%d d=%d | ناحیه %.5f-%.5f | قیمت %.5f | sym=%s", p.id, p.typ, p.a, p.dir, p.zb, p.zt, px, _Symbol);}
      g_alFromPend = true;
      g_pbFill = p.pb;                                                   // 14.244
      g_nestFill = (p.typ == 7 && p.a == 9);                           // 14.187 باکس کوچک زنجیره‌ی تو در تو: فیلترهای شل‌تر + تک‌پله
      MtCand(p.typ, p.kind, p.a, p.dir, p.src, p.q, p.zt, p.zb, p.slO, p.slS);
      g_nestFill = false; g_pbFill = false;
      g_alFromPend = false;
     }
  }
//--- 14.145 عوض‌شدن جهت اسکوب‌ها فقط با چاک ماژور تایم‌فریم ورود (ماشه‌دار یا بی‌ماشه)
void MtDirSync()
  {
   if(!InpKidSoft) return;
   CTsmcEngine *e = (gChB != NULL) ? gChB.Maj() : NULL;
   if(e == NULL) return;
   int nt = e.mTrend;
   if(nt == 0 || nt == g_mtKdLast) return;
   int prev = g_mtKdLast; g_mtKdLast = nt;
   if(prev == 0) { if(g_mtLastDir == 0) g_mtLastDir = nt; return; }     // شروع اکسپرت: فقط ثبت جهت
   /*P294*/{if(TsLogAllowed(2,89)) PrintFormat("TrueSMC MT | جهت اسکوب‌ها با چاک ماژور %s عوض شد → %s", TfName(InpEntryTF), nt > 0 ? "خرید" : "فروش");}
   AlSend(4, StringFormat("🧭 جهت عوض شد | %s\nچاک ماژور %s: جهت اسکوب‌ها از این به بعد %s", _Symbol, TfName(InpEntryTF), AlDir(nt)));
   PpFlip(nt);                                                           // 14.192
   g_mtChAny = nt;                                                       // 14.254
   MtMajClose(nt);                                                       // 14.151 | 14.263 چاک ماژور بی‌ماشه: بستن معاملات خلاف جهت (بدون شرط g_mtLastDir چون مینور/ساب‌مینور آن را عوض می‌کنند)
   g_mtLastDir = nt;
  }
//--- 14.254 | 14.256 آخرین چاک هر سطح (ماژور / مینور / ساب‌مینور، شامل Ch.i و Ch.ii) تایم‌فریم ورود = جهت زمینه (Bias)؛ همه‌ی معاملات خلاف جهت چاک بسته می‌شوند
//    14.256: قبلاً فقط «تغییر mTrend نسبت به آخرین جهت ثبت‌شده» چاک حساب می‌شد؛ شروع Ch.i/Ch.ii هم‌جهتِ جهتِ ثبت‌شده‌ی قبلی (مثلاً مینور بعد از Terminate دوباره صعودی شروع شود) دیده نمی‌شد
//    و Bias نزولی می‌ماند. حالا رویداد خودِ کندل (evBullCH/evBearCH یا rst = شروع Ch.i/Ch.ii) چاک حساب می‌شود، با تغییر mTrend به‌عنوان پشتیبان.
datetime g_entryMajChSeen=0;
void MtEntryMajorChExit()
  {
   McObserve(); // 14.291 explicit major exit overrides ONLY the hedge guard for this event
  }
datetime g_structChSeen[3]={0,0,0};
void MtStructureChExit()
  {
   if(gChA==NULL) return;
   CTsmcEngine *es[3]; es[0]=gChA.Maj(); es[1]=gChA.mi; es[2]=gChA.si;
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *e=es[q]; if(e==NULL) continue;
      int nd=e.evBullCH?1:(e.evBearCH?-1:((e.rst && e.mTrend!=0)?e.mTrend:0));
      if(nd==0) continue;
      int ci=gChA.done[gChA.ci];
      datetime et=e.T[ci]; if(et<=0 || et==g_structChSeen[q]) continue;
      g_structChSeen[q]=et;
      MtCloseOppPositions(nd, q==0?"چاک ماژور تایم‌فریم ساختار":(q==1?"چاک مینور تایم‌فریم ساختار":"چاک ساب‌مینور تایم‌فریم ساختار"));
     }
  }
void MtChAnySync()
  {
   if(!InpChAnyCtx || gChB == NULL) return;
   CTsmcEngine *E3[3]; E3[0] = gChB.Maj(); E3[1] = gChB.mi; E3[2] = gChB.si;
   for(int q = 2; q >= 0; q--)                                            // اول ساب‌مینور، بعد مینور، آخر ماژور: در هم‌کندل ماژور حق تقدم دارد (آخرین نوشتن)
     {
      CTsmcEngine *e = E3[q];
      if(e == NULL) continue;
      int nt = e.mTrend;
      int ev = e.evBullCH ? 1 : (e.evBearCH ? -1 : ((e.rst && nt != 0) ? nt : 0));   // رویداد چاک همین کندل (CH یا شروع Ch.i/Ch.ii)
      int nd = 0;
      if(q == 0) nd = ev;                                                 // ماژور: تغییر mTrend را MtDirSync هم می‌گیرد؛ اینجا فقط رویداد
      else
        {
         int prev = (q == 1) ? g_mtMiLast : g_mtSiLast;
         if(nt != 0) { if(q == 1) g_mtMiLast = nt; else g_mtSiLast = nt; }
         if(ev != 0) nd = ev;                                             // رویداد چاک (حتی اگر هم‌جهت آخرین جهت ثبت‌شده باشد)
         else if(nt != 0 && prev != 0 && nt != prev) nd = nt;            // پشتیبان: تغییر جهت ساختار بدون پرچم رویداد
        }
      if(nd == 0) continue;
      if(q == 0 && (e.evBullCH || e.evBearCH)) MtMajClose(nd);               // 14.263 فقط چاک ماژور واقعی می‌بندد (قبل از شرط «جهت همان است»)
      if(nd == g_mtChAny && g_mtLastDir == nd) continue;                  // جهت زمینه همین است و چیزی برای بستن/تغییر نیست
      /*P294*/{if(TsLogAllowed(2,90)) PrintFormat("TrueSMC CHANY | چاک %s تایم‌فریم ورود %s → جهت زمینه %s | sym=%s", q == 0 ? "ماژور" : (q == 1 ? "مینور (Ch.i)" : "ساب‌مینور (Ch.ii)"), TfName(InpEntryTF), nd > 0 ? "خرید" : "فروش", _Symbol);}
      g_mtChAny = nd;
      g_mtLastDir = nd; g_mtFlipT = TimeCurrent();                        // 14.263 چاک مینور/ساب‌مینور فقط جهت را عوض می‌کند، معامله‌ای نمی‌بندد
     }
  }
//--- 14.196 خروج مادر با BOS ماژور تایم‌فریم ورود (هر کندل بسته ورود)
ulong g_bosCl = 0;   // بلیت مادری که با BOS بسته شد (برای نگه‌داشتن زمینه)
void MtBosExit()
  {
   if(!InpBosExit || gChB == NULL) return;
   CTsmcEngine *e = gChB.Maj();
   if(e == NULL) return;
   int bd = e.evBullBOS ? 1 : (e.evBearBOS ? -1 : 0);
   if(bd == 0) return;
   int ci = gChB.done[gChB.ci];
   datetime tb = e.T[ci];                                          // بازشدن کندل BOS؛ فقط معامله‌ی بازشده قبل از آن
   double px = (bd > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_BID) : SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   for(int i = ArraySize(g_mtP) - 1; i >= 0; i--)
     {
      if(g_mtP[i].typ != 7 || g_mtP[i].dir != bd || g_mtP[i].t0 > tb) continue;
      double D = MathAbs(g_mtP[i].e0 - g_mtP[i].sl0);
      if(D <= 0.0 || !PositionSelectByTicket(g_mtP[i].tk)) continue;
      double r = (px - g_mtP[i].e0) * bd / D;
      if(r < InpBosMinR) continue;
      if(g_mtP[i].tk == g_mtMotherTk && InpBosKeepCtx) g_bosCl = g_mtP[i].tk;
      bool ok = TsClose(g_mt,g_mtP[i].tk);
      /*P294*/{if(TsLogAllowed(2,91)) PrintFormat("TrueSMC BOSX | id=%d typ=7 d=%d | بستن مادر با BOS ماژور %s | سود %.2fR | %s | sym=%s", g_mtP[i].id, bd, TfName(InpEntryTF), r, ok ? "ok" : "خطا", _Symbol);}
     }
  }
//--- 14.253 تشکیل اسکوب مخالف در تایم‌فریم ورود: همه‌ی معاملات خلاف جهت آن اسکوب بسته می‌شوند (اسکوب نزولی d=0 → لانگ‌ها | اسکوب صعودی d=1 → شورت‌ها)
void MtCloseOnOppScob(const int d, const int a)
  {
   if(InpPeOn && InpPeHedge) return; // 14.288 opposite positions have independent lifecycles; do NOT close on direction events
   int scDir = (d == 1) ? 1 : -1;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)(InpMagic + 11)) continue;
      if(StringFind(PositionGetString(POSITION_COMMENT), "MT:11:") == 0) continue;   // معاملات سویپ رنج (استراتژی جدا) به اسکوب وابسته نیستند
      long ty = PositionGetInteger(POSITION_TYPE);
      if((scDir > 0 && ty == POSITION_TYPE_SELL) || (scDir < 0 && ty == POSITION_TYPE_BUY))
        {
         bool ok = TsClose(g_mt,tk);
         /*P294*/{if(TsLogAllowed(2,92)) PrintFormat("TrueSMC SCOPX | اسکوب %s تایم‌فریم ورود %s (سطح %d) → بستن معامله #%I64u | %s | sym=%s", scDir > 0 ? "صعودی" : "نزولی", TfName(InpEntryTF), a, tk, ok ? "ok" : "خطا", _Symbol);}
        }
     }
  }
//+------------------------------------------------------------------+
//| رویدادهای SCOB (هر کندل بسته ورود)                                |
//+------------------------------------------------------------------+
void MtBar()
  {
   // 14.274: رویدادهای موتورهای ساختار در RunBoth پیش از MtBar به‌روز شده‌اند؛
   // چاک ماژور مخالف در تایم‌فریم ورود باید قبل از هر ارزیابی/ورود جدید، معاملات جهت قبلی را ببندد.
   MtEntryMajorChExit();
   MtBigCtxSync();                                          // 14.271 زمینه روزانه پیش از هر پردازش تایم‌فریم ورود تثبیت می‌شود
   RgScan();                                                // 14.174 استراتژی آزمایشی سویپ رنج
   // جهت مجاز ورود همچنان از Big Picture روزانه می‌آید؛ چاک ماژور تایم‌فریم ورود فقط ماشه‌ی خروج معاملات خلاف جهت است.
   // MtStructureChExit / MtChAnySync / MtDirSync عمداً در مسیر معاملاتی اجرا نمی‌شوند.
   if(InpDirFlipClose && g_mtMajDir != 0) MtCloseCounter(g_mtMajDir, g_mtMajT);   // 14.263 شبکه‌ی ایمنی (اگر بستن با چاک ماژور خطا خورد): فقط معاملاتی که قبل از آخرین چاک ماژور باز شده‌اند؛ معاملات بعد از آن (ورود با جهت مینور) دست نمی‌خورند
   if(InpRsOn) { RsPoll(); if(InpRsScoreOn) RsDirUpdate(); }
   MtRefineTick();                                          // 14.109                  // 14.100 ژورنال رویدادها و جهت امتیازی
   if(g_mtCtx != 0 && g_mtFailL > 0.0 && Ts71Contains((int)InpEntryTF,iTime(_Symbol,InpEntryTF,1)))                      // Failed: کلوز کندل ورود آن‌سوی ناحیه/نقدینگی منبع
     {
      double c1 = iClose(_Symbol, InpEntryTF, 1);
      double vh = g_mtFailZ ? iHigh(_Symbol, InpEntryTF, 1) : c1, vl = g_mtFailZ ? iLow(_Symbol, InpEntryTF, 1) : c1;   // 14.81 ناحیه با سایه، نقدینگی با Close
      if(c1 > 0.0 && (g_mtCtx > 0 ? vl < g_mtFailL : vh > g_mtFailL)) { g_mtUndet = true; MtCtxEnd("ناحیه/نقدینگی M15 Failed"); }
     }
   MtLegSync();
   double avg = InpMtSlVolK * EntryAvgRange(30);
   for(int kind = 0; kind < 2; kind++)
     {
      CChain *ch = (kind == 0) ? gChA : gChB;
      if(ch == NULL) continue;
      if(kind != 1) continue; // E8 HTF structures/zones are context, never direct SCOB entries
      if(!InpPeOn && kind == 0 && !InpMtScob15) continue;                 // 14.138 اسکوب تایم‌فریم بالاتر (ساختار) اصلاً بررسی/ترید نمی‌شود
      for(int a = 0; a < 3; a++)
        {
         CTsmcScob *sc = ch.sc[a];
         if(sc == NULL || sc.E==NULL || !PeScobEntryTf8(kind,(int)sc.E.tf,(int)InpEntryTF)) continue;
         for(int d = 0; d < 2; d++)
           {
            string kk = IntegerToString(kind) + "|" + IntegerToString(a) + "|" + IntegerToString(d) + "|" + EvKey(sc, d);
            if(MtHas(g_mtSeen, kk)) continue;
            if(!ScFresh(sc, d, ch))
              {
               if(sc.evOn[d])
                 {
                  /*P294*/{if(TsLogAllowed(2,93)) PrintFormat("TrueSMC SCOB_SKIP | علت=رویداد تازه نیست/خارج از پنجره کندل | TF=%s سطح=%d جهت=%s evC=%d last=%d | sym=%s", kind == 0 ? TfName(InpStructTF) : TfName(InpEntryTF), a, d == 1 ? "BUY" : "SELL", sc.evC[d], ch.done[ch.ci], _Symbol);}
                  MtAdd(g_mtSeen, kk, 300);
                 }
               continue;
              }
            int peScPermit=0;long peScConfirmed=0;
            if(InpPeOn)
              {
               MtAdd(g_mtSeen, kk, 300); // discovery de-dup only; registered SCOB may await matching direction
               bool hasZone=!IsNa(sc.evZt[d]) && !IsNa(sc.evZb[d]) && MathIsValidNumber(sc.evZt[d]) && MathIsValidNumber(sc.evZb[d]) && sc.evZt[d]>sc.evZb[d] && sc.evZb[d]>0;
               peScPermit=PeScobPermit(sc.evLiq[d],sc.evFl[d],hasZone);
               if(peScPermit==0)
                 {
                  g_peZoneScSkip++;
                  /*P294*/{if(TsLogAllowed(2,94)) PrintFormat("TrueSMC PE_SCOB_SKIP | kind=%d a=%d d=%d reason=INVALID_SOURCE | sym=%s",kind,a,d==1?1:-1,_Symbol);}
                  continue;
                 }
               if(sc.E==NULL || sc.evC[d]!=ch.done[ch.ci] || sc.evC[d]<0 || sc.evC[d]>=ArraySize(sc.E.T)) continue;
               datetime confirmed=sc.E.T[sc.evC[d]]+PeriodSeconds(sc.E.tf);
               if(confirmed<=(datetime)g_peBoot || confirmed>TimeCurrent() || TimeCurrent()-confirmed>PeriodSeconds(InpEntryTF)) continue;
               peScConfirmed=(long)confirmed;
               // SC5: confirmed event is eligible without a second source-price reaction veto. Exact SL/TP still mandatory.
               if(peScPermit==2) g_peSweep++; else g_pePoiScob++;
               /*P294*/{if(TsLogAllowed(2,95)) PrintFormat("TrueSMC %s | kind=%d a=%d d=%d confirmed=%I64d bias=%d | sym=%s",peScPermit==2?"PE_SWEEP":"PE_POI_SCOB",kind,a,d==1?1:-1,(long)confirmed,MtBigPictureDir(),_Symbol);}
              }
            TPlan p;
            int cat = kind * 3 + a;
            if(!ScPlan(sc, d, cat, p, true, true))
              {
               /*P294*/{if(TsLogAllowed(2,96)) PrintFormat("TrueSMC SCOB_SKIP | علت=ScPlan نامعتبر | TF=%s سطح=%d جهت=%s evOn=%d evC=%d evT=%.5f evB=%.5f | sym=%s", kind == 0 ? TfName(InpStructTF) : TfName(InpEntryTF), a, d == 1 ? "BUY" : "SELL", (int)sc.evOn[d], sc.evC[d], sc.evT[d], sc.evB[d], _Symbol);}
               MtAdd(g_mtSeen, kk, 300);
               continue;
              }
            // فقط پس از ساخته‌شدن کامل برنامه ورود، رویداد مصرف‌شده علامت می‌خورد.
            MtAdd(g_mtSeen, kk, 300);
            bool buy = (d == 1);
            int bpC = MtBigPictureDir();                                       // 14.278 اول محاسبه تا g_mtCtxS/g_mtCtxState تازه باشند
            /*P294*/{if(TsLogAllowed(2,97)) PrintFormat("TrueSMC SCOB_CANDIDATE | TF=%s سطح=%d جهت=%s BiasBig=%d S=%d st=%s sc=%.2f z=%.5f-%.5f SL=%.5f src=%d er=%.2f tr=%.2f | sym=%s", kind == 0 ? TfName(InpStructTF) : TfName(InpEntryTF), a, d == 1 ? "BUY" : "SELL", bpC, g_mtCtxS, MtCtxStateName(g_mtCtxState), MtCtxRiskScale(d == 1 ? 1 : -1), sc.evB[d], sc.evT[d], p.sl, p.src, MtRegEr(), MtRegTr((sc.evB[d] + sc.evT[d]) * 0.5), _Symbol);}   // 14.281 er/tr برای تحلیل گیت رژیم
            int dir = buy ? 1 : -1;
            double buf = SlBuf() + avg;
            double slO = buy ? sc.evB[d] - buf : sc.evT[d] + buf;
            double slS = InpMtSlTight ? slO : (buy ? MathMin(p.sl - avg, slO) : MathMax(p.sl + avg, slO));   // 14.93 حالت تنگ: فقط پشت اکستریم گرب
            int src = sc.evFl[d] ? 2 : (sc.evLiq[d] ? 0 : 1);
            int qq = SdArmedQ(dir);
            if(InpPeOn)
              {
               // Snapshot confirmed geometry/SL BEFORE direction agreement. Never discard solely
               // because current bias is neutral/opposite; PeScobTick rechecks on EVERY quote.
               double rawStop377=TsScobStop10(buy,src,sc.evScTop10[d],sc.evScBot10[d],sc.evZt[d],sc.evZb[d],sc.evX[d],sc.evLv[d]);
               PrintFormat("TrueSMC S52_SCOB_STOP | confirmed=%I64d tf=%s layer=%d dir=%d src=%d stopOwner=%s rawSL=%.8f sweepExtreme=%.8f sourceLevel=%.8f scTop=%.8f scBot=%.8f sourceTop=%.8f sourceBot=%.8f validBoundary=%d spreadApplied=AT_SEND_ONCE",peScConfirmed,TfName(sc.E.tf),a,dir,src,src==0?"NATIVE_SWEEP_EXTREME":(src==2?"FLIP":"POI"),rawStop377,sc.evX[d],sc.evLv[d],sc.evScTop10[d],sc.evScBot10[d],sc.evZt[d],sc.evZb[d],(int)TsExactPositive377(rawStop377));
               string targetMode53="";
               double rawTarget377=TsScobTarget53(sc.E,buy,src,targetMode53,sc.evSource47[d]);
               if(src==2) PrintFormat("TrueSMC FLIP54_RETURN_TARGET | confirmed=%I64d tf=%s layer=%d dir=%d mode=%s rawTarget=%.8f owner=EXACT_SAME_STRUCTURE rrRewrite=0",peScConfirmed,TfName(sc.E.tf),a,dir,targetMode53,rawTarget377);
               long touch9=(sc.evTouch9[d]>=0 && sc.evTouch9[d]<ArraySize(sc.E.T))?(long)sc.E.T[sc.evTouch9[d]]+PeriodSeconds(sc.E.tf):0;
               PeScobArm(kind,a,dir,src,qq,peScPermit,peScConfirmed,sc.evT[d],sc.evB[d],rawStop377,rawStop377,sc.evZt[d],sc.evZb[d],sc.evOrigin357[d],rawStop377,rawTarget377,sc.E,sc.evProof9[d],(long)sc.evCut9[d],touch9,sc.evKind9[d],sc.evLv[d],sc.evSource47[d],sc.evEvent47[d],sc);
               continue;
              }
            if(!InpPeOn && kind == 1 && !InpAllScobTrade && InpScPend && InpMtPure && !g_dcBlock && (MtKD() == dir || (InpKidCounter && MtKD() != 0)) && MtScAllowed(a))   // 14.273 حالت همه SCOBها: ورود مستقیم در لحظه تشکیل، بدون صف/گیت پندینگ
              {
               double bidN = SymbolInfoDouble(_Symbol, SYMBOL_BID), askN = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
               double zt = sc.evT[d], zb = sc.evB[d];
               double dist = buy ? askN - zt : zb - bidN;
               double a15n = MtAtr(g_hAtr15);
               bool sameC = (sc.evK[d] != NA_I && sc.evK[d] == sc.evC[d]);   // 14.141 کندل اسکوب = کندل تکمیل‌کننده → مارکت فوری
               bool nearMk = (InpScAllPend && InpScNearMkt && !sameC && a15n > 0.0 && dist <= InpScNearAtr * a15n);   // 14.150 قیمت نزدیک/داخل ناحیه = مارکت (بعد از شرط ریوارد از لبه)
               bool usePend = InpScAllPend ? (!sameC && !nearMk) : (a15n > 0.0 && dist > InpScNearAtr * a15n);   // 14.141 همه‌ی اسکوب‌ها اوردر (جز هم‌کندل)؛ 14.150 نزدیک = مارکت؛ خاموش = فقط دور از قیمت
               double tg0 = InpKidTgt ? MtKidTg(buy) : MtStructTg(MtEng(), buy);
               if((usePend || nearMk) && InpScAllPend)                         // ریوارد از لبه‌ی ناحیه تا تارگت (برای اوردر و مارکت نزدیک): کمتر از حداقل = اصلاً اوردر ثبت نشود
                 {
                  double eP = buy ? zt : zb, ddP = MathAbs(eP - slS);
                  bool tgOk = (tg0 > 0.0 && (tg0 - eP) * dir > 0.0 && ddP > 0.0);
                  double rrP = tgOk ? MathAbs(tg0 - eP) / ddP : 0.0;
                  double needP = InpKidTgt ? ((src == 2 && InpFlipScobOn) ? MathMax(InpKidMinRR, InpFlipMinRR) : InpKidMinRR) : InpTLRoomR;   // 14.234 اوردر فلیپ‌زون هم با حداقل ریواردِ فلیپ
                  if(InpKidMinRR <= 0.0 && !(src == 2 && InpFlipScobOn && InpFlipMinRR > 0.0)) needP = 0.0;   // 14.250 حداقل ریوارد بچه/فلیپ خاموش: اوردر بدون چک ریوارد (حتی بدون تارگت)
                  if(!InpAllScobTrade && InpMinRR2 > 0.0 && tgOk && rrP < InpMinRR2)                       // 14.259 حداقل ریوارد ۲ برای اوردر هم (حتی با InpAllScobTrade)
                    {
                     g_pdRej++; g_mtCnt[44]++;
                     /*P294*/{if(TsLogAllowed(2,98)) PrintFormat("TrueSMC PEND | رد ثبت typ=6 a=%d d=%d | ریوارد از لبه %.2f < %.1f | sym=%s", a, dir, rrP, InpMinRR2, _Symbol);}
                     continue;
                    }
                if(!InpAllScobTrade && needP > 0.0 && (!tgOk || rrP < needP))
                    {
                     g_pdRej++; g_mtCnt[44]++;
                     /*P294*/{if(TsLogAllowed(2,99)) PrintFormat("TrueSMC PEND | رد ثبت typ=6 a=%d d=%d | ناحیه %.5f-%.5f | استاپ %.5f | تارگت %.5f | ریوارد از لبه %.2f < %.1f | sym=%s", a, dir, zb, zt, slS, tg0, rrP, needP, _Symbol);}
                     continue;
                    }
                 }
               if(usePend && ArraySize(g_pd) >= (InpAllScobTrade ? 200 : (InpScAllPend ? 24 : 8)))
                 {
                  if(InpScAllPend) { /*P294*/{if(TsLogAllowed(2,100)) PrintFormat("TrueSMC PEND | صف پر است (۲۴)؛ اسکوب رد شد | sym=%s", _Symbol);} continue; }
                  usePend = false;
                 }
               if(usePend)                                                      // اوردر نرم‌افزاری
                 {
                  int np = ArraySize(g_pd);
                  ArrayResize(g_pd, np + 1);
                  g_pdId++;
                  g_pd[np].typ = 6; g_pd[np].kind = kind; g_pd[np].a = a; g_pd[np].dir = dir; g_pd[np].src = src; g_pd[np].q = qq;
                  g_pd[np].id = g_pdId; g_pd[np].zt = zt; g_pd[np].zb = zb; g_pd[np].slO = slO; g_pd[np].slS = slS;
                  g_pd[np].tgt = (tg0 > 0.0 && (tg0 - (buy ? askN : bidN)) * dir > 0.0) ? tg0 : 0.0;
                  g_pd[np].t0 = TimeCurrent(); g_pd[np].pb = false;
                  /*P294*/{if(TsLogAllowed(2,101)) PrintFormat("TrueSMC PEND | ثبت #%d typ=6 a=%d d=%d src=%d | ناحیه %.5f-%.5f | فاصله %.5f | استاپ %.5f | ابطال با شکست %.5f | sym=%s", g_pdId, a, dir, src, zb, zt, dist, slS, g_pd[np].tgt, _Symbol);}
                  AlSend(2, AlEntryMsg(dir, zb, zt, (dir > 0 ? zt : zb), slS, 1, 0.0, (InpNoInitialSL && !InpTradeSLTest)));   // 14.163 قالب جدید
                  PzAdd(StringFormat("%s pending %s", dir > 0 ? "BUY" : "SELL", DoubleToString(dir > 0 ? zt : zb, _Digits)), 3);   // 14.192
                  AlSticker(dir);
                  continue;
                 }
              }
            MtCand(kind == 0 ? 5 : 6, kind, a, dir, src, qq, sc.evT[d], sc.evB[d], slO, slS); // legacy only; hybrid registered above
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| مدیریت معاملات مربی: ریسک‌فری + ثبت نتیجه                          |
//+------------------------------------------------------------------+
//--- 14.137 قدرت ایمپالس در جهت معامله (۰ تا ۱): حرکت N کندل M1 اخیر نسبت به ATR15
double g_impMv = 0.0; datetime g_impBar = 0;
double MtImpulse(const int dir)
  {
   datetime b = iTime(_Symbol, PERIOD_M1, 0);
   if(b != g_impBar)
     {
      g_impBar = b;
      double c1 = iClose(_Symbol, PERIOD_M1, 1), c6 = iClose(_Symbol, PERIOD_M1, 1 + (int)InpTLAdBars);
      double a = MtAtr(g_hAtr15);
      g_impMv = (c1 > 0.0 && c6 > 0.0 && a > 0.0) ? (c1 - c6) / a : 0.0;
     }
   if(InpTLAdImpK <= 0.0) return 0.0;
   return MathMax(0.0, MathMin(1.0, g_impMv * dir / InpTLAdImpK));
  }
//--- 14.142 میانگین دامنه (سقف−کف) n کندل بسته‌ی اخیر تایم‌فریم؛ یک‌بار در هر کندل
double MtAvgRange(const ENUM_TIMEFRAMES tf, const int n)
  {
   static datetime bt = 0;
   static double v = 0.0;
   datetime b = iTime(_Symbol, tf, 0);
   if(b == bt && v > 0.0) return v;
   double s = 0.0; int c = 0;
   for(int k = 1; k <= n; k++)
     {
      double h = iHigh(_Symbol, tf, k), l = iLow(_Symbol, tf, k);
      if(h > 0.0 && l > 0.0 && h >= l) { s += h - l; c++; }
     }
   bt = b; v = (c > 0) ? s / c : 0.0;
   return v;
  }
void XoFinishReal(const int id, const double rReal, const double hwR)   // 14.279 نتیجه‌ی واقعی بروکر جای پایان نرم‌افزاری: XLO معاملات واقعی دیگر صبر نمی‌کند تا حدضرر نرم‌افزاری بخورد؛ با بسته‌شدن واقعی همان لحظه با R واقعی ثبت می‌شود (end=4)
  {
   for(int i = ArraySize(g_xo) - 1; i >= 0; i--)
     {
      if(g_xo[i].id != id) continue;
      /*P294*/{if(TsLogAllowed(3,102)) PrintFormat("TrueSMC XLO | id=%d typ=%d a=%d why=%d d=%d hr=%d dow=%d h4=%d h1=%d | R=%.2f mfe=%.2f hold=%d end=4 | D=%.5f e=%.5f a15=%.5f aD=%.5f sp=%.5f | er1=%.2f er4=%.2f dev=%.2f | cst=%.5f aT=%.5f | sym=%s",
                  g_xo[i].id, g_xo[i].typ, g_xo[i].a, g_xo[i].why, g_xo[i].dir, g_xo[i].hr, g_xo[i].dow, g_xo[i].h4, g_xo[i].h1,
                  rReal, hwR, (int)((TimeCurrent() - g_xo[i].t0) / 60),
                  g_xo[i].D, g_xo[i].e0, g_xo[i].a15, g_xo[i].aD, g_xo[i].sp, g_xo[i].er1, g_xo[i].er4, g_xo[i].dev, g_xo[i].cst, g_xo[i].aTs, _Symbol);}
      int n = ArraySize(g_xo);
      if(i != n - 1) g_xo[i] = g_xo[n - 1];
      ArrayResize(g_xo, n - 1);
      return;
     }
  }
void TlxFinishReal(const int id)     // 14.279 پایان آزمایشگاه تریل و مسیر M1 با بسته‌شدن واقعی معامله (قبلاً تا دوساعت بعد از بسته‌شدن واقعی به‌صورت خیالی ادامه می‌یافت و مسیر/مفهوم MFE را خراب می‌کرد)
  {
   for(int i = ArraySize(g_tlx) - 1; i >= 0; i--)
     {
      if(g_tlx[i].id != id) continue;
      string t = "";
      for(int c = 0; c < TLX_N; c++) t += StringFormat(" %.2f", g_tlx[i].done[c] ? g_tlx[i].r[c] : 0.0);
      /*P294*/{if(TsLogAllowed(3,103)) PrintFormat("TrueSMC TLX | id=%d d=%d hw=%.2f |%s", g_tlx[i].id, g_tlx[i].dir, g_tlx[i].hwUsd / MathMax(g_tlx[i].d0, _Point), t);}
      PthPrint(i, 4);
      int m2 = ArraySize(g_tlx);
      if(i != m2 - 1) g_tlx[i] = g_tlx[m2 - 1];
      ArrayResize(g_tlx, m2 - 1);
      return;
     }
  }
// 14.291 actual per-position order adapter. No same-symbol/global close operation.
void MtAdaptiveManage(const int i)
  {
   if(InpCycleGuardian) return; // 14.341 obsolete AUTO exit manager disabled, including its side effects
   AxRefresh();
   if(!AxFresh()) return; // no fixed-R fallback; existing server protection, IF ANY, remains. NoInitialSL may have NONE.
   ulong tk=g_mtP[i].tk;
   if(!PositionSelectByTicket(tk)) return;
   int dir=g_mtP[i].dir;
   double px=SymbolInfoDouble(_Symbol,dir>0?SYMBOL_BID:SYMBOL_ASK);
   if(!MathIsValidNumber(px) || px<=0.0) return;
   AxConfig c;
   c.peakOn=InpCtOn;c.trailOn=InpTrOn;c.failOn=InpAxFailExit;
   c.reactionOn=InpAxReactionExit;c.reactionR=InpAxReactionR;
   c.armR=InpCtArmR;c.giveR=InpCtGiveR;c.startR=InpTrLockStartR;
   c.armAtr=InpAxArmAtr;c.giveAtr=InpAxGiveAtr;c.hardAtr=InpAxHardAtr;c.hardFrac=InpAxHardFrac;
   c.trailAtr=InpAxTrailAtr;c.trailFrac=InpAxTrailFrac;c.bufferAtr=InpAxBufferAtr;
   AxPosition p;
   p.dir=dir;p.opened=(long)g_mtP[i].t0;p.entry=g_mtP[i].e0;p.distance=MathAbs(p.entry-g_mtP[i].sl0);
   p.peakR=g_mtP[i].hwm;p.current=px;p.entryAtr=g_mtP[i].axEntryAtr;p.peakAtr=g_mtP[i].axPeakAtr;p.cost=MathMax(0.0,MtCost()-MathMax(0.0,SymbolInfoDouble(_Symbol,SYMBOL_ASK)-SymbolInfoDouble(_Symbol,SYMBOL_BID))); // executable gain already includes spread; commission only
   AxDecision d;AxDecide(c,g_axFeature,p,d);
   if(g_mtP[i].axLogBar!=g_axFeature.bar || g_mtP[i].axState!=d.state)
     {
      g_mtP[i].axLogBar=g_axFeature.bar;g_mtP[i].axState=d.state;
      /*P294*/{if(TsLogAllowed(2,104)) PrintFormat("TrueSMC AX_DECISION | id=%d d=%d state=%d reason=%d hw=%.4f currentR=%.4f vol=%.5f armPrice=%.5f givePrice=%.5f hardGivePrice=%.5f | sym=%s",
                  g_mtP[i].id,dir,d.state,d.reason,p.peakR,(px-p.entry)*dir/p.distance,d.volatility,d.arm,d.give,d.hardGive,_Symbol);}
     }
   if(d.closeNow)
     {
      if(TimeCurrent()-g_mtP[i].ctT<1) return;
      bool ok=TsClose(g_mt,tk);uint rc=g_mt.ResultRetcode();
      bool done=ok && rc==TRADE_RETCODE_DONE;
      g_mtP[i].ctT=TimeCurrent();
      if(TsLastCloseSent()) /*P294*/{if(TsLogAllowed(1,105)) PrintFormat("TrueSMC AX_EXIT | id=%d d=%d reason=%d ok=%d rc=%u hw=%.4f r=%.4f | sym=%s",g_mtP[i].id,dir,d.reason,(int)done,rc,p.peakR,(px-p.entry)*dir/p.distance,_Symbol);}
      return;
     }
   if(!d.haveStop) return;
   double tick=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   if(tick<=0.0) return;
   // Round away from current price so broker tick normalization cannot tighten the requested gap.
   double want=NormalizeDouble((dir>0?MathFloor(d.stop/tick):MathCeil(d.stop/tick))*tick,_Digits);
   double currentSL=PositionGetDouble(POSITION_SL),tp=PositionGetDouble(POSITION_TP);
   double virtualSL=TsVirtualSL(tk);
   if(InpNoInitialSL && virtualSL>0.0 && (want-virtualSL)*dir<=0.0) return; // skip NO-OP, do not impose a new step on virtual trail
   double step=MathMax(tick,MathMax(0.0,InpTrStepR)*p.distance);
   if(currentSL>0.0 && (want-currentSL)*dir<step-1e-9) return;
   double minGap=(double)MathMax(SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL),SymbolInfoInteger(_Symbol,SYMBOL_TRADE_FREEZE_LEVEL))*_Point+tick;
   if(want<=0.0 || (px-want)*dir<=minGap) return;
   // Retry no more than once per second; never mark a rejected modification as successful.
   if(TimeCurrent()-g_mtP[i].ctT<1) return;
   g_mtP[i].ctT=TimeCurrent();
   bool ok=TsModify(g_mt,tk,want,tp);uint rc=g_mt.ResultRetcode();
   if(ok && (InpNoInitialSL || rc==TRADE_RETCODE_DONE)) g_mtP[i].be=true;
   /*P294*/{if(TsLogAllowed(2,106)) PrintFormat("TrueSMC AX_TRAIL | id=%d sl=%.5f prior=%.5f ok=%d rc=%u | sym=%s",g_mtP[i].id,want,currentSL,(int)(ok && (InpNoInitialSL || rc==TRADE_RETCODE_DONE)),rc,_Symbol);}
  }

void MtManage()
  {
   for(int i = ArraySize(g_mtP) - 1; i >= 0; i--)
     {
      ulong tk = g_mtP[i].tk;
      if(!PositionSelectByTicket(tk))
        {
         double pl=0.0,exitTP367=g_mtP[i].tp;bool exitTPKnown367=g_mtP[i].tpKnown367;
         string tpSource367=exitTPKnown367?"LAST_POSITION_SNAPSHOT":"UNAVAILABLE";
         int reason=-1;
         if(HistorySelectByPosition(tk))
           {
            for(int k = HistoryDealsTotal() - 1; k >= 0; k--)
              {
               ulong dt = HistoryDealGetTicket(k);
               if(dt == 0) continue;
               pl += HistoryDealGetDouble(dt, DEAL_PROFIT) + HistoryDealGetDouble(dt, DEAL_COMMISSION) + HistoryDealGetDouble(dt, DEAL_SWAP);
               if((HistoryDealGetInteger(dt,DEAL_ENTRY)==DEAL_ENTRY_OUT || HistoryDealGetInteger(dt,DEAL_ENTRY)==DEAL_ENTRY_OUT_BY) && reason<0)
                 {
                  reason=(int)HistoryDealGetInteger(dt,DEAL_REASON);double observedTP367=0;
                  ulong exitOrder367=(ulong)HistoryDealGetInteger(dt,DEAL_ORDER);
                  if(exitOrder367>0 && HistoryOrderGetDouble(exitOrder367,ORDER_TP,observedTP367))
                    {exitTP367=observedTP367;exitTPKnown367=true;tpSource367="EXIT_ORDER";}
                 }
              }
           }
         g_mtP[i].tp=exitTP367;g_mtP[i].tpKnown367=exitTPKnown367;
         g_elLed += pl;                                                                       // 14.132 دفتر همین نماد
         /*P294*/{if(TsLogAllowed(1,107)) PrintFormat("TrueSMC MTD | id=%d typ=%d d=%d | R=%+.2f | reason=%d be=%d | e=%.5f sl=%.5f tp=%.5f | hw=%.2f pg=%.2f rk=%.2f pl=%.4f riskMoney=%.4f sym=%s tpKnown=%d tpSource=%s brokerRR=%.4f",
                     g_mtP[i].id, g_mtP[i].typ, g_mtP[i].dir, pl / g_mtP[i].riskM, reason, (int)g_mtP[i].be, g_mtP[i].e0, g_mtP[i].sl0, g_mtP[i].tp, g_mtP[i].hwm,
                     (g_mtP[i].tp > 0.0 && MathAbs(g_mtP[i].tp - g_mtP[i].e0) > 0.0) ? g_mtP[i].hwm * MathAbs(g_mtP[i].e0 - g_mtP[i].sl0) / MathAbs(g_mtP[i].tp - g_mtP[i].e0) : 0.0, g_mtP[i].rk, pl, g_mtP[i].riskM, _Symbol,(int)exitTPKnown367,tpSource367,TsObservedRR367(g_mtP[i].dir,g_mtP[i].e0,g_mtP[i].sl0,exitTP367));}
         double rr0 = pl / g_mtP[i].riskM;
         XoFinishReal(g_mtP[i].id, rr0, g_mtP[i].hwm);   // 14.279 XLO با نتیجه‌ی واقعی بروکر (end=4)
         TlxFinishReal(g_mtP[i].id);                     // 14.279 پایان مسیر/آزمایشگاه همان لحظه
         if(g_mtP[i].typ == 6 && !g_mtP[i].nst) PpPush(rr0);                                  // 14.192 نتیجه‌ی واقعی بچه به دفتر فیلتر
         if(rr0 < -0.3) g_stkLoss++; else g_stkLoss = 0;                                      // 14.163
         MtDlBlocked(); g_dlR += rr0 * (InpMtRisk > 0.0 ? g_mtP[i].rk / InpMtRisk : 1.0);
         AlSend(3, StringFormat("%s نتیجه | %s\n%s | ورود %s | %+.2fR", (rr0 > 0.05 ? "✅" : (rr0 < -0.05 ? "❌" : "➖")), _Symbol, AlDir(g_mtP[i].dir), AlPx(g_mtP[i].e0), rr0));
         if(InpMtPure && g_mtP[i].tk == g_mtMotherTk) g_mtMotherTk = 0;   // 14.114 ورودها مستقل‌اند؛ بسته‌شدن چاک بقیه را نمی‌بندد
         else if(g_mtP[i].tk == g_mtMotherTk)           // 14.82 معامله مادر بسته شد → همه ورودهای داخل آن بسته، منتظر ناحیه/نقدینگی/فلیپ بعدی
           {
            g_mtMotherTk = 0;
            if(rr0 <= -0.5) g_mtLad = 0;                          // 14.89 مادر ضررده: ترمز بچه‌ها بیشتر، ریسک مادر به پایه
            else if(rr0 > 0.1) g_mtLad = MathMin(g_mtLad + 1, InpMtLadMax);   // مادر برنده: پله بعد
            if(!InpCycleGuardian && !MtHoldFree()) MtGovCloseAll();                    // 14.165 در حالت نگهداری ورودهای هم‌جهت با بسته‌شدن مادر نمی‌بندند
            /*P294*/{if(TsLogAllowed(2,108)) PrintFormat("TrueSMC MT | معامله مادر id=%d بسته شد → %s | منتظر ناحیه/نقدینگی/فلیپ بعدی", g_mtP[i].id, MtHoldFree() ? "ورودهای باز می‌مانند" : "همه ورودهای زمینه بسته");}
            if(g_mtCtx != 0 && !(g_bosCl == g_mtP[i].tk && InpBosKeepCtx)) MtCtxEnd("معامله مادر بسته شد");   // 14.196 خروج BOS زمینه را نگه می‌دارد
           }
         int n = ArraySize(g_mtP);
         if(i != n - 1) g_mtP[i] = g_mtP[n - 1];
         ArrayResize(g_mtP, n - 1);
         continue;
        }
      if(PositionGetInteger(POSITION_MAGIC)==(long)(InpMagic+11))
        {
         //367 OBSERVATION ONLY: actual TP/MFE must survive the legacy-manager fence.
         g_mtP[i].tp=PositionGetDouble(POSITION_TP);g_mtP[i].tpKnown367=true;
         double executable367=SymbolInfoDouble(_Symbol,g_mtP[i].dir>0?SYMBOL_BID:SYMBOL_ASK);
         TsObservedPeak367(g_mtP[i].dir,g_mtP[i].e0,g_mtP[i].sl0,executable367,g_mtP[i].hwm);
         continue; // no BE, partial, trail, arbitrary loss close or legacy manager
        }
      if(g_mtP[i].typ == 11)                                            // 14.174 سویپ رنج: SL/TP ثابت؛ فقط سربه‌سر و توقف زمانی
        {
         double d11 = MathAbs(g_mtP[i].e0 - g_mtP[i].sl0);
         int dr11 = g_mtP[i].dir;
         double px11 = (dr11 > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_BID) : SymbolInfoDouble(_Symbol, SYMBOL_ASK);
         double r11 = (d11 > 0.0) ? (px11 - g_mtP[i].e0) * dr11 / d11 : 0.0;
         if(r11 > g_mtP[i].hwm) g_mtP[i].hwm = r11;
         if(InpRgBeR > 0.0 && !g_mtP[i].be && r11 >= InpRgBeR)
           {
            double nsl = g_mtP[i].e0 + dr11 * MtCost(), cs = PositionGetDouble(POSITION_SL);
            if((cs==0.0 || (nsl - cs) * dr11 > 0.0) && TsModify(g_mt,tk, NormalizeDouble(nsl, _Digits), PositionGetDouble(POSITION_TP))) g_mtP[i].be = true;
           }
         if(InpRgMaxHoldH > 0 && TimeCurrent() - g_mtP[i].t0 > (datetime)(InpRgMaxHoldH * 3600)) TsClose(g_mt,tk);
         continue;
        }
      if(g_mtP[i].slv)                                                  // 14.134 پله‌ی دوم: استاپ = استاپ پله‌ی اول (تریل فقط روی پله‌ی اول)
        {
         double slM = 0.0;
         bool mainOk = (g_mtP[i].mtk != 0 && PositionSelectByTicket(g_mtP[i].mtk));
         if(mainOk) slM = PositionGetDouble(POSITION_SL);
         if(!PositionSelectByTicket(tk)) continue;
         if(mainOk)
           {
            double cur2 = PositionGetDouble(POSITION_SL), tp2 = PositionGetDouble(POSITION_TP);
            if(slM > 0.0 && (cur2 == 0.0 || (slM - cur2) * g_mtP[i].dir > 0.0))
               TsModify(g_mt,tk, NormalizeDouble(slM, _Digits), tp2);
            continue;
           }
         g_mtP[i].slv = false;                                          // پله‌ی اول بسته شده: پله‌ی دوم مستقل می‌شود (تریل خودش)
        }
      int dir = g_mtP[i].dir;
      double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID), ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      double px = (dir > 0) ? bid : ask;
      double D = MathAbs(g_mtP[i].e0 - g_mtP[i].sl0);
      if(D <= 0.0) continue;
      double r = (px - g_mtP[i].e0) * dir / D;
      if(r > g_mtP[i].hwm)
        {
         g_mtP[i].hwm = r;
         if(InpAxOn && InpPeOn) { AxRefresh();if(AxFresh()) g_mtP[i].axPeakAtr=MathMax(g_mtP[i].axPeakAtr,MathMax(g_axFeature.atr,g_axFeature.atrLong)); }
        }
      double hw = g_mtP[i].hwm;
      if(InpAxOn && InpPeOn) { MtAdaptiveManage(i);continue; } // one and ONLY one discretionary exit manager
      if(InpCtOn && !g_mtP[i].slv && g_mtP[i].typ != 11)                               // 14.279 ماشه‌ی برگشت از اوج (Peak Reversal Exit): تیک‌به‌تیک؛ فقط وقتی بستنِ الان بهتر از حدضرر فعلی باشد
        {
         if(TimeCurrent() - g_mtP[i].ctT >= 60)                                        // 14.280 تلاش ناموفق (بازار بسته): حداکثر یک تلاش در هر دقیقه (قبلاً ~۲۰۰۰ تلاش/شب لاگ می‌شد)
           {
            double slp = PositionGetDouble(POSITION_SL);
            double slR = (slp > 0.0) ? ((slp - g_mtP[i].e0) * dir) / D : -9.0;
            if(hw >= InpCtArmR && (hw - r) >= InpCtGiveR && r > slR + 0.02)
              {
               bool okc = TsClose(g_mt,tk);
               if(okc) /*P294*/{if(TsLogAllowed(2,109)) PrintFormat("TrueSMC TRL | id=%d خروج با برگشت از اوج: اوج %.2fR → فعلی %.2fR (افت %.2fR، SL=%.2fR) | بسته شد | sym=%s", g_mtP[i].id, hw, r, hw - r, slR, _Symbol);}
               else { g_mtP[i].ctT = TimeCurrent(); /*P294*/{if(TsLogAllowed(2,110)) PrintFormat("TrueSMC TRL | id=%d خروج با برگشت از اوج: اوج %.2fR → فعلی %.2fR (افت %.2fR، SL=%.2fR) | خطا در بستن (بازار بسته؟) — تلاش بعدی حداکثر یک دقیقه بعد | sym=%s", g_mtP[i].id, hw, r, hw - r, slR, _Symbol);} }
               if(okc) continue;
              }
           }
        }
      if(!g_mtP[i].added && g_mtP[i].pst < g_mtP[i].pmax && r >= ((g_mtP[i].pst <= 1) ? InpPrbK : InpPrbK3))   // 14.134 | 14.169 پله‌ی بعدی (دوم در InpPrbK، سوم در InpPrbK3): با همان استاپ فعلی پله‌ی اول
        {
         int stP = g_mtP[i].pst;                                                                        // پله‌های انجام‌شده تا الان
         double shP = g_mtP[i].nst ? MathMax(0.0, 1.0 - InpPrbL1 - InpPrbL2) : ((stP >= g_mtP[i].pmax - 1) ? (1.0 - InpPrbL1 - (stP >= 2 ? InpPrbL2 : 0.0)) : InpPrbL2);   // 14.187 تو در تو: پله‌ی سوم = باقی‌مانده   // سهم ریسک این پله
         g_mtP[i].pst++;
         if(g_mtP[i].pst >= g_mtP[i].pmax) g_mtP[i].added = true;                                       // هر پله فقط یک بار تلاش می‌شود
         double vst2 = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP), vmn2 = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN), vmx2 = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
         double cur1 = PositionGetDouble(POSITION_SL);
         double l2raw = (g_mtP[i].plot > 0.0) ? g_mtP[i].plot : g_mtP[i].lotFull * MathMax(0.0, shP) / (1.0 + MathMax((stP <= 1) ? InpPrbK : InpPrbK3, r));
         double l2 = (vst2 > 0.0) ? MathFloor(l2raw / vst2 + 1e-9) * vst2 : 0.0;
         if(g_mtP[i].plot <= 0.0 && InpPrbRoundUp && l2 < vmn2 - 1e-12 && l2raw >= 0.5 * vmn2) l2 = vmn2;   // 14.172 پله‌ی بعدی کمی زیر حداقل حجم: به حداقل گرد می‌شود
         l2 = MathMin(l2, vmx2);
         double riskAdd = g_mtP[i].riskM * ((g_mtP[i].plot > 0.0 && g_mtP[i].lotFull > 0.0) ? g_mtP[i].plot / g_mtP[i].lotFull : MathMax(0.0, shP));
         bool okCap = InpUnlimitedEntries || !(InpPfMaxRisk > 0.0 && MtPfRisk() + riskAdd > TsCycleBasis370() * InpPfMaxRisk / 100.0);
         if(l2 >= vmn2 - 1e-12 && cur1 > 0.0 && okCap)
           {
            ulong tk2 = MtSend(dir > 0, NormalizeDouble(l2, 2), cur1, 0.0, StringFormat("MT:%d:%d:%d", g_mtP[i].typ, dir > 0 ? 1 : 0, g_mtP[i].id));
            if(tk2 != 0)
              {
               double ep2 = (dir > 0) ? ask : bid;
               if(PositionSelectByTicket(tk2)) ep2 = PositionGetDouble(POSITION_PRICE_OPEN);
               int m2 = ArraySize(g_mtP);
               ArrayResize(g_mtP, m2 + 1);
               g_mtP[m2].tk = tk2; g_mtP[m2].id = g_mtP[i].id + 5000000 * stP; g_mtP[m2].typ = g_mtP[i].typ; g_mtP[m2].dir = dir;
               g_mtP[m2].e0 = ep2; g_mtP[m2].sl0 = cur1; g_mtP[m2].tp = 0.0; g_mtP[m2].riskM = g_mtP[i].riskM;
               AxRefresh();g_mtP[m2].axEntryAtr=AxFresh()?MathMax(g_axFeature.atr,g_axFeature.atrLong):0.0;
               g_mtP[m2].axPeakAtr=g_mtP[m2].axEntryAtr;g_mtP[m2].axLogBar=0;g_mtP[m2].axState=-1;g_mtP[m2].ctT=0;
               g_mtP[m2].flvl = 0.0; g_mtP[m2].fbe = false;   // 14.232 پله‌ی دوم استاپ را از پله‌ی اول می‌گیرد
               g_mtP[m2].tpKnown367=false;g_mtP[m2].pk = 0.0; g_mtP[m2].ld = -99.0; g_mtP[m2].beC = 0.0; g_mtP[m2].be = false; g_mtP[m2].part = false; g_mtP[m2].pdone = true; g_mtP[m2].hwm = 0.0; g_mtP[m2].t0 = TimeCurrent(); g_mtP[m2].rk = g_mtP[i].rk;
               g_mtP[m2].nst = false; g_mtP[m2].slv = true; g_mtP[m2].added = true; g_mtP[m2].pst = 1; g_mtP[m2].pmax = 1; g_mtP[m2].mtk = tk; g_mtP[m2].lotFull = 0.0;
               /*P294*/{if(TsLogAllowed(2,111)) PrintFormat("TrueSMC PRB | id=%d پله‌ی %d در %.2fR | %.2f لات @ %.5f | استاپ %.5f | sym=%s", g_mtP[i].id, stP + 1, r, l2, ep2, cur1, _Symbol);}
              }
           }
         else /*P294*/{if(TsLogAllowed(2,112)) PrintFormat("TrueSMC PRB | id=%d پله‌ی %d رد شد در %.2fR (حجم %.2f، سقف ریسک %s)", g_mtP[i].id, stP + 1, r, l2, okCap ? "ok" : "پر");}
         if(!PositionSelectByTicket(tk)) continue;
        }
      //--- 14.130 پارشال یک‌باره: سود فعلی ≥ InpMtPartR × R → InpMtPartPct٪ حجم بسته؛ SL/تریل بدون تغییر؛ نتیجه در MTD (جمع همه معامله‌ها) و خط PART
      if(InpMtPartR > 0.0 && InpMtPartPct > 0.0 && !g_mtP[i].pdone && r >= InpMtPartR)
        {
         g_mtP[i].pdone = true;                                                         // حتی اگر حجم کم بود، دوباره تلاش نشود
         double vol = PositionGetDouble(POSITION_VOLUME);
         double vst = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP), vmn = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
         double vc = (vst > 0.0) ? MathFloor(vol * InpMtPartPct / 100.0 / vst + 1e-9) * vst : 0.0;
         if(vc >= vmn - 1e-12 && vol - vc >= vmn - 1e-12)
           {
            bool okp = TsPartialClose(g_mt,tk, NormalizeDouble(vc, 2));
            /*P294*/{if(TsLogAllowed(2,113)) PrintFormat("TrueSMC PART | id=%d در %.2fR | بسته %.2f از %.2f لات | %s", g_mtP[i].id, r, vc, vol, okp ? "ok" : "خطا");}
           }
         else /*P294*/{if(TsLogAllowed(2,114)) PrintFormat("TrueSMC PART | id=%d در %.2fR | حجم کم برای پارشال (%.2f لات)", g_mtP[i].id, r, vol);}
        }
      bool dyn = (InpTLMode == 1), hold = (InpTLMode == 2);   // 14.163 حالت نگهداری                                                        // 14.142 تریل پویا
      if(!InpTrOn && !dyn && !hold && InpTLActAtr <= 0.0 && InpTLBeR <= 0.0 && g_mtP[i].flvl <= 0.0) continue;                        // هر دو خاموش = فقط SL اولیه
      double aT = MtAtr(g_hAtrTl);                                                        // 14.116 ATR تایم‌فریم ساختار
      double hwUsd = hw * D;                                                              // بیشترین سود ($) تا الان
      double want = 0.0;
      bool have = false;
      if(g_mtP[i].flvl > 0.0 && (px - g_mtP[i].flvl) * dir >= 0.0)      // 14.232 فلیپ‌زون: قیمت به سقف/کفِ مقابل (جایی که از آن برگشته بود) رسید → ریسک‌فری (ورود + هزینه)
        {
         if(g_mtP[i].beC <= 0.0) g_mtP[i].beC = MtCost();
         want = g_mtP[i].e0 + dir * g_mtP[i].beC; have = true;
         if(!g_mtP[i].fbe) { g_mtP[i].fbe = true; /*P294*/{if(TsLogAllowed(2,115)) PrintFormat("TrueSMC FLBE | id=%d فلیپ‌زون: رسید به %.5f → سربه‌سر روی %.5f (%.2fR) | sym=%s", g_mtP[i].id, g_mtP[i].flvl, want, r, _Symbol);} }
        }
      if(InpTrOn)                                                                         // 14.267 تریلینگ پیوسته: ۲R ریسک‌فری | ۳R حدضرر روی +۱R | بعد از آن فاصله‌ی حدضرر تا قیمت آرام‌آرام تنگ‌تر می‌شود
        {
         if(InpTrBeR > 0.0 && hw >= InpTrBeR)
           {
            if(g_mtP[i].beC <= 0.0) g_mtP[i].beC = MtCost();
            want = g_mtP[i].e0 + dir * g_mtP[i].beC; have = true;
            if(!g_mtP[i].part) { g_mtP[i].part = true; /*P294*/{if(TsLogAllowed(2,116)) PrintFormat("TrueSMC TRL | id=%d ریسک‌فری در %.2fR (بیشترین سود %.2fR) | sym=%s", g_mtP[i].id, r, hw, _Symbol);} }
           }
         if(InpTrLockStartR > 0.0 && hw >= InpTrLockStartR)
           {
            double g0 = MathMax(0.0, InpTrLockStartR - InpTrLockR);                       // فاصله‌ی اولیه‌ی حدضرر تا قیمت (R)
            double xT = hw - InpTrLockStartR;                                              // سود بیشتر از نقطه‌ی شروع
            double gap = MathMax(InpTrMinGapR, g0 / (1.0 + MathMax(0.0, InpTrTight) * xT));
            double lkT = MathMax(InpTrLockR, hw - gap);                                    // حدضرر (R)؛ همیشه رو به جلو، هیچ‌وقت به قیمت نمی‌رسد
            double wT = g_mtP[i].e0 + dir * lkT * D;
            if(!have || (wT - want) * dir > 0.0) { want = wT; have = true; }
            if(lkT >= g_mtP[i].ld + 0.5)
              {
               g_mtP[i].ld = lkT;
               /*P294*/{if(TsLogAllowed(2,117)) PrintFormat("TrueSMC TRL | id=%d تریل: حدضرر روی %.2fR، فاصله تا اوج %.2fR (بیشترین سود %.2fR) | sym=%s", g_mtP[i].id, lkT, hw - lkT, hw, _Symbol);}
              }
           }
        }
      else if(dyn)
        {
         if(InpDynBeR > 0.0 && hw >= InpDynBeR)                                          // مرحله ۱: استاپ روی نقطه‌ی ورود (+هزینه)
           {
            want = g_mtP[i].e0 + dir * MtCost(); have = true;
            if(!g_mtP[i].part)
              {
               g_mtP[i].part = true;
               /*P294*/{if(TsLogAllowed(2,118)) PrintFormat("TrueSMC DYN | id=%d سربه‌سر در %.2fR (بیشترین سود %.2fR) | sym=%s", g_mtP[i].id, r, hw, _Symbol);}
              }
           }
         if(aT > 0.0 && hw >= InpDynStartR)                                              // مرحله ۲: تریل پویا
           {
            double rng = MtAvgRange(InpStructTF, InpDynN);
            double dUsd = InpDynCandK * rng;                                             // اندازه‌ی کندل‌ها
            dUsd = MathMax(InpDynMinAtr * aT, MathMin(InpDynMaxAtr * aT, dUsd));         // دامنه‌ی نوسان (ATR)
            double progA = MathMax(0.0, hwUsd / aT - InpDynStartR * D / aT);             // پیشروی قیمت بعد از شروع (به ATR)
            dUsd = MathMax(InpDynMinAtr * aT, dUsd * MathMax(0.0, 1.0 - InpDynTight * progA));
            double w2d = g_mtP[i].e0 + dir * (hwUsd - dUsd);
            if(!have || (w2d - want) * dir > 0.0) { want = w2d; have = true; }
           }
        }
      else if(hold)                                                                       // 14.163 فقط سربه‌سر؛ خروج اصلی = چاک ماژور مخالف یا استاپ
        {
         if(InpHoldBeR > 0.0 && hw >= InpHoldBeR)
           {
            if(g_mtP[i].beC <= 0.0) g_mtP[i].beC = MtCost();   // 14.165 هزینه فقط یک‌بار (لحظه‌ی ۳R) ثابت می‌شود؛ دیگر با اسپرد شناور نیست
            want = g_mtP[i].e0 + dir * g_mtP[i].beC; have = true;
            if(!g_mtP[i].part) { g_mtP[i].part = true; /*P294*/{if(TsLogAllowed(2,119)) PrintFormat("TrueSMC HOLD | id=%d سربه‌سر در %.2fR (بیشترین سود %.2fR) | sym=%s", g_mtP[i].id, r, hw, _Symbol);} }
           }
         //--- 14.208 پلکان سود: از InpLadStart به بعد حدضرر = (شروع − فاصله) و هر InpLadStep سودِ بیشتر، InpLadInc بالاتر (همیشه فقط به نفع معامله)
         if(InpLadOn && InpLadStart > 0.0 && InpLadStep > 0.0 && hw >= InpLadStart)
           {
            double lkR = (InpLadStart - InpLadGap) + MathFloor((hw - InpLadStart) / InpLadStep + 1e-9) * InpLadInc;
            double wL = g_mtP[i].e0 + dir * lkR * D;
            if(!have || (wL - want) * dir > 0.0) { want = wL; have = true; }
            if(lkR > g_mtP[i].ld + 1e-9)
              {
               g_mtP[i].ld = lkR;
               /*P294*/{if(TsLogAllowed(2,120)) PrintFormat("TrueSMC LAD | id=%d پلکان: حدضرر روی %.2fR (بیشترین سود %.2fR) | sym=%s", g_mtP[i].id, lkR, hw, _Symbol);}
              }
           }
         //--- 14.167 قفل قله‌ی سود (کنار چاک): از InpPkStartR به بعد، استاپ = کسری از «بیشترین سود» (HWM)؛ کسر با بزرگ‌شدن سود بالا می‌رود
         //    چاک مخالف همچنان خروج اصلی است؛ این فقط جلوی پس‌دادن برنده‌ی بزرگ را می‌گیرد (هر کدام زودتر)
         if(InpPkOn && !InpNoLocks && InpPkStartR > 0.0 && hw >= InpPkStartR)
           {
            double fr = MathMin(InpPkFracMax, InpPkFrac0 + InpPkSlope * (hw - InpPkStartR));   // کسر قفل‌شده از قله
            double lockR = hw * fr;                                                              // سودِ قفل‌شده به R
            double wPk = g_mtP[i].e0 + dir * (lockR * D);
            double wBe = (g_mtP[i].beC > 0.0) ? g_mtP[i].e0 + dir * g_mtP[i].beC : wPk;
            if((wBe - wPk) * dir > 0.0) wPk = wBe;                                               // هرگز کمتر از سربه‌سر نشود
            if(!have || (wPk - want) * dir > 0.0) { want = wPk; have = true; }
            if(g_mtP[i].pk < 0.5) { g_mtP[i].pk = 1.0; /*P294*/{if(TsLogAllowed(2,121)) PrintFormat("TrueSMC PK | id=%d قفل قله فعال در %.2fR (قله %.2fR) | قفل %.2fR (%.0f%%) | sym=%s", g_mtP[i].id, r, hw, lockR, fr * 100.0, _Symbol);} }
           }
        }
      else
        {
      if(InpTLBeR > 0.0 && hw >= InpTLBeR)                                                // 14.116 قفل سربه‌سر (اختیاری)
        { want = g_mtP[i].e0 + dir * MtCost(); have = true; }
      double sI = InpTLAdapt ? MtImpulse(dir) : 0.0;                                      // 14.137 تریل تطبیقی
      double actE = InpTLActAtr * (1.0 - InpTLAdActCut * sI);
      if(InpTLActAtr > 0.0 && aT > 0.0 && hwUsd >= actE * aT)
        {
         if(!g_mtP[i].part)
           {
            g_mtP[i].part = true;
            /*P294*/{if(TsLogAllowed(2,122)) PrintFormat("TrueSMC MT | TL فعال id=%d در %.2fR (%.2f$ = %.2f×ATR)", g_mtP[i].id, hw, hwUsd, hwUsd / aT);}
           }
         double dm = InpTLDistAtr;                                                        // 14.116 کم‌شدن فاصله با رشد سود (اختیاری)
         if(InpTLShrink > 0.0) dm = MathMax(InpTLMinDist, InpTLDistAtr - InpTLShrink * (hwUsd / aT - InpTLActAtr));
         if(InpTLAdapt && sI > 0.0) dm = MathMax(MathMin(dm, InpTLAdMinDist), dm * (1.0 - InpTLAdShrink * sI));
         double w2 = g_mtP[i].e0 + dir * (hwUsd - dm * aT);                               // بالاترین سود − فاصله×ATR
         if(!have || (w2 - want) * dir > 0.0) { want = w2; have = true; }
        }
        }
      if(!have) continue;                                                                 // هنوز فعال نشده
      want = NormalizeDouble(want, _Digits);
      double stl = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
      double curSL = PositionGetDouble(POSITION_SL), tpN = PositionGetDouble(POSITION_TP);
      if(curSL != 0.0 && (want - curSL) * dir <= 0.0) continue;                          // فقط به نفع معامله
      if(InpTrOn && curSL != 0.0 && InpTrStepR > 0.0 && (want - curSL) * dir < InpTrStepR * D) continue;   // 14.267 جابه‌جایی خیلی کوچک: اصلاح نمی‌شود
      if(dir > 0 ? (want >= bid - stl - _Point) : (want <= ask + stl + _Point)) continue;
      if(TsModify(g_mt,tk, want, tpN)) g_mtP[i].be = true;
     }
  }

//+------------------------------------------------------------------+
//| حاکم سود: اکوییتی نسبت به بالانس مرجع؛ فعال از Start٪؛ برگشت به Keep٪ اوج = بستن همه |
//+------------------------------------------------------------------+
void MtGovCloseAll()
  {
   if(InpCycleGuardian) return; // 14.341 obsolete AUTO exit manager disabled, including its side effects
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)(InpMagic + 11)) continue;
      if(StringFind(PositionGetString(POSITION_COMMENT), "MT:11:") == 0) continue;
      TsClose(g_mt,tk);
     }
  }
void MtGov()
  {
   if(InpCycleGuardian) return; // 14.341 obsolete AUTO exit manager disabled, including its side effects
   if(InpMtPure) return;                                     // 14.106 حالت خام: حاکم سود خاموش
   if(!InpMtGov || MtHoldFree()) return;                     // 14.165 در حالت نگهداری حاکم سود هم خاموش
   double bal = AccountInfoDouble(ACCOUNT_BALANCE), eq = AccountInfoDouble(ACCOUNT_EQUITY);
   if(bal <= 0.0) return;
   MqlDateTime tm; TimeToStruct(TimeCurrent(), tm);
   int day = tm.year * 400 + tm.day_of_year;
   if(g_govRef <= 0.0 || day != g_govDay)
     {
      g_govRef = bal; g_govPeak = 0.0; g_govArm = false; g_govBlock = false; g_govDay = day;
     }
   double pct = (eq - g_govRef) / g_govRef * 100.0;
   if(!g_govArm && pct >= InpMtGovStart)
     {
      g_govArm = true; g_govPeak = pct;
      /*P294*/{if(TsLogAllowed(2,123)) PrintFormat("TrueSMC MT | GOV فعال شد: سود %.2f%% از بالانس مرجع %.2f", pct, g_govRef);}
     }
   if(!g_govArm) return;
   if(pct > g_govPeak) g_govPeak = pct;
   if(pct <= g_govPeak * InpMtGovKeep / 100.0)
     {
      /*P294*/{if(TsLogAllowed(2,124)) PrintFormat("TrueSMC MT | GOV بستن همه: سود %.2f%% ≤ %.0f%% از اوج %.2f%%", pct, InpMtGovKeep, g_govPeak);}
      MtGovCloseAll();
      g_govArm = false; g_govPeak = 0.0;
      g_govRef = AccountInfoDouble(ACCOUNT_EQUITY);
      g_govBlock = true;
     }
  }

//+------------------------------------------------------------------+
//| 14.132 قفل پس‌دادن سود شناور (به‌ازای نماد)                         |
//| g = (دفتر همین نماد + شناور − مرجع)/بالانس مرجع؛ g ≥ Act → فعال؛    |
//| g ≤ اوج×(1−Give) → بستن همه‌ی معاملات همین نماد و ریست مرجع       |
//+------------------------------------------------------------------+
double MtFloat()
  {
   double s = 0.0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)(InpMagic + 11)) continue;
      s += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
     }
   return s;
  }
void MtEqLock()
  {
   if(InpCycleGuardian) return; // 14.341 obsolete AUTO exit manager disabled, including its side effects
   if(!InpEqLockOn) return;                                       // 14.190 مستقل از حالت نگهداری/InpNoLocks: برداشت سود سبد است، نه کاهش حجم
   double bal = AccountInfoDouble(ACCOUNT_BALANCE);
   if(bal <= 0.0) return;
   if(g_elBase <= 0.0) { g_elBase = bal; g_elLedRef = g_elLed; g_elPeak = 0.0; g_elArm = false; }
   if(InpEqLockRef == 1 && !g_elArm && g_elLed < g_elLedRef) g_elLedRef = g_elLed;   // 14.158 مرجع = کف دفتر بسته‌شده (تا قبل از مسلح‌شدن)
   double cur = g_elLed + MtFloat();
   double g = (cur - g_elLedRef) / g_elBase * 100.0;
   double sH = 0.0, actEff = InpEqLockActR * InpMtRisk, giveAbs = 0.0;   // 14.232 آستانه = InpEqLockActR (به R) × ریسک پایه؛ با تغییر InpMtRisk خودکار هم‌مقیاس می‌شود
   if(InpEqLockDyn)
     {
      datetime b5 = iTime(_Symbol, PERIOD_M5, 0);
      double eNow = cur / g_elBase * 100.0;
      if(b5 != g_elBar)
        {
         if(g_elBar != 0) { double d = MathAbs(eNow - g_elPrevE); g_elSig = (g_elSig <= 0.0) ? d : 0.94 * g_elSig + 0.06 * d; }
         g_elBar = b5; g_elPrevE = eNow;
        }
      if(bal > g_elBalPk) g_elBalPk = bal;
      sH = g_elSig * MathSqrt((double)MathMax(1, InpEqLockHor));
      actEff = MathMax(InpEqLockMinAct, MathMin(InpEqLockMaxAct, InpEqLockKa * sH));
      if(InpEqLockDD && g_elBalPk > 0.0) actEff = MathMax(InpEqLockMinAct * 0.7, actEff * (1.0 - 0.3 * MathMin(1.0, (g_elBalPk - bal) / g_elBalPk * 100.0 / 10.0)));
      giveAbs = InpEqLockKg * sH;
     }
   if(!g_elArm)
     {
      if(g < actEff) return;
      g_elArm = true; g_elPeak = g;
      /*P294*/{if(TsLogAllowed(2,125)) PrintFormat("TrueSMC EQLOCK | فعال: سود %.2f%% (بالانس مرجع %.2f) sym=%s", g, g_elBase, _Symbol);}
      if(InpEqLockDyn) /*P294*/{if(TsLogAllowed(2,126)) PrintFormat("TrueSMC EQLOCK | پویا: نوسان سبد %.3f%% آستانه %.2f%% پس‌دادن مجاز %.2f%% sym=%s", sH, actEff, giveAbs, _Symbol);}
      return;
     }
   if(g > g_elPeak) g_elPeak = g;
   double giveLim = InpEqLockDyn ? MathMax(g_elPeak * InpEqLockGvMin / 100.0, MathMin(g_elPeak * InpEqLockGvMax / 100.0, giveAbs)) : g_elPeak * InpEqLockGive / 100.0;
   if(g <= g_elPeak - giveLim)
     {
      g_elN++;
      /*P294*/{if(TsLogAllowed(2,127)) PrintFormat("TrueSMC EQLOCK | بستن همه #%d: سود %.2f%% ≤ %.0f%% پس‌دادن از اوج %.2f%% (بالانس مرجع %.2f، بالانس فعلی %.2f) sym=%s", g_elN, g, giveLim / MathMax(0.0001, g_elPeak) * 100.0, g_elPeak, g_elBase, bal, _Symbol);}
      MtGovCloseAll();
      g_elArm = false; g_elPeak = 0.0;
      g_elLedRef = cur;                                        // شناور بسته‌شده بعداً وارد دفتر می‌شود؛ مرجع = ارزش لحظه‌ی بستن
      g_elBase = bal;
     }
  }

//+------------------------------------------------------------------+
//| 14.141 سقف سود باز روزانه: اکوییتی ≥ بالانس ابتدای روز سرور × (1+سقف٪) → بستن همه، حذف اوردرها، بدون ورود تا روز بعد |
//+------------------------------------------------------------------+
void MtDayCap()
  {
   if(InpCycleGuardian) return; // 14.341 obsolete AUTO exit manager disabled, including its side effects
   if(!InpDayCapOn || InpDayCapPct <= 0.0 || MtHoldFree()) return;   // 14.165
   double bal = AccountInfoDouble(ACCOUNT_BALANCE), eq = AccountInfoDouble(ACCOUNT_EQUITY);
   if(bal <= 0.0) return;
   MqlDateTime tm; TimeToStruct(TimeCurrent(), tm);
   int day = tm.year * 400 + tm.day_of_year;
   if(g_dcBal <= 0.0 || day != g_dcDay)
     {
      g_dcDay = day; g_dcBal = bal; g_dcBlock = false;               // اولین تیک روز جدید: بالانس مرجع روز
      return;
     }
   if(g_dcBlock) return;
   double pct = (eq - g_dcBal) / g_dcBal * 100.0;
   if(pct < InpDayCapPct) return;
   g_dcN++;
   /*P294*/{if(TsLogAllowed(2,128)) PrintFormat("TrueSMC DAYCAP | #%d سود روز %.2f%% ≥ %.2f%% (بالانس ابتدای روز %.2f، اکوییتی %.2f) → بستن همه و توقف تا فردا | sym=%s", g_dcN, pct, InpDayCapPct, g_dcBal, eq, _Symbol);}
   for(int i = ArraySize(g_pd) - 1; i >= 0; i--) MtPendDel(i, "سقف سود روزانه");
   MtGovCloseAll();
   g_dcBlock = true;
  }

//+------------------------------------------------------------------+
bool MtHasId(const int id)
  {
   for(int i = ArraySize(g_mtP) - 1; i >= 0; i--) if(g_mtP[i].id == id) return true;
   return false;
  }
void MtTick()
  {
   McRetry(); // remains active outside entry hours; failed exits cannot be silently discarded
   ZoRefresh(MtBigPictureDir()); // observe live zone contact BEFORE any candidate routing
   if(g_mtCtx != 0 && g_mtTgtL > 0.0 && Ts71Live((int)InpStructTF))                       // تارگت لمس شد ← پایان زمینه
     {
      double px = (g_mtCtx > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_BID) : SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      if(px > 0.0 && (g_mtTgtL - px) * g_mtCtx <= 0.0) MtCtxEnd("تارگت لمس شد");
     }
   XlTick();
   XlCtlTick();
   {
      static datetime lastXo = 0;                           // 14.134 نتیجه‌ی مجازی نامزدها: یک‌بار در هر کندل M1
      datetime b0 = iTime(_Symbol, PERIOD_M1, 0);
      if(b0 != lastXo) { lastXo = b0; XoBar(); PpBar(); }
   }
   MtPendTick();                                             // 14.137 اوردرهای نرم‌افزاری SCOB
   // MtGuard غیرفعال شد: خروج فقط طبق چاک‌های مجاز و مدیریت حدضرر/تریلینگ
   EqScan();                                                 // 14.197
   // Friday control is already executed at the beginning of OnTick and OnTimer.
   MtManage();
   TgSigTick();                                   // 14.213
   TlxTick();                                                // 14.115 ترکیب‌های مجازی تریل
  }
void MtFlush()
  {
   XlFlushAll();
   XoFlush();                                                // 14.134
   TlxFlushRest();                                           // 14.116
   string s = "";
   for(int w = 0; w < 72; w++) if(g_mtCnt[w] > 0) s += StringFormat(" %s=%d", MtWhy(w), g_mtCnt[w]);
   /*P294*/{if(TsLogAllowed(1,129)) PrintFormat("TrueSMC MT | SUMMARY candidates by outcome:%s", s);}
   /*P294*/{if(TsLogAllowed(1,130)) PrintFormat("TrueSMC MT | SUMMARY 14.145 | نامزد اسکوب با جهت ساختار (بیرون/مخالف زمینه‌ی فعال)=%d", g_mtSoftN);}
   /*P294*/{if(TsLogAllowed(1,131)) PrintFormat("TrueSMC MT | SUMMARY 14.141 | اوردر ردشده با ریوارد از لبه=%d | سقف روزانه فعال‌شده=%d بار", g_pdRej, g_dcN);}
   /*P294*/{if(TsLogAllowed(1,132)) PrintFormat("TrueSMC MT | SUMMARY candidates typ1..10: %d %d %d %d %d %d %d | ses %d pd %d fib %d | taken: %d %d %d %d %d %d %d | ses %d pd %d fib %d",
               g_mtCand[0], g_mtCand[1], g_mtCand[2], g_mtCand[3], g_mtCand[4], g_mtCand[5], g_mtCand[6], g_mtCand[7], g_mtCand[8], g_mtCand[9],
               g_mtTaken[0], g_mtTaken[1], g_mtTaken[2], g_mtTaken[3], g_mtTaken[4], g_mtTaken[5], g_mtTaken[6], g_mtTaken[7], g_mtTaken[8], g_mtTaken[9]);}
  }
void MtInit()
  {
   /*P294*/{if(TsLogAllowed(1,134)) PrintFormat("TrueSMC INITIAL_SL_CFG | version=14.377 tradeSLTest=%d scope=ALL_AUTO reference=INITIAL_FIXED_BROKER_SL_WHEN_ON oldIndividualManagers=DISABLED | sym=%s",(int)InpTradeSLTest,_Symbol);}
   if(false) /*P294*/{if(TsLogAllowed(0,134)) Print("TrueSMC NO_INITIAL_SL_WARNING | Automatic Mentor positions: no server SL/TP, virtual profit-only trail, ordinary individual loss exits blocked by economic-net gate; verified Friday/calendar-holiday or positive-net owned CYCLE basket are the only EA loss-close exceptions. HEDGING required. Stop-out/slippage/manual/broker/test-end closes are outside this policy. Existing server stops are cleared best-effort on tick/timer. Virtual trail is RAM-only. Unlimited exposure is HIGH RISK. Manual orders unchanged.");}
   if(false) /*P294*/{if(TsLogAllowed(1,135)) PrintFormat("TrueSMC NOLOSS_CFG | gate=ESTIMATED_ECONOMIC_NET_NONNEGATIVE trail=VIRTUAL forcedFriday=1 legacyCloseMinutes=%.1f legacyFallbackServerHour=%d ownedScope=TIMED_OR_HOLIDAY_ALL_SYMBOLS_ELSE_CURRENT_SYMBOL_BOTH_EA_MAGICS manualInitialStops=UNCHANGED | sym=%s",InpFriCloseMins>0.0?InpFriCloseMins:30.0,InpNoSlFriFallbackHour,_Symbol);}
   g_mt.SetExpertMagicNumber(InpMagic + 11);
   g_mt.SetDeviationInPoints(30);
   g_mt.SetTypeFillingBySymbol(_Symbol);
   MathSrand(20261115);                                    // 14.98 کنترل‌های تصادفی قابل تکرار
   ArrayInitialize(g_mtCnt, 0);
   ArrayInitialize(g_mtTaken, 0);
   ArrayInitialize(g_mtCand, 0);
   g_hAtr15 = iATR(_Symbol, InpStructTF, 14);   // 14.141 «ATR15» = ATR تایم‌فریم ساختار؛ برای M15 دقیقاً مثل قبل، با تعویض تایم‌فریم ساختار همه‌ی فیلترهای نوسانی خودکار هم‌مقیاس می‌شوند
   g_hAtrD = iATR(_Symbol, PERIOD_D1, 14);
   g_hAtrS = iATR(_Symbol, InpStructTF, 50);
   g_hAtrTl = iATR(_Symbol, InpStructTF, 14);   // 14.116 ATR تریلینگ = تایم‌فریم ساختار
   TlxInit();
   /*P294*/{if(TsLogAllowed(2,136)) PrintFormat("TrueSMC MT | تریلینگ نوسانی بدون تارگت | ATR تایم‌فریم ساختار | شروع %.1f×ATR | فاصله %.1f×ATR | کم‌شدن %.2f کف %.1f | سربه‌سر %.1fR | حداقل استاپ %.1f×هزینه | هزینه فعلی %.3f | لب %d",
               InpTLActAtr, InpTLDistAtr, InpTLShrink, InpTLMinDist, InpTLBeR, InpFlMinSlK, MtCost(), (int)InpTLLab);}
   /*P294*/{if(TsLogAllowed(2,137)) PrintFormat("TrueSMC MT | 14.142 | حالت تریل=%d (1=پویا) | سربه‌سر از %.2fR | شروع تریل %.2fR | فاصله = %.2f×میانگین دامنه %d کندل (کف %.1f سقف %.1f ×ATR) | تنگ‌شدن %.2f/ATR", InpTLMode, InpDynBeR, InpDynStartR, InpDynCandK, InpDynN, InpDynMinAtr, InpDynMaxAtr, InpDynTight);}
   /*P294*/{if(TsLogAllowed(2,138)) PrintFormat("TrueSMC MT | 14.156 | هشدار=%d (انتظار=%d سیگنال=%d نتیجه=%d اطلاع=%d) پنجره=%d پوش=%d تلگرام=%d", (int)InpAlertOn, (int)InpAlWait, (int)InpAlSignal, (int)InpAlResult, (int)InpAlInfo, (int)InpAlPopup, (int)InpAlPush, (int)InpAlTg);}
   /*P294*/{if(TsLogAllowed(2,139)) PrintFormat("TrueSMC MT | 14.155 | حالت حساب کوچک=%d (بالانس ≤ %.0f و حساب سنت نباشد) | حساب سنت=%d | ارز %s | بالانس %.2f | فعال الان=%d", (int)InpSmallAuto, InpSmallBal, (int)MtCentAcct(), AccountInfoString(ACCOUNT_CURRENCY), AccountInfoDouble(ACCOUNT_BALANCE), (int)MtSmallMode());}
   /*P294*/{if(TsLogAllowed(2,140)) PrintFormat("TrueSMC MT | 14.154 | بانک ریسک=%d (سقف %.1f× ریسک هدف) | سقف مطلق هر معامله %.1f%% بالانس", (int)InpRiskBank, InpBankMaxMul, InpMinLotMaxPct);}
   /*P294*/{if(TsLogAllowed(2,141)) PrintFormat("TrueSMC MT | 14.153 | حداقل حجم اجباری=%d (سقف = بیشترِ %.1f× ریسک هدف و %.1f%% بالانس) | انتقال باقی‌مانده ریسک=%d | حداقل حجم بروکر %.2f گام %.2f", (int)InpMinLotOn, InpMinLotMaxMul, InpMinLotMaxPct, (int)InpVolCarry, SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN), SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP));}
   /*P294*/{if(TsLogAllowed(2,142)) PrintFormat("TrueSMC MT | 14.165 | تریل=%d (2=نگهداری تا تغییر جهت) سربه‌سر %.1fR بدون TP=%d | ضرر پیاپی %d→×%.2f | افت خطی=%d (span %.1f%% کف %.2f) | سقف زیان روز %.1fR",
               InpTLMode, InpHoldBeR, (int)InpHoldNoTp, InpStreakN, InpStreakMul, (int)InpDdLin, InpDdLinSpan, InpDdLinFloor, InpDayLossR);}
   /*P294*/{if(TsLogAllowed(2,143)) PrintFormat("TrueSMC MT | 14.151 | فقط هم‌جهت (InpKidCounter)=%d | بستن معاملات خلاف جهت با چاک ماژور=%d | جهت اسکوب‌ها = ساختار ماژور %s", (int)InpKidCounter, (int)InpDirFlipClose, TfName(InpEntryTF));}
   /*P294*/{if(TsLogAllowed(2,144)) PrintFormat("TrueSMC MT | 14.150 | اسکوب نزدیک ناحیه = مارکت=%d | نزدیک = فاصله ≤ %.2f×ATR ساختار | تایم‌فریم ساختار %s ورود %s", (int)InpScNearMkt, InpScNearAtr, TfName(InpStructTF), TfName(InpEntryTF));}
   /*P294*/{if(TsLogAllowed(2,145)) PrintFormat("TrueSMC MT | 14.148 | استاپ مادر فلیپ‌زون پشت خود فلیپ‌زون=%d | سقف استاپ مادر فلیپ %.1f×ATR (عادی %.1f)", (int)InpFlipSlBehind, InpFlipSlBigAtr, InpMtBigSlAtr);}
   /*P294*/{if(TsLogAllowed(2,146)) PrintFormat("TrueSMC MT | 14.147 | بافر ضدگرب مادر=%.2f×میانگین دامنه ۳۰ کندل ورود (عمومی %.2f)", InpMtSlVolKm, InpMtSlVolK);}
   /*P294*/{if(TsLogAllowed(2,147)) PrintFormat("TrueSMC MT | 14.145 | جهت اسکوب‌ها=ساختار ماژور ورود=%d | حداقل ریوارد بچه %.2f | حداقل استاپ بچه %.1f×هزینه | سقف استاپ %.1f×ATR (مادر فقط با چاک ماشه‌دار)", (int)InpKidSoft, InpKidMinRR, InpKidMinSlK, InpMtKidBigK);}
   /*P294*/{if(TsLogAllowed(2,148)) PrintFormat("TrueSMC MT | 14.141 | ATR نوسانی = تایم‌فریم ساختار %s | اوردر همه‌ی اسکوب‌ها=%d | ریسک اسکوب فلیپ‌زون ×%.2f | سقف سود روزانه=%d (%.1f%%)", EnumToString(InpStructTF), (int)InpScAllPend, InpFlipRiskK, (int)InpDayCapOn, InpDayCapPct);}
   /*P294*/{if(TsLogAllowed(2,149)) PrintFormat("TrueSMC MT | حالت مربی روشن: ریسک ثابت %.2f%% | SCOB15=%d SCOB1=%d CH=%d | حداقل RR=%.2f | نردبان مادر: +%.2f٪ تا %d پله | حاکم سود=%d",
                  InpMtRisk, (int)InpMtScob15, (int)InpMtScob1, (int)InpMtCh, InpMtMinRR, InpMtLadAdd, InpMtLadMax, (int)InpMtGov);}
  }
