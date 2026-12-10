//+------------------------------------------------------------------+
//| Tsmc_Ses.mqh — 13.84                                              |
//|  [1] استراتژی سقف/کف سشن‌ها (آسیا/لندن/نیویورک): گرب لیکوئیدیتی هم‌روز |
//|      → چاک ماژور M1 هم‌جهت → هدف = سقف/کف مقابل همان سشن            |
//|  [2] لاگر مسیر تارگت‌ها (VT): برای هر ورود، R اگر هدف T بود          |
//|      (مسیرمحور، تیکی، بدون خروج میانی تا لمس SL)                    |
//|  همه‌چیز پیش‌فرض خاموش/بی‌اثر روی رفتار 13.83 (به‌جز لاگ VT)         |
//+------------------------------------------------------------------+
#ifndef TSMC_SES_MQH
#define TSMC_SES_MQH

//--- [1] ورودی‌های سشن --------------------------------------------------
const bool   InpSesOnly     = false;  // 13.84 فقط ورودهای سشن؛ همه ورودهای دیگر (طوفان) رد می‌شوند (برای تست مستقل استراتژی سشن)
const int    InpSesMode     = 0;      // 13.84 ساعت سرور→GMT: 0 = خودکار (GMT+2 زمستان / GMT+3 تابستان با DST آمریکا؛ بروکرهای بسته‌شدن نیویورک) | 1 = افست ثابت InpSesSrvOff
const int    InpSesSrvOff   = 2;      // 13.84 افست ثابت سرور نسبت به GMT (فقط InpSesMode=1)
const int    InpSesAsiaS    = 0;      // 13.84 سشن آسیا: شروع (ساعت GMT)
const int    InpSesAsiaE    = 8;      // 13.84 سشن آسیا: پایان (GMT)
const int    InpSesLonS     = 8;      // 13.84 سشن لندن: شروع (GMT)
const int    InpSesLonE     = 16;     // 13.84 سشن لندن: پایان (GMT)
const int    InpSesNyS      = 13;     // 13.84 سشن نیویورک: شروع (GMT)
const int    InpSesNyE      = 21;     // 13.84 سشن نیویورک: پایان (GMT)
const double InpSesMinPen   = 0.0;    // 13.99 حداقل عبور از سقف/کف سشن (دلار) تا «لمس/سویپ» حساب شود؛ 0 = فقط لمس (مثل ناحیه ساختار)
const int    InpSesMaxMin   = 90;     // 13.84 حداکثر فاصله گرب تا چاک ماژور M1 (دقیقه)
const double InpSesMinRR    = 0.0;    // 13.84 حداقل ریوارد تا هدف سشن؛ 13.89: 0 = هر هدف جلوی قیمت قبول (زیر 1:2 به 1:2 ارتقا می‌یابد)
const double InpSesSlBuf    = 0.0;    // 13.84 بافر اضافه SL پشت اکستریم گرب (دلار؛ علاوه بر اسپرد+کمیسیون)
const double InpSesMaxSl    = 0.0;    // 13.84 سقف فاصله SL (دلار)؛ 0 = بدون سقف


const bool   InpScRetest      = true;  // 13.86 ورود SCOB فقط با پولبک به Open کندل High 1 (سطح تکمیل SCOB، sE2) بدون شکست هیچ سوینگی؛ اگر SC پیش از پولبک حذف شود (شکست سوینگ/ساختار) غیرفعال می‌شود. SL = پشت ناحیه سازنده SCOB + اسپرد (مثل قبل). خاموش = ورود مارکت لحظه تشکیل (13.85)

const bool   InpMinIdmFollow = true; // 13.97 IDM.i مینور بعد از اکستریم تازه حتی اگر سوینگ تازه «داخلی» تشخیص داده شود به آن منتقل شود (رفع ماندن روی سوینگ قدیمی)
const bool   InpEvLog         = false;   // 14.15 حالت ثبت رویداد پژوهشی: هیچ معامله‌ای باز نمی‌شود؛ هر ستاپ (SCOB/فلیپ/CH/سشن، بدون هیچ فیلتر جهت) با بردار روند ۸ تایم‌فریم × ۳ نوع ساختار، همپوشانی ناحیه HTF و قیمت‌ها در فایل TrueSMC_ev_نماد.csv (پوشه Common\Files ترمینال) ثبت می‌شود. برای ترید واقعی false کنید
const bool   InpDpPre         = true;   // 14.21 DP: «سوینگ تاچ‌شده با IDM» = دامنه سوینگ از پایه‌ی پیش از آن تا سر آن (نه تا کف بعد از آن). خاموش = رفتار 14.20
const bool   InpIdmLast       = true;   // 14.19 IDM.i/ii مینور/ساب‌مینور = آخرین سوینگ پولبک معتبر قبل از اکستریم تازه (نزدیک‌ترین به شکست)، نه بالاترین سقف/پایین‌ترین کف بین دو اکستریم. خاموش = رفتار 14.18
const bool   InpIdmRule       = true;   // 14.18 قاعده IDM.i/ii: سقف لگ نزولی فقط وقتی IDM است که کف بعد از آن پایین‌تر از کف قبل از آن باشد (قرینه برای صعودی). خاموش = رفتار 14.17
const bool   InpIdmDump       = true;   // 14.16 تشخیصی: هر تغییر IDM/اکستریم/ENG ساختارها یک خط TrueSMC IDMX در لاگ (فقط لاگ؛ منطق عوض نمی‌شود)
const bool   InpEvPx          = false;   // 14.15 (با InpEvLog) ذخیره‌ی کندل‌های M1 همراه اسپرد در TrueSMC_px_نماد.csv برای شبیه‌سازی بیرونی ورود/خروج
const bool   InpSesLines      = true;   // 14.10 سشن‌ها فقط سقف/کف نقطه‌چین رنگی (بدون باکس)
const bool   InpRepEmoji     = true;   // 13.93 اموجی در باکس گزارش (اگر روی چارت مربع دیدی خاموش کن)
const bool   InpRepBox       = true;   // 13.89 باکس گزارش وضعیت پایین پنل
const color  InpSesColAsia    = C'110,130,190'; // 13.87 رنگ باکس آسیا
const color  InpSesColLon     = C'200,140,80';  // 13.87 رنگ باکس لندن
const color  InpSesColNy      = C'100,170,120'; // 13.87 رنگ باکس نیویورک

//--- [2] ورودی‌های لاگر مسیر تارگت --------------------------------------
const int    InpVTMaxHours  = 72;     // 13.84 حداکثر مدت دنبال‌کردن هر ورود (ساعت) اگر SL لمس نشد

//+------------------------------------------------------------------+
//| تبدیل زمان سرور به GMT                                            |
//+------------------------------------------------------------------+
int SesNthSunday(const int year, const int month, const int n)
  {
   MqlDateTime d;
   d.year = year; d.mon = month; d.day = 1; d.hour = 0; d.min = 0; d.sec = 0;
   datetime t = StructToTime(d);
   TimeToStruct(t, d);
   int first = 1 + (7 - d.day_of_week) % 7;
   return first + 7 * (n - 1);
  }
bool SesUsDst(const datetime g)
  {
   MqlDateTime d;
   TimeToStruct(g, d);
   if(d.mon < 3 || d.mon > 11) return false;
   if(d.mon > 3 && d.mon < 11) return true;
   if(d.mon == 3)
     {
      int s = SesNthSunday(d.year, 3, 2);
      return (d.day > s) || (d.day == s && d.hour >= 7);
     }
   int s2 = SesNthSunday(d.year, 11, 1);
   return (d.day < s2) || (d.day == s2 && d.hour < 6);
  }
datetime SesGmt(const datetime srv)
  {
   if(InpSesMode == 1) return srv - (datetime)(InpSesSrvOff * 3600);
   datetime g = srv - 2 * 3600;
   if(SesUsDst(g)) g = srv - 3 * 3600;
   return g;
  }
int SesDayKey(const datetime srv)
  {
   MqlDateTime d;
   TimeToStruct(SesGmt(srv), d);
   return d.year * 1000 + d.day_of_year;
  }

//+------------------------------------------------------------------+
//| وضعیت سشن‌ها (روزانه، بر پایه کندل بسته M1)                       |
//+------------------------------------------------------------------+
#define SES_N 3
double   g_sesH[SES_N], g_sesL[SES_N];          // سقف/کف سشن
bool     g_sesHas[SES_N], g_sesDone[SES_N];     // داده دارد | تمام شده
bool     g_sesSwH[SES_N], g_sesSwL[SES_N];      // سقف/کف گرب شد
bool     g_sesFailH[SES_N], g_sesFailL[SES_N];   // 14.46 سقف/کف سشن failed (Close M15 آن‌سو)
bool     g_sesUsH[SES_N], g_sesUsL[SES_N];      // این گرب قبلاً ورود داده
datetime g_sesTH[SES_N], g_sesTL[SES_N];        // زمان گرب
datetime g_sesTS[SES_N], g_sesTE[SES_N];        // 13.87 اولین/آخرین کندل سشن (ساعت سرور) برای رسم
double   g_sesXH[SES_N], g_sesXL[SES_N];        // اکستریم پس از گرب (SL پشت آن)
int      g_sesDay = -1;
datetime g_sesLast = 0;
string   SES_NAME[SES_N] = {"آسیا", "لندن", "نیویورک"};

double SesS(const int k) { return (k == 0) ? InpSesAsiaS : (k == 1) ? InpSesLonS : InpSesNyS; }
double SesE(const int k) { return (k == 0) ? InpSesAsiaE : (k == 1) ? InpSesLonE : InpSesNyE; }

void SesReset()
  {
   for(int k = 0; k < SES_N; k++)
     {
      g_sesH[k] = 0.0; g_sesL[k] = 0.0; g_sesHas[k] = false; g_sesDone[k] = false;
      g_sesSwH[k] = false; g_sesSwL[k] = false; g_sesFailH[k] = false; g_sesFailL[k] = false; g_sesUsH[k] = false; g_sesUsL[k] = false;
      g_sesTH[k] = 0; g_sesTL[k] = 0; g_sesXH[k] = 0.0; g_sesXL[k] = 0.0; g_sesTS[k] = 0; g_sesTE[k] = 0;
     }
  }
void SesCleanup();
void RepAdd(const string m);
string SES_EN[SES_N] = {"Asia", "London", "NY"};
//--- 13.99 ثبت در باکس گزارش پنل: سقف/کف سشن لمس (سویپ) شد → منتظر چاک ماژور M1 (فقط وقتی زنده است)
void SesTicketReg342(const datetime t0,const int src);
void SesTicketClose342(const int src, const bool buy, const string why);
void SesRep(const int k, const bool high, const datetime bt)
  {
   if(TimeCurrent() - bt > 180) return;
   RepAdd(StringFormat("🕒%s %s swept>wait 1m ChoCh %s", SES_EN[k], high ? "High" : "Low", high ? "SELL" : "BUY"));
  }
//--- 14.45 قاعده ۸: سویپ سقف/کف سشن روی M15 (در حالت InpMtfStrict) — فقط در آخرین دقیقه کندل M15 با سقف/کف همان کندل ارزیابی می‌شود
bool SesSwpBar(const datetime bt, double &hiS, double &loS)
  {
   return true;                                                  // 14.46 طبق منطق کاربر: به‌محض تاچ سقف/کف سشن ماشه شروع می‌شود (نه Close M15)
   if(!InpMtfStrict) return true;
   int sh = iBarShift(_Symbol, PERIOD_M15, bt, false);
   if(sh < 0) return false;
   datetime tb = iTime(_Symbol, PERIOD_M15, sh);
   if(bt < tb + 840) return false;
   hiS = iHigh(_Symbol, PERIOD_M15, sh); loS = iLow(_Symbol, PERIOD_M15, sh);
   return true;
  }
//--- 14.45 سشن مسلح (سویپ‌شده، استفاده‌نشده، در پنجره زمانی) در جهت: زمان سویپ جدیدترین؛ 0 = هیچ
datetime SesArmT(const bool isBuy)
  {
   datetime best = 0, now = TimeCurrent();
   for(int k = 0; k < SES_N; k++)
     {
      if(!g_sesDone[k]) continue;
      if(isBuy) { if(g_sesSwL[k] && !g_sesUsL[k] && now - g_sesTL[k] <= InpSesMaxMin * 60 && g_sesTL[k] > best) best = g_sesTL[k]; }
      else      { if(g_sesSwH[k] && !g_sesUsH[k] && now - g_sesTH[k] <= InpSesMaxMin * 60 && g_sesTH[k] > best) best = g_sesTH[k]; }
     }
   return InpSes ? best : 0;
  }
void SesProcessBar(const datetime bt, const double hi, const double lo)
  {
   int dk = SesDayKey(bt);
   if(dk != g_sesDay) { SesReset(); g_sesDay = dk; SesCleanup(); }
   MqlDateTime d;
   TimeToStruct(SesGmt(bt), d);
   double hr = d.hour + d.min / 60.0;
   for(int k = 0; k < SES_N; k++)
     {
      double s = SesS(k), e = SesE(k);
      if(hr >= s && hr < e)
        {
         if(!g_sesHas[k]) { g_sesH[k] = hi; g_sesL[k] = lo; g_sesHas[k] = true; g_sesTS[k] = bt; }
         else { if(hi > g_sesH[k]) g_sesH[k] = hi; if(lo < g_sesL[k]) g_sesL[k] = lo; }
         g_sesTE[k] = bt;
        }
      else if(hr >= e && g_sesHas[k])
        {
         g_sesDone[k] = true;
         double hiS = hi, loS = lo;
         bool chk = SesSwpBar(bt, hiS, loS);
         if(!g_sesUsH[k])
           {
            if(!g_sesSwH[k]) { if(chk && hiS >= g_sesH[k] + InpSesMinPen) { g_sesSwH[k] = true; g_sesTH[k] = bt; g_sesXH[k] = hiS; SesRep(k, true, bt); } }
            else if(hi > g_sesXH[k]) g_sesXH[k] = hi;
           }
         if(!g_sesUsL[k])
           {
            if(!g_sesSwL[k]) { if(chk && loS <= g_sesL[k] - InpSesMinPen) { g_sesSwL[k] = true; g_sesTL[k] = bt; g_sesXL[k] = loS; SesRep(k, false, bt); } }
            else if(lo < g_sesXL[k]) g_sesXL[k] = lo;
           }
         int shF = iBarShift(_Symbol, PERIOD_M15, bt, false);          // 14.46 شکست‌خورده: Close کندل M15 آن‌سوی سقف/کف سشن
         if(shF >= 0 && bt >= iTime(_Symbol, PERIOD_M15, shF) + 840)
           {
            double c15 = iClose(_Symbol, PERIOD_M15, shF);
            if(c15 > g_sesH[k] && !g_sesFailH[k])
              { g_sesFailH[k] = true; g_sesUsH[k] = true; SesTicketClose342(1 + k, false, "Close M15 بالای سقف سشن " + SES_NAME[k]); }
            if(c15 < g_sesL[k] && !g_sesFailL[k])
              { g_sesFailL[k] = true; g_sesUsL[k] = true; SesTicketClose342(1 + k, true, "Close M15 زیر کف سشن " + SES_NAME[k]); }
           }
        }
     }
  }
//--- 13.96 رسم باکس سشن مثل تریدینگ‌ویو: مستطیل پر و کم‌رنگ از شروع تا پایان سشن + برچسب؛ رنگ با پس‌زمینه چارت ترکیب می‌شود
color SesCol(const int k) { return (k == 0) ? InpSesColAsia : (k == 1) ? InpSesColLon : InpSesColNy; }
color SesBlend(const color c, const color bg, const double a)
  {
   int r = (int)(((c) & 0xFF) * a + ((bg) & 0xFF) * (1.0 - a));
   int g = (int)(((c >> 8) & 0xFF) * a + ((bg >> 8) & 0xFF) * (1.0 - a));
   int b = (int)(((c >> 16) & 0xFF) * a + ((bg >> 16) & 0xFF) * (1.0 - a));
   return (color)(r | (g << 8) | (b << 16));
  }
void SesBox(const string nm, const datetime t1, const datetime t2, const double hi, const double lo, const color c, const string txt)
  {
   color fc = SesBlend(c, (color)ChartGetInteger(0, CHART_COLOR_BACKGROUND), 0.22);
   if(ObjectFind(0, nm) < 0)
     {
      ObjectCreate(0, nm, OBJ_RECTANGLE, 0, t1, hi, t2, lo);
      ObjectSetInteger(0, nm, OBJPROP_COLOR, fc);
      ObjectSetInteger(0, nm, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, nm, OBJPROP_FILL, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, true);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      // 14.02: نام سشن نوشته نمی‌شود؛ خود باکس سقف و کف سشن را نشان می‌دهد
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME, 0, t1);
   ObjectSetInteger(0, nm, OBJPROP_TIME, 1, t2);
   ObjectSetDouble(0, nm, OBJPROP_PRICE, 0, hi);
   ObjectSetDouble(0, nm, OBJPROP_PRICE, 1, lo);
  }
//--- 14.10 خط نقطه‌چین رنگی (سقف یا کف سشن)
void SesLn(const string nm, const datetime t1, const datetime t2, const double px, const color c)
  {
   if(ObjectFind(0, nm) < 0)
     {
      ObjectCreate(0, nm, OBJ_TREND, 0, t1, px, t2, px);
      ObjectSetInteger(0, nm, OBJPROP_COLOR, c);
      ObjectSetInteger(0, nm, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, nm, OBJPROP_BACK, true);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME, 0, t1);
   ObjectSetInteger(0, nm, OBJPROP_TIME, 1, t2);
   ObjectSetDouble(0, nm, OBJPROP_PRICE, 0, px);
   ObjectSetDouble(0, nm, OBJPROP_PRICE, 1, px);
  }
bool g_sesShown = false;
void SesDelAll();
void SesDraw(const datetime lastBar)
  {
   if(!TsTesterUi()) return;
   if(!InpSes) return;
   if(_Period != PERIOD_M15 && _Period != PERIOD_M5)          // 14.02 باکس سشن فقط روی M15 و M5 دیده می‌شود
     {
      if(g_sesShown) { SesDelAll(); g_sesShown = false; }
      return;
     }
   g_sesShown = true;
   if(MQLInfoInteger(MQL_TESTER) && !MQLInfoInteger(MQL_VISUAL_MODE)) return;     // تست بدون نمایش: بی‌هزینه
   for(int k = 0; k < SES_N; k++)
     {
      if(!g_sesHas[k] || g_sesTS[k] <= 0) continue;
      datetime te = (g_sesDone[k] && g_sesTE[k] > 0) ? g_sesTE[k] + 60 : lastBar + 60;       // تا پایان خود سشن (نه پایان روز)
      string nm = "TSMC_SES_" + IntegerToString(g_sesDay) + "_" + IntegerToString(k);
      if(InpSesLines) { SesLn(nm + "_H", g_sesTS[k], te, g_sesH[k], SesCol(k)); SesLn(nm + "_L", g_sesTS[k], te, g_sesL[k], SesCol(k)); }
      else SesBox(nm, g_sesTS[k], te, g_sesH[k], g_sesL[k], SesCol(k), SES_NAME[k]);
     }
  }
//--- حذف کل باکس‌های سشن (غیرفعال شدن / خروج اکسپرت)
void SesDelAll()
  {
   for(int i = ObjectsTotal(0, 0, -1) - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i, 0, -1);
      if(StringFind(nm, "TSMC_SES_") == 0) ObjectDelete(0, nm);
     }
  }
//--- فقط ۳ روز اخیر نگه داشته می‌شود
void SesCleanup()
  {
   datetime lim = TimeCurrent() - 3 * 86400;
   for(int i = ObjectsTotal(0, 0, -1) - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i, 0, -1);
      if(StringFind(nm, "TSMC_SES_") != 0) continue;
      if((datetime)ObjectGetInteger(0, nm, OBJPROP_TIME, 0) < lim) ObjectDelete(0, nm);
     }
  }
//--- هر کندل جدید فراخوانی شود (کندل‌های بسته M1 از آخرین پردازش تا shift=1)
void SesUpdate()
  {
   if(!InpSes) return;
   datetime t1 = iTime(_Symbol, PERIOD_M1, 1);
   if(t1 <= 0 || t1 <= g_sesLast) return;
   int sh0 = 1;
   if(g_sesLast == 0)
     {
      int dk = SesDayKey(t1);
      for(int s = 2; s <= 2000; s++)
        {
         datetime ts = iTime(_Symbol, PERIOD_M1, s);
         if(ts <= 0) break;
         if(SesDayKey(ts) != dk) break;
         sh0 = s;
        }
     }
   else
     {
      sh0 = iBarShift(_Symbol, PERIOD_M1, g_sesLast, false) - 1;
      if(sh0 < 1) sh0 = 1;
      if(sh0 > 3000) sh0 = 3000;
     }
   for(int s = sh0; s >= 1; s--)
     {
      datetime bt = iTime(_Symbol, PERIOD_M1, s);
      if(bt <= 0 || bt <= g_sesLast) continue;
      SesProcessBar(bt, iHigh(_Symbol, PERIOD_M1, s), iLow(_Symbol, PERIOD_M1, s));
     }
   g_sesLast = t1;
   SesDraw(t1);
  }
//--- بهترین گرب فعال برای جهت ورود: خرید = کف سشن گرب شده | فروش = سقف سشن گرب شده
//    buf = اسپرد + کمیسیون (SlBuf اکسپرت) ؛ خروجی: SL پشت اکستریم گرب، TP = سقف/کف مقابل همان سشن
bool SesMatch(const bool isBuy, const double entry, const double buf, double &sl, double &tp, int &sid)
  {
   if(!InpSes) return false;
   double bestRR = 0.0;
   bool found = false;
   datetime now = TimeCurrent();
   for(int k = 0; k < SES_N; k++)
     {
      if(!g_sesDone[k]) continue;
      double sl0, t, d;
      if(isBuy)
        {
         if(!g_sesSwL[k] || g_sesUsL[k]) continue;
         if(now - g_sesTL[k] > InpSesMaxMin * 60) continue;
         sl0 = g_sesXL[k] - buf - InpSesSlBuf;
         d = entry - sl0;
         t = g_sesH[k];
        }
      else
        {
         if(!g_sesSwH[k] || g_sesUsH[k]) continue;
         if(now - g_sesTH[k] > InpSesMaxMin * 60) continue;
         sl0 = g_sesXH[k] + buf + InpSesSlBuf;
         d = sl0 - entry;
         t = g_sesL[k];
        }
      if(d <= 0.0) continue;
      if(InpSesMaxSl > 0.0 && d > InpSesMaxSl) continue;
      double rr = (isBuy ? t - entry : entry - t) / d;
      if(rr < InpSesMinRR) continue;
      if(rr > bestRR) { bestRR = rr; sl = sl0; tp = t; sid = k * 2 + (isBuy ? 0 : 1); found = true; }
     }
   return found;
  }
void SesUse(const int sid)
  {
   int k = sid / 2;
   if(k < 0 || k >= SES_N) return;
   if(sid % 2 == 0) g_sesUsL[k] = true; else g_sesUsH[k] = true;
  }
string SesLabel(const int sid)
  {
   int k = sid / 2;
   if(k < 0 || k >= SES_N) return "-";
   return SES_NAME[k] + ((sid % 2 == 0) ? " (گرب کف)" : " (گرب سقف)");
  }
void SesInitLog()
  {
   datetime srv = TimeCurrent();
   /*P294*/{if(TsLogAllowed(2,150)) PrintFormat("TrueSMC Ses | سرور=%s GMT(محاسبه‌شده)=%s TimeGMT=%s | حالت=%d | آسیا %d-%d لندن %d-%d نیویورک %d-%d (GMT) | فعال=%d فقط‌سشن=%d",
               TimeToString(srv, TIME_DATE | TIME_MINUTES), TimeToString(SesGmt(srv), TIME_DATE | TIME_MINUTES), TimeToString(TimeGMT(), TIME_DATE | TIME_MINUTES),
               InpSesMode, InpSesAsiaS, InpSesAsiaE, InpSesLonS, InpSesLonE, InpSesNyS, InpSesNyE, (int)InpSes, (int)InpSesOnly);}
  }

//+------------------------------------------------------------------+
//| [2] لاگر مسیر تارگت (VT)                                          |
//|  برای هر ورود: فاصله هدف‌های کاندید به R + بیشترین R موافق قبل از SL |
//|  آفلاین: نتیجه هدف k = +R_k اگر mfe ≥ R_k وگرنه −1 (مسیر درست)    |
//+------------------------------------------------------------------+
#define VT_NT 15
string VT_NAMES[VT_NT] = {"m1sb", "m1mi", "m1ma", "m15sb", "m15mi", "m15ma", "d1sb", "d1mi", "d1ma", "man", "tgt", "sesN", "sesF", "pd", "plan"};
struct VtRec
  {
   int      id;
   datetime t0;
   int      dir, cat, lvl, src;
   double   e, sl, d, atr, mfe, mae;
   int      tmfe;
   double   pd, sp;
   int      dg, d15, db, hr, wt, vm, lnk;
   double   tg[VT_NT];
  };
VtRec g_vt[];

void VtFinish(const int i, const bool slhit)
  {
   string tgs = "";
   for(int q = 0; q < VT_NT; q++) tgs += StringFormat("%s%s=%.2f", (q > 0) ? " " : "", VT_NAMES[q], g_vt[i].tg[q]);
   /*P294*/{if(TsLogAllowed(3,151)) PrintFormat("TrueSMC VT | id=%d t0=%d d%d c%d s%d L%d e=%.2f SL=%.2f D=%.2f atr=%.2f sa=%.2f pd=%.2f sp=%.2f dg=%d d15=%d db=%d hr=%d wt=%d vm=%d lnk=%d | %s | mfe=%.2f mae=%.2f tm=%d life=%d sl=%d",
               g_vt[i].id, (int)g_vt[i].t0, g_vt[i].dir, g_vt[i].cat, g_vt[i].src, g_vt[i].lvl, g_vt[i].e, g_vt[i].sl, g_vt[i].d, g_vt[i].atr,
               (g_vt[i].atr > 0.0) ? g_vt[i].d / g_vt[i].atr : 0.0, g_vt[i].pd, g_vt[i].sp, g_vt[i].dg, g_vt[i].d15, g_vt[i].db, g_vt[i].hr, g_vt[i].wt, g_vt[i].vm, g_vt[i].lnk,
               tgs, g_vt[i].mfe, g_vt[i].mae, g_vt[i].tmfe, (int)((TimeCurrent() - g_vt[i].t0) / 60), (int)slhit);}
   int n = ArraySize(g_vt);
   if(i != n - 1) g_vt[i] = g_vt[n - 1];
   ArrayResize(g_vt, n - 1);
  }
void VtTick()
  {
   int n = ArraySize(g_vt);
   if(n == 0) return;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID), ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(bid <= 0.0 || ask <= 0.0) return;
   datetime now = TimeCurrent();
   for(int i = n - 1; i >= 0; i--)
     {
      double r;
      if(g_vt[i].dir > 0)
        {
         if(bid <= g_vt[i].sl) { VtFinish(i, true); continue; }
         r = (bid - g_vt[i].e) / g_vt[i].d;
        }
      else
        {
         if(ask >= g_vt[i].sl) { VtFinish(i, true); continue; }
         r = (g_vt[i].e - ask) / g_vt[i].d;
        }
      if(r > g_vt[i].mfe) { g_vt[i].mfe = r; g_vt[i].tmfe = (int)((now - g_vt[i].t0) / 60); }
      if(-r > g_vt[i].mae) g_vt[i].mae = -r;
      if(now - g_vt[i].t0 > ((g_vt[i].vm == 2) ? 6 : InpVTMaxHours) * 3600) VtFinish(i, false);   // 14.05 مجازی تعقیبی: ۶ ساعت
     }
  }
void VtFlushAll()
  {
   for(int i = ArraySize(g_vt) - 1; i >= 0; i--) VtFinish(i, false);
  }

#endif
