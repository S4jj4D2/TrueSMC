//+------------------------------------------------------------------+
//| Tsmc_Alert.mqh  14.156  هشدار و سیگنال: پنجره/پوش/تلگرام         |
//+------------------------------------------------------------------+
//  انواع پیام: 1 منتظر چاک (برخورد ناحیه/نقدینگی ساختار) | 2 سیگنال (اوردر/ورود) | 3 نتیجه | 4 اطلاع (جهت/لغو)
//  نکته: WebRequest در تستر استراتژی کار نمی‌کند؛ در تستر پیام‌ها فقط در لاگ (TrueSMC ALERT) چاپ می‌شوند.
//  نکته: آدرس https://api.telegram.org باید در Tools > Options > Expert Advisors > Allow WebRequest اضافه شود.
string   g_alLast = "";
datetime g_alLastT = 0;
int      g_alTgFail = 0;
datetime g_alTgPause = 0;
int      g_alCnt = 0;
bool     g_alFromPend = false;   // 14.157 ورود فعلی از فعال‌شدن اوردر منتظر است

string AlUrlEnc(const string s)
  {
   uchar b[];
   int n = StringToCharArray(s, b, 0, -1, CP_UTF8) - 1;     // بدون صفر پایانی
   string r = "";
   for(int i = 0; i < n; i++)
     {
      uchar c = b[i];
      if((c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || c == '-' || c == '_' || c == '.' || c == '~')
         r += CharToString(c);
      else
         r += StringFormat("%%%02X", (int)c);
     }
   return r;
  }

//--- 14.212 ارسال عکس نمودار + کپشن (multipart)؛ در صورت هر خطا متن ساده فرستاده می‌شود
void AlAddStr(char &a[], const string s)
  {
   char t[];
   int n = StringToCharArray(s, t, 0, -1, CP_UTF8) - 1;
   if(n <= 0) return;
   int o = ArraySize(a);
   ArrayResize(a, o + n);
   ArrayCopy(a, t, o, 0, n);
  }
void PanelHide(const bool hide);   // در فایل اصلی اکسپرت
bool AlTelegramPhoto(const string caption)
  {
   if(MQLInfoInteger(MQL_TESTER)) return false;
   if(StringLen(InpTgToken) < 10 || StringLen(InpTgChat) < 2) return false;
   if(g_alTgPause > TimeLocal()) return false;
   string fn = "tsmc_shot.png";
   PanelHide(true);                                   // 14.214 پنل برای لحظه‌ی عکس پنهان می‌شود تا فقط نمودار و رسم‌ها در تصویر باشد
   ChartRedraw(0);
   ResetLastError();
   bool shot = ChartScreenShot(0, fn, 1280, 720, ALIGN_RIGHT);
   int shotEr = GetLastError();
   PanelHide(false);
   ChartRedraw(0);
   if(!shot) { /*P294*/{if(TsLogAllowed(0,5)) PrintFormat("TrueSMC ALERT | اسکرین‌شات نمودار ناموفق | خطا=%d", shotEr);} return false; }
   int h = INVALID_HANDLE;
   for(int t = 0; t < 10; t++) { h = FileOpen(fn, FILE_READ | FILE_BIN); if(h != INVALID_HANDLE) break; Sleep(100); }
   if(h == INVALID_HANDLE) { /*P294*/{if(TsLogAllowed(2,6)) Print("TrueSMC ALERT | فایل اسکرین‌شات باز نشد");} return false; }
   int sz = (int)FileSize(h);
   if(sz <= 0 || sz > 5000000) { FileClose(h); FileDelete(fn); return false; }
   char img[];
   ArrayResize(img, sz);
   FileReadArray(h, img, 0, sz);
   FileClose(h);
   FileDelete(fn);
   string bd = "----TsmcBoundary7MA4YWxk";
   char body[], res[];
   ArrayResize(body, 0);
   AlAddStr(body, "--" + bd + "\r\nContent-Disposition: form-data; name=\"chat_id\"\r\n\r\n" + InpTgChat + "\r\n");
   AlAddStr(body, "--" + bd + "\r\nContent-Disposition: form-data; name=\"caption\"\r\n\r\n" + StringSubstr(caption, 0, 1000) + "\r\n");
   AlAddStr(body, "--" + bd + "\r\nContent-Disposition: form-data; name=\"photo\"; filename=\"chart.png\"\r\nContent-Type: image/png\r\n\r\n");
   int o = ArraySize(body);
   ArrayResize(body, o + sz);
   ArrayCopy(body, img, o, 0, sz);
   AlAddStr(body, "\r\n--" + bd + "--\r\n");
   string rh = "";
   ResetLastError();
   int code = WebRequest("POST", InpTgBase + "/bot" + InpTgToken + "/sendPhoto", "Content-Type: multipart/form-data; boundary=" + bd + "\r\n", 15000, body, res, rh);
   if(code == 200) { g_alTgFail = 0; return true; }
   int er = GetLastError();
   /*P294*/{if(TsLogAllowed(0,7)) PrintFormat("TrueSMC ALERT | ارسال عکس ناموفق | http=%d خطا=%d؛ متن ساده فرستاده می‌شود", code, er);}
   return false;
  }

bool AlTelegram(const string text)
  {
   if(MQLInfoInteger(MQL_TESTER)) return false;
   if(StringLen(InpTgToken) < 10 || StringLen(InpTgChat) < 2) return false;
   if(g_alTgPause > TimeLocal()) return false;
   string url = InpTgBase + "/bot" + InpTgToken + "/sendMessage";
   string body = "chat_id=" + AlUrlEnc(InpTgChat) + "&text=" + AlUrlEnc(text) + "&disable_web_page_preview=true";
   char post[], res[];
   string rh = "";
   int n = StringToCharArray(body, post, 0, -1, CP_UTF8) - 1;
   if(n <= 0) return false;
   ArrayResize(post, n);
   ResetLastError();
   int code = WebRequest("POST", url, "Content-Type: application/x-www-form-urlencoded\r\n", 3000, post, res, rh);
   if(code == 200) { g_alTgFail = 0; return true; }
   int er = GetLastError();
   g_alTgFail++;
   /*P294*/{if(TsLogAllowed(0,8)) PrintFormat("TrueSMC ALERT | ارسال تلگرام ناموفق | http=%d خطا=%d %s", code, er, (er == 4014) ? "(آدرس تلگرام را در Allow WebRequest اضافه کن)" : (er == 5203 ? "(اتصال به تلگرام برقرار نشد: فیلتر/VPN/پروکسی؛ InpTgBase را ببین)" : ""));}
   if(g_alTgFail >= 3) { g_alTgPause = TimeLocal() + 300; g_alTgFail = 0; /*P294*/{if(TsLogAllowed(2,9)) Print("TrueSMC ALERT | سه خطای پشت‌سرهم؛ تلگرام ۵ دقیقه متوقف شد");} }
   return false;
  }

bool AlLtrCh(const ushort c)
  {
   return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '.' || c == '_' || c == '+' || c == '-' || c == '%' || c == '/' || c == '#' || c == '$' || c == '@';
  }
bool AlAlnum(const ushort c)
  {
   return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9');
  }
// 14.159 ترتیب درست متن فارسی/انگلیسی: هر خط راست‌به‌چپ (RLE ... PDF) و هر تکه‌ی لاتین/عدد با نشانه‌ی RLM بسته می‌شود (فقط برای پنجره/موبایل/تلگرام؛ لاگ دست‌نخورده)
string AlBidi(const string s)
  {
   string RLM = ShortToString(0x200F), RLE = ShortToString(0x202B), PDF = ShortToString(0x202C);
   string out = "";
   string lines[];
   int nl = StringSplit(s, '\n', lines);
   for(int i = 0; i < nl; i++)
     {
      string ln = lines[i], r = "";
      int n = StringLen(ln), j = 0;
      bool fa = false;                                  // 14.163 خط کاملاً لاتین (هشتگ/تگ) بدون تغییر می‌ماند تا ترتیبش به‌هم نخورد
      for(int q = 0; q < n; q++) { ushort cq = StringGetCharacter(ln, q); if(cq >= 0x0600 && cq <= 0x06FF) { fa = true; break; } }
      if(!fa) { out += (i > 0 ? "\n" : "") + ln; continue; }
      while(j < n)
        {
         ushort c = StringGetCharacter(ln, j);
         if(AlLtrCh(c))
           {
            int k = j; bool has = false;
            while(k < n && AlLtrCh(StringGetCharacter(ln, k))) { if(AlAlnum(StringGetCharacter(ln, k))) has = true; k++; }
            string run = StringSubstr(ln, j, k - j);
            r += has ? (RLM + run + RLM) : run;
            j = k;
           }
         else { r += ShortToString(c); j++; }
        }
      out += (i > 0 ? "\n" : "") + RLE + r + PDF;
     }
   return out;
  }

void AlSend(const int kind, const string body)
  {
   if(MQLInfoInteger(MQL_TESTER) && InpLogLevel<2) return; // normal tester: no message formatting/dedup work
   if(!InpAlertOn) return;
   if(kind == 1 && !InpAlWait) return;
   if(kind == 2 && !InpAlSignal) return;
   if(kind == 3 && !InpAlResult) return;
   if(kind == 4 && !InpAlInfo) return;
   string msg = body;
   if(StringLen(InpAlFooter) > 0) msg += "\n" + InpAlFooter;
   if(msg == g_alLast && TimeCurrent() - g_alLastT < 60) return;     // پیام تکراری
   g_alLast = msg; g_alLastT = TimeCurrent(); g_alCnt++;
   string one = msg;
   StringReplace(one, "\n", " | ");
   /*P294*/{if(TsLogAllowed(2,10)) PrintFormat("TrueSMC ALERT | #%d نوع %d | %s", g_alCnt, kind, one);}
   if(MQLInfoInteger(MQL_TESTER)) return;
   if(InpAlSound)
     {
      string snd = (kind == 1) ? InpSndWait : (kind == 2) ? InpSndSignal : InpSndResult;
      if(StringLen(snd) > 0) PlaySound(snd);
     }
   string fm = AlBidi(msg);
   if(InpAlPopup) Alert(fm);
   if(InpAlPush) SendNotification(StringSubstr(fm, 0, 250));
   if(InpAlTg)
     {
      if(kind == 1 && InpTgShot) { if(!AlTelegramPhoto(fm)) AlTelegram(fm); }     // 14.212 منتظر تاییدیه = عکس نمودار + کپشن
      else AlTelegram(fm);
     }
  }

string AlDir(const int d) { return d > 0 ? "خرید 🟢" : (d < 0 ? "فروش 🔴" : "—"); }
string AlPx(const double v) { return DoubleToString(v, _Digits); }
string AlKindFa(const string k)
  {
   if(k == "H") return "سقف نقدینگی";
   if(k == "L") return "کف نقدینگی";
   if(k == "IDM") return "گرب IDM";
   if(k == "ENG") return "نقدینگی ENG";
   if(k == "PD") return "سقف/کف روز قبل";
   if(k == "DO") return "Open روزانه";
   if(k == "MPL") return "ناحیه MPL";
   if(k == "EX") return "ناحیه EX";
   if(k == "DP") return "ناحیه DP";
   if(k == "FLIP") return "ناحیه فلیپ";
   return k;
  }

//--- 14.163 قالب جدید پیام سیگنال
string AlSym()
  {
   if(StringLen(InpAlSymName) > 0) return InpAlSymName;
   string u = _Symbol; StringToUpper(u);
   if(StringFind(u, "GOLD") >= 0 || StringFind(u, "XAU") >= 0) return "XAUUSD";
   if(StringFind(u, "SILVER") >= 0 || StringFind(u, "XAG") >= 0) return "XAGUSD";
   string r = "";
   for(int i = 0; i < StringLen(u); i++) { ushort c = StringGetCharacter(u, i); if(AlAlnum(c)) r += ShortToString(c); }
   return StringLen(r) > 0 ? r : _Symbol;
  }
string AlSymFa()
  {
   string a = AlSym();
   if(a == "XAUUSD") return "طلا";
   if(a == "XAGUSD") return "نقره";
   return a;
  }
string AlTfTag(const ENUM_TIMEFRAMES tf)
  {
   switch(tf)
     {
      case PERIOD_M1: return "1m";   case PERIOD_M2: return "2m";   case PERIOD_M3: return "3m";   case PERIOD_M5: return "5m";
      case PERIOD_M10: return "10m"; case PERIOD_M15: return "15m"; case PERIOD_M30: return "30m"; case PERIOD_H1: return "1h";
      case PERIOD_H2: return "2h";   case PERIOD_H4: return "4h";   case PERIOD_D1: return "1d";   case PERIOD_W1: return "1w";
      default: break;
     }
   return IntegerToString(PeriodSeconds(tf) / 60) + "m";
  }
string AlFaDig(const string s)
  {
   string r = "";
   for(int i = 0; i < StringLen(s); i++)
     {
      ushort c = StringGetCharacter(s, i);
      r += (c >= '0' && c <= '9') ? ShortToString((ushort)(0x06F0 + (c - '0'))) : ShortToString(c);
     }
   return r;
  }
string AlTfFa(const ENUM_TIMEFRAMES tf)
  {
   int m = PeriodSeconds(tf) / 60;
   if(m < 60) return AlFaDig(IntegerToString(m)) + " دقیقه";
   if(m < 1440) return AlFaDig(IntegerToString(m / 60)) + " ساعته";
   if(m < 10080) return "روزانه";
   return "هفتگی";
  }
string AlPxS(const double v)                 // قیمت بدون صفرهای اضافه‌ی آخر (3791.00 → 3791)
  {
   int d = _Digits;
   if(v >= 1000.0) d = MathMin(d, 1);
   string s = DoubleToString(v, d);
   if(StringFind(s, ".") >= 0)
     {
      int n = StringLen(s);
      while(n > 0 && StringGetCharacter(s, n - 1) == '0') n--;
      if(n > 0 && StringGetCharacter(s, n - 1) == '.') n--;
      s = StringSubstr(s, 0, n);
     }
   return s;
  }
string AlKindTag(const string k)
  {
   if(k == "H" || k == "L") return "Liquidity";
   return k;
  }
string AlWaitMsg(const string kd, const string jr = "")
  {
   string k = (kd == "DP" || kd == "EX" || kd == "MPL") ? "اوردربلاک " + kd : AlKindFa(kd);
   return StringFormat("#%s %s\n\n%s\n\n%s تایم‌فریم %s %s تاچ شد، در انتظار تاییدیه...",
                       AlSym(), AlTfTag(InpStructTF), (StringLen(jr) > 0 ? jr : "ChoCh + " + AlKindTag(kd)), k, AlTfFa(InpStructTF), AlSymFa());
  }
// mode: 0 = مارکت | 1 = اوردر گذاشته شد | 2 = اوردر فعال شد
string AlEntryMsg(const int dir, const double zlo, const double zhi, const double ep, const double sl, const int mode, const double tpFix = 0.0, const bool noLossMode = false)
  {
   double R = MathAbs(ep - sl);
   string t2 = AlPxS(ep + dir * 2.0 * R), t3 = AlPxS(ep + dir * 3.0 * R);
   bool zok = (zlo > 0.0 && zhi > 0.0 && zhi >= zlo);
   string zone = zok ? (AlPxS(zlo) + " الی " + AlPxS(zhi)) : AlPxS(ep);
   string h = (dir > 0) ? "⏫ وارد معامله بای لانگ #" + AlSym() + " میشیم" : "⏬ وارد معامله سل شورت #" + AlSym() + " میشیم";
   string ty = (mode == 1) ? "📌 نوع: اوردر گذاشته شد؛ منتظر رسیدن قیمت به محدوده" : (mode == 2) ? "📌 نوع: اوردر فعال شد" : "📌 نوع: ورود مارکت";
   string idl = (InpTgSig && mode != 1 && g_tgLastNum > 0) ? "\n🔖 شناسه سیگنال: " + TgNumTxt(g_tgLastNum) : "";   // 14.215 برای تطبیق با پیام‌های تارگت
   string riskLine=noLossMode ? "\n⚠️ بدون حدضرر سروری؛ مرجع محاسبه ریسک: " : "\n❌ حد ضرر : ";
   return h + idl + riskLine + AlPxS(sl) + "\n✅ " + (tpFix > 0.0 ? "تارگت (وسط رنج) : " + AlPxS(tpFix) : "تارگت یک به دو یا یک به سه (" + t2 + " یا " + t3 + ")") + "\n⚡️محدوده ورود :  " + zone + "\n" + ty;
  }
void AlSticker(const int dir)                // 14.163 استیکر تلگرام (اختیاری)
  {
   if(!InpAlertOn || !InpAlTg || MQLInfoInteger(MQL_TESTER)) return;
   string fid = (dir > 0) ? InpTgStickBuy : InpTgStickSell;
   if(StringLen(fid) < 10 || StringLen(InpTgToken) < 10 || StringLen(InpTgChat) < 2 || g_alTgPause > TimeLocal()) return;
   string url = InpTgBase + "/bot" + InpTgToken + "/sendSticker";
   string body = "chat_id=" + AlUrlEnc(InpTgChat) + "&sticker=" + AlUrlEnc(fid);
   char post[], res[];
   string rh = "";
   int n = StringToCharArray(body, post, 0, -1, CP_UTF8) - 1;
   if(n <= 0) return;
   ArrayResize(post, n);
   ResetLastError();
   int code = WebRequest("POST", url, "Content-Type: application/x-www-form-urlencoded\r\n", 3000, post, res, rh);
   if(code != 200) /*P294*/{if(TsLogAllowed(0,11)) PrintFormat("TrueSMC ALERT | ارسال استیکر ناموفق | http=%d خطا=%d (file_id یا دسترسی ربات را چک کن)", code, GetLastError());}
  }

//+------------------------------------------------------------------+
//| 14.213 ردیاب سیگنال: ابزار ریسک‌به‌ریوارد + پیام هر تارگت          |
//+------------------------------------------------------------------+
struct TgSig
  {
   int      id, dir, num, tp;       // tp: آخرین تارگت رسیده (0..3)
   double   e, D;                   // ورود | فاصله‌ی حدضرر اولیه
   datetime t0;
  };
TgSig g_tg[];
int g_tgDayKey = 0, g_tgDayN = 0;
int g_tgLastNum = 0;                // شماره‌ی آخرین سیگنال ردیابی‌شده (برای متن پیام سیگنال)
string TgNumTxt(const int n) { return "#" + AlSym() + " " + StringFormat("%02d", n); }
bool MtHasId(const int id);          // در Tsmc_Mentor.mqh

string TgPre(const int i) { return "TSMC_SIG_" + IntegerToString(g_tg[i].id) + "_"; }
void TgLine(const string nm, const datetime t1, const datetime t2, const double pr, const color c, const string txt)
  {
   if(ObjectFind(0, nm) < 0) ObjectCreate(0, nm, OBJ_TREND, 0, t1, pr, t2, pr);
   ObjectSetInteger(0, nm, OBJPROP_TIME, 0, t1); ObjectSetDouble(0, nm, OBJPROP_PRICE, 0, pr);
   ObjectSetInteger(0, nm, OBJPROP_TIME, 1, t2); ObjectSetDouble(0, nm, OBJPROP_PRICE, 1, pr);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, c); ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
   ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false); ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
   string tn = nm + "_t";
   if(ObjectFind(0, tn) < 0) ObjectCreate(0, tn, OBJ_TEXT, 0, t2, pr);
   ObjectSetInteger(0, tn, OBJPROP_TIME, 0, t2); ObjectSetDouble(0, tn, OBJPROP_PRICE, 0, pr);
   ObjectSetString(0, tn, OBJPROP_TEXT, txt); ObjectSetInteger(0, tn, OBJPROP_COLOR, c); ObjectSetInteger(0, tn, OBJPROP_FONTSIZE, 8);
   ObjectSetString(0, tn, OBJPROP_FONT, "Segoe UI Semibold"); ObjectSetInteger(0, tn, OBJPROP_ANCHOR, ANCHOR_LEFT);
   ObjectSetInteger(0, tn, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, tn, OBJPROP_HIDDEN, true);
  }
void TgBox(const string nm, const datetime t1, const datetime t2, const double p1, const double p2, const color c)
  {
   if(ObjectFind(0, nm) < 0) ObjectCreate(0, nm, OBJ_RECTANGLE, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, nm, OBJPROP_TIME, 0, t1); ObjectSetDouble(0, nm, OBJPROP_PRICE, 0, p1);
   ObjectSetInteger(0, nm, OBJPROP_TIME, 1, t2); ObjectSetDouble(0, nm, OBJPROP_PRICE, 1, p2);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, c); ObjectSetInteger(0, nm, OBJPROP_FILL, true); ObjectSetInteger(0, nm, OBJPROP_BACK, true);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
  }
//--- ابزار ریسک‌به‌ریوارد (مثل TradingView): ناحیه‌ی ریسک قرمز، ناحیه‌ی سود سبز، خط ورود/SL/TP1..TP3
void TgDraw(const int i)
  {
   if(!TsTesterUi()) return;
   if(!InpTgRrDraw) return;                 // 14.216 ابزار ریسک‌به‌ریوارد فعلاً غیرفعال (پیش‌فرض)
   string p = TgPre(i);
   int d = g_tg[i].dir; double e = g_tg[i].e, D = g_tg[i].D;
   datetime t1 = g_tg[i].t0, t2 = TimeCurrent() + 28 * PeriodSeconds(_Period);
   int dg = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   TgBox(p + "risk", t1, t2, e, e - d * D, C'96,32,40');
   TgBox(p + "rew", t1, t2, e, e + 3.0 * d * D, C'24,86,56');
   TgLine(p + "en", t1, t2, e, clrSilver, StringFormat(" Entry %s", DoubleToString(e, dg)));
   TgLine(p + "sl", t1, t2, e - d * D, C'239,68,68', StringFormat(" SL %s", DoubleToString(e - d * D, dg)));
   for(int k = 1; k <= 3; k++)
      TgLine(p + "tp" + IntegerToString(k), t1, t2, e + k * d * D, C'34,197,94',
             StringFormat(" TP%d  1:%d  %s%s", k, k, DoubleToString(e + k * d * D, dg), g_tg[i].tp >= k ? "  [done]" : ""));
  }
void TgRemove(const int i)
  {
   ObjectsDeleteAll(0, TgPre(i));
   int n = ArraySize(g_tg);
   if(i != n - 1) g_tg[i] = g_tg[n - 1];
   ArrayResize(g_tg, n - 1);
  }
void TgSigSend(const int i, const string body)
  {
   string txt = TgNumTxt(g_tg[i].num) + "\n\n" + body;
   TgDraw(i);
   ChartRedraw(0);
   /*P294*/{if(TsLogAllowed(2,12)) PrintFormat("TrueSMC TGSIG | id=%d | %s", g_tg[i].id, body);}
   if(!InpAlertOn || !InpAlTg) return;
   string fm = AlBidi(txt);
   if(!(InpTgShot && AlTelegramPhoto(fm))) AlTelegram(fm);
  }
void TgSigOpen(const int id, const int dir, const double e, const double sl)
  {
   if(!InpTgSig || MQLInfoInteger(MQL_TESTER)) return;
   double D = MathAbs(e - sl);
   if(D <= 0.0) return;
   MqlDateTime dt; TimeToStruct(TimeCurrent(), dt);
   int key = dt.year * 10000 + dt.mon * 100 + dt.day;
   //--- 14.215 شماره‌ی سیگنال در روز، ماندگار (با ری‌استارت اکسپرت صفر نمی‌شود)
   string gk = "TSMC_TGN_" + IntegerToString((long)InpMagic) + "_" + _Symbol;
   if(g_tgDayKey == 0 && GlobalVariableCheck(gk + "_k")) { g_tgDayKey = (int)GlobalVariableGet(gk + "_k"); g_tgDayN = (int)GlobalVariableGet(gk + "_n"); }
   if(key != g_tgDayKey) { g_tgDayKey = key; g_tgDayN = 0; }
   g_tgDayN++;
   GlobalVariableSet(gk + "_k", (double)g_tgDayKey); GlobalVariableSet(gk + "_n", (double)g_tgDayN);
   g_tgLastNum = g_tgDayN;
   int n = ArraySize(g_tg);
   ArrayResize(g_tg, n + 1);
   g_tg[n].id = id; g_tg[n].dir = dir; g_tg[n].e = e; g_tg[n].D = D; g_tg[n].num = g_tgDayN; g_tg[n].tp = 0; g_tg[n].t0 = TimeCurrent();
   TgDraw(n);
   ChartRedraw(0);
  }
void TgSigTick()
  {
   if(!InpTgSig || MQLInfoInteger(MQL_TESTER)) return;
   for(int i = ArraySize(g_tg) - 1; i >= 0; i--)
     {
      int d = g_tg[i].dir;
      double px = (d > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_BID) : SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      if(px <= 0.0) continue;
      double r = (px - g_tg[i].e) * d / g_tg[i].D;
      //--- تارگت‌ها
      int hit = (int)MathFloor(r + 1e-9);
      if(hit > 3) hit = 3;
      if(hit > g_tg[i].tp)
        {
         g_tg[i].tp = hit;
         if(hit == 1) TgSigSend(i, "TP1 Done ✅");
         else if(hit == 2) TgSigSend(i, "TP1 Done ✅\nTP2 Done ✅✅");
         else { TgSigSend(i, "Full Target 🎯✅✅✅"); TgRemove(i); continue; }
        }
      //--- 14.215 ردیابی کاملاً مجازی و مستقل از معامله‌ی واقعی: تا TP3 (1:3) یا حدضرر؛ بعد از آن این سیگنال رها می‌شود
      double stopR = (g_tg[i].tp == 0 || !InpTgSigBe) ? -1.0 : (g_tg[i].tp == 1 ? 0.0 : 1.0);
      if(r <= stopR + 1e-9 && (g_tg[i].tp == 0 || InpTgSigBe))
        {
         if(g_tg[i].tp == 0) TgSigSend(i, "Stop Loss ❌");
         else if(g_tg[i].tp == 1) TgSigSend(i, "معامله " + AlSymFa() + " پس از تارگت اول برگشت و سر به سر بسته شد ❌✅");
         else TgSigSend(i, "معامله " + AlSymFa() + " پس از تارگت دوم برگشت و روی تارگت اول بسته شد ✅");
         TgRemove(i);
         continue;
        }
     }
  }

//+------------------------------------------------------------------+
//| 14.215 تست اتصال تلگرام: توکن/چت‌آیدی، getMe، پیام و عکس تستی     |
//+------------------------------------------------------------------+
string AlTgHint(const int er)
  {
   if(er == 4014) return "آدرس تلگرام در Tools > Options > Expert Advisors > Allow WebRequest اضافه نشده";
   if(er == 5203) return "اتصال به تلگرام برقرار نشد (فیلتر/VPN تمام‌تونل/پروکسی؛ یا InpTgBase)";
   return "خطای شبکه " + IntegerToString(er);
  }
void AlTgTest()
  {
   if(MQLInfoInteger(MQL_TESTER)) { /*P294*/{if(TsLogAllowed(2,13)) Print("TrueSMC TGTEST | در استراتژی‌تستر ارسال تلگرام انجام نمی‌شود");} return; }
   string res = "";
   if(StringLen(InpTgToken) < 10) res = "❌ InpTgToken خالی/ناقص است";
   else if(StringLen(InpTgChat) < 2) res = "❌ InpTgChat (شناسه کانال) خالی است";
   else
     {
      g_alTgPause = 0; g_alTgFail = 0;
      char post[], rs[]; string rh = "";
      ResetLastError();
      int code = WebRequest("GET", InpTgBase + "/bot" + InpTgToken + "/getMe", "", 5000, post, rs, rh);
      int er = GetLastError();
      if(code == 401 || code == 404) res = "❌ توکن اشتباه است (http=" + IntegerToString(code) + ")";
      else if(code != 200) res = "❌ اتصال: http=" + IntegerToString(code) + " | " + AlTgHint(er);
      else
        {
         string js = CharArrayToString(rs, 0, -1, CP_UTF8);
         int p = StringFind(js, "\"username\":\"");
         string bn = "";
         if(p >= 0) { int q = StringFind(js, "\"", p + 12); bn = StringSubstr(js, p + 12, q - p - 12); }
         string cap = "✅ تست اتصال TrueSMC " + AlSym() + " | " + TimeToString(TimeCurrent(), TIME_DATE | TIME_MINUTES);
         bool ok = (InpTgShot ? AlTelegramPhoto(cap) : false);
         if(!ok) ok = AlTelegram(cap);
         res = ok ? "✅ تلگرام وصل است (ربات @" + bn + ") و پیام تست به کانال رفت" : "⚠️ ربات وصل است (@" + bn + ") ولی ارسال به کانال نشد: ربات را ادمین کانال کن یا InpTgChat را چک کن (لاگ را ببین)";
         if(ok && !InpAlTg) res += " | توجه: InpAlTg خاموش است و پیام‌های واقعی ارسال نمی‌شوند";
        }
     }
   /*P294*/{if(TsLogAllowed(2,14)) PrintFormat("TrueSMC TGTEST | %s", res);}
   Alert(res);
  }
