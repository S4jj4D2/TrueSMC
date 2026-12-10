//+------------------------------------------------------------------+
//| Tsmc_Reason.mqh — 14.100 دلیل ورود + امتیازدهی جهت                |
//| هر رویداد ساختاری (ChoCh/BOS/IDM Sweep/لمس DP-EX-MPL/فلیپ) روی همه|
//| تایم‌فریم‌ها و سطوح (ماژور/مینور/ساب‌مینور)  |
//| و سشن در یک ژورنال ثبت می‌شود؛ امتیاز = امتیاز تایم‌فریم +   |
//| امتیاز سطح. جهت و دلیل ورود از همین ژورنال می‌آید.                |
//+------------------------------------------------------------------+
struct RsEv
  {
   datetime t;       // زمان کندل رویداد
   int      tf;      // تایم‌فریم
   int      lvl;     // 0 ماژور | 1 مینور | 2 ساب‌مینور
   int      kind;    // 1 ChoCh | 2 BOS | 3 IDM Sweep | 4 DP | 5 EX/MPL/ENG | 6 فلیپ | 13 سشن | 14 سویپ سقف/کف ساختار | 15 سویپ ENG
   int      dir;     // +1 خرید | −1 فروش
   int      eid;     // شناسه موتور (برای حذف تکراری)
   double   pts;
   long     exp;     // عمر (ثانیه)
   string   nm;
   double   zt, zb;  // 14.179 هندسه‌ی ناحیه‌ی لمس‌شده (قیمت مطلق بالا/پایین)؛ ۰ = ندارد
  };
RsEv   g_rs[];
string g_rsGeo = "";   // 14.179 هندسه‌ی ناحیه‌های هم‌جهتِ زنده: «نام;بالا;پایین,»
int    g_rsDir = 0;
double g_rsB = 0.0, g_rsS = 0.0;

string RsTfNm(const int tf)
  {
   int s = PeriodSeconds((ENUM_TIMEFRAMES)tf);
   if(s <= 60) return "1m";
   if(s <= 300) return "5m";
   if(s <= 900) return "15m";
   if(s <= 1800) return "30m";
   if(s <= 3600) return "1H";
   if(s <= 14400) return "4H";
   if(s <= 86400) return "1D";
   return "1W";
  }
double RsTfPts(const int tf)
  {
   int s = PeriodSeconds((ENUM_TIMEFRAMES)tf);
   if(s <= 60) return InpRsPtsM1;
   if(s <= 300) return InpRsPtsM5;
   if(s <= 1800) return InpRsPtsM15;
   if(s <= 3600) return InpRsPtsH1;
   if(s <= 14400) return InpRsPtsH4;
   if(s <= 86400) return InpRsPtsD1;
   return InpRsPtsW1;
  }
double RsLvlPts(const int lvl) { return (lvl == 0) ? InpRsLvlMaj : (lvl == 1) ? InpRsLvlMin : InpRsLvlSub; }
long RsAgeSec(const int tf)                                   // عمر رویداد = تعداد کندل همان تایم‌فریم
  {
   int s = PeriodSeconds((ENUM_TIMEFRAMES)tf);
   int nb = (s <= 60) ? 120 : (s <= 300) ? 60 : (s <= 1800) ? 48 : (s <= 3600) ? 48 : (s <= 14400) ? 30 : (s <= 86400) ? 10 : 4;
   return (long)(nb * (double)s * InpRsAgeMul);
  }
void RsCopy(const int d, const int s)
  {
   g_rs[d].t = g_rs[s].t; g_rs[d].tf = g_rs[s].tf; g_rs[d].lvl = g_rs[s].lvl; g_rs[d].kind = g_rs[s].kind; g_rs[d].dir = g_rs[s].dir;
   g_rs[d].eid = g_rs[s].eid; g_rs[d].pts = g_rs[s].pts; g_rs[d].exp = g_rs[s].exp; g_rs[d].nm = g_rs[s].nm; g_rs[d].zt = g_rs[s].zt; g_rs[d].zb = g_rs[s].zb;
  }
void RsDel(const int x)
  {
   int n = ArraySize(g_rs);
   for(int i = x; i < n - 1; i++) RsCopy(i, i + 1);
   ArrayResize(g_rs, n - 1);
  }
void RsAdd(const datetime t, const int tf, const int lvl, const int kind, const int dir, const int eid, const string nm, const long expSec = 0, const double zt = 0.0, const double zb = 0.0)
  {
   if(dir == 0 || t <= 0) return;
   for(int i = ArraySize(g_rs) - 1; i >= 0; i--)
     {
      if(g_rs[i].tf == tf && g_rs[i].lvl == lvl && g_rs[i].kind == kind && g_rs[i].dir == dir)
        {
         if(g_rs[i].t >= t) return;                           // همین رویداد یا جدیدتر از آن ثبت است
         RsDel(i);                                            // فقط جدیدترین رویداد از هر نوع/سطح/جهت
        }
      else if(kind == 1 && g_rs[i].tf == tf && g_rs[i].lvl == lvl && g_rs[i].dir == -dir && g_rs[i].t < t)
         RsDel(i);                                            // ChoCh مخالف رویدادهای قدیمی‌تر همان تایم‌فریم/سطح را باطل می‌کند
     }
   int n = ArraySize(g_rs);
   if(n >= 200) { RsDel(0); n = ArraySize(g_rs); }
   ArrayResize(g_rs, n + 1);
   g_rs[n].t = t; g_rs[n].tf = tf; g_rs[n].lvl = lvl; g_rs[n].kind = kind; g_rs[n].dir = dir; g_rs[n].eid = eid;
   g_rs[n].pts = RsTfPts(tf) + RsLvlPts(lvl);
   if((kind == 3 || kind == 13) && PeriodSeconds((ENUM_TIMEFRAMES)tf) > 60) g_rs[n].pts *= InpRsSweepMul;   // 14.107 سویپ نقدینگی تایم‌فریم بالاتر وزن بیشتر
   if(kind >= 14) g_rs[n].pts = 0.0;                        // 14.182 سویپ سقف/کف ساختار و ENG فقط ماشه‌ی حفاظت و لاگ‌اند؛ امتیاز جهت/ورود را عوض نمی‌کنند
   g_rs[n].exp = (expSec > 0) ? expSec : RsAgeSec(tf);
   g_rs[n].nm = nm;
   g_rs[n].zt = MathMax(zt, zb); g_rs[n].zb = (zt > 0.0 && zb > 0.0) ? MathMin(zt, zb) : MathMax(zt, zb);
  }
void RsPurge()
  {
   datetime now = TimeCurrent();
   for(int i = ArraySize(g_rs) - 1; i >= 0; i--)
      if(now - g_rs[i].t > g_rs[i].exp) RsDel(i);
  }
void RsEng(CTsmcEngine *g, const int lvl)
  {
   if(g == NULL) return;
   int n = ArraySize(g.T);
   if(n < 2 || g.cur < 1 || g.cur >= n) return;
   int tf = (int)g.tf;
   if(tf == (int)InpEntryTF && lvl >= 2) return;              // ساب‌مینور تایم‌فریم ورود: خارج از امتیاز
   datetime t = g.T[g.cur];
   int eid = tf * 4 + lvl;
   string sx = (lvl == 0) ? "" : (lvl == 1) ? ".i" : ".ii";
   string tn = RsTfNm(tf) + " ";
   string chn = (lvl == 0) ? "ChoCh" : "Ch" + sx;
   if(g.evBullCH) RsAdd(t, tf, lvl, 1, 1, eid, tn + chn);
   if(g.evBearCH) RsAdd(t, tf, lvl, 1, -1, eid, tn + chn);
   if(g.evBullBOS) RsAdd(t, tf, lvl, 2, 1, eid, tn + "BOS" + sx);
   if(g.evBearBOS) RsAdd(t, tf, lvl, 2, -1, eid, tn + "BOS" + sx);
   if(g.evIDM && g.mTrend != 0) RsAdd(t, tf, lvl, 3, g.mTrend, eid, tn + "IDM" + sx + " Sweep");
   if(g.mTrend != 0)
     {
      if(g.dTch && g.dTB == g.cur) RsAdd(t, tf, lvl, 4, g.mTrend, eid, tn + "DP" + sx + " touch", 0, g.dTop, g.dBot);
      if(g.zTch && g.zTB == g.cur) RsAdd(t, tf, lvl, 5, g.mTrend, eid, tn + (g.zTyp == 1 ? "EX" : "MPL") + sx + " touch", 0, g.zTop, g.zBot);
      if(g.eTch && g.eTB == g.cur) RsAdd(t, tf, lvl, 5, g.mTrend, eid, tn + "ENG" + sx + " touch", 0, g.eLvl, g.eLvl);
     }
   //--- 14.184 فقط اکستریمِ سمت ChoCh (روند نزولی: سقف | روند صعودی: کف)؛ اکستریم سمت BOS ثبت نمی‌شود
   //--- 14.182 سویپ سقف/کف ساختار (سایه فراتر از اکستریم + کلوز برگشته داخل) و سویپ ENG (سایه فراتر از سطح ENG + کلوز برگشته)؛ جهت = واکنش مورد انتظار
   double pen = MathMax(MtCost(), _Point);
   int cc = g.cur;
   if(g.mTrend == -1 && g.mHOn && !IsNa(g.mH) && g.H[cc] > g.mH + pen && g.C[cc] < g.mH) RsAdd(t, tf, lvl, 14, -1, eid, tn + "SH" + sx + " Sweep");
   if(g.mTrend == 1 && g.mLOn && !IsNa(g.mL) && g.L[cc] < g.mL - pen && g.C[cc] > g.mL) RsAdd(t, tf, lvl, 14, 1, eid, tn + "SL" + sx + " Sweep");
   if(g.eOn && g.eTch && g.eTB == cc && !IsNa(g.eLvl))
     {
      if(g.zDir == -1 && g.H[cc] > g.eLvl + pen && g.C[cc] < g.eLvl) RsAdd(t, tf, lvl, 15, -1, eid, tn + "ENG" + sx + " Sweep", 0, g.eLvl, g.eLvl);
      if(g.zDir == 1 && g.L[cc] < g.eLvl - pen && g.C[cc] > g.eLvl) RsAdd(t, tf, lvl, 15, 1, eid, tn + "ENG" + sx + " Sweep", 0, g.eLvl, g.eLvl);
     }
   if(g.fSt[0] == 2 && g.fTB[0] == g.cur) RsAdd(t, tf, lvl, 6, -1, eid, tn + "D2S" + sx + " touch", 0, g.fBx[0].top, g.fBx[0].bot);
   if(g.fSt[1] == 2 && g.fTB[1] == g.cur) RsAdd(t, tf, lvl, 6, 1, eid, tn + "S2D" + sx + " touch", 0, g.fBx[1].top, g.fBx[1].bot);
  }
void RsPoll()
  {
   RsPurge();
   if(gChA != NULL)
      for(int k = 0; k < gChA.n; k++)
        {
         if(k == gChA.ci) { RsEng(gChA.e[k], 0); RsEng(gChA.mi, 1); RsEng(gChA.si, 2); }
         else { RsEng(gChA.e[k], 0); RsEng(gChA.m[k], 1); RsEng(gChA.s[k], 2); }
        }
   if(gChB != NULL) { RsEng(gChB.Maj(), 0); RsEng(gChB.mi, 1); RsEng(gChB.si, 2); }
   string sn[3] = {"ASIA", "LND", "NY"};
   for(int k = 0; k < SES_N && k < 3; k++)                     // سویپ سقف/کف سشن (امتیاز تایم‌فریم H4، سطح ماژور)
     {
      if(g_sesSwH[k] && g_sesTH[k] > 0) RsAdd(g_sesTH[k], (int)PERIOD_H4, 0, 13, -1, 300 + k * 2, sn[k] + " Session High sweep", 86400);
      if(g_sesSwL[k] && g_sesTL[k] > 0) RsAdd(g_sesTL[k], (int)PERIOD_H4, 0, 13, 1, 301 + k * 2, sn[k] + " Session Low sweep", 86400);
     }

  }
//--- امتیاز و دلیل ورود: ژورنال هم‌جهت + آیتم‌های خود ورود (ماشه). sD/sO = جمع امتیاز هم‌جهت / خلاف جهت
bool RsEval(const int dir, const int typ, const int a, string &txt, double &sD, double &sO, bool &htf)
  {
   sD = 0.0; sO = 0.0; htf = false; txt = "";
   g_rsGeo = "";
   g_rsZone = false; g_rsSweep = false; g_rsSweepHtf = false;
   int n = ArraySize(g_rs);
   int ent = PeriodSeconds(InpEntryTF);
   string nm[]; double pt[]; int sec[];
   int m = 0;
   ArrayResize(nm, n + 2); ArrayResize(pt, n + 2); ArrayResize(sec, n + 2);
   for(int i = 0; i < n; i++)
     {
      if(g_rs[i].dir == dir)
        {
         sD += g_rs[i].pts;
         if(g_rs[i].zt > 0.0) g_rsGeo += g_rs[i].nm + ";" + DoubleToString(g_rs[i].zt, _Digits) + ";" + DoubleToString(g_rs[i].zb, _Digits) + ",";   // 14.179
         nm[m] = g_rs[i].nm; pt[m] = g_rs[i].pts; sec[m] = PeriodSeconds((ENUM_TIMEFRAMES)g_rs[i].tf);
         if(sec[m] > ent) htf = true;
         if(sec[m] > ent && g_rs[i].kind >= 4 && g_rs[i].kind <= 6) g_rsZone = true;                    // لمس ناحیه تایم‌فریم بالاتر
         if(g_rs[i].kind == 3 || g_rs[i].kind == 13) { g_rsSweep = true; if(sec[m] > ent) g_rsSweepHtf = true; }   // گرب نقدینگی
         m++;
        }
      else sO += g_rs[i].pts;
     }
   //--- آیتم خود ماشه
   int otf = (int)InpEntryTF, olv = 0; string on = "";
   string sx = "";
   if(typ == 5) { otf = (int)InpStructTF; olv = a; sx = (a == 0) ? "" : (a == 1) ? ".i" : ".ii"; on = RsTfNm(otf) + " SCOB" + sx; }
   else if(typ == 6) { olv = a; sx = (a == 0) ? "" : (a == 1) ? ".i" : ".ii"; on = RsTfNm(otf) + " SCOB" + sx; }
   else if(typ == 7 || typ == 8) on = RsTfNm(otf) + " ChoCh";
   if(typ == 8) g_rsSweep = true;                  // ستاپ سشن خودش گرب نقدینگی است
   if(on != "")
     {
      bool have = false;
      for(int i = 0; i < m; i++) if(nm[i] == on) { have = true; break; }
      if(!have)
        {
         double p = RsTfPts(otf) + RsLvlPts(olv);
         sD += p;
         nm[m] = on; pt[m] = p; sec[m] = PeriodSeconds((ENUM_TIMEFRAMES)otf);
         if(sec[m] > ent) htf = true;
         m++;
        }
     }
   //--- مرتب‌سازی: تایم‌فریم بالاتر اول
   for(int i = 0; i < m - 1; i++)
      for(int j = i + 1; j < m; j++)
         if(sec[j] > sec[i] || (sec[j] == sec[i] && pt[j] > pt[i]))
           {
            string tn = nm[i]; nm[i] = nm[j]; nm[j] = tn;
            double tp = pt[i]; pt[i] = pt[j]; pt[j] = tp;
            int ts = sec[i]; sec[i] = sec[j]; sec[j] = ts;
           }
   for(int i = 0; i < m && i < 10; i++) txt += (i > 0 ? " + " : "") + nm[i];
   return (m > 0);
  }
void RsDirUpdate()
  {
   double b = 0.0, s = 0.0;
   int n = ArraySize(g_rs);
   for(int i = 0; i < n; i++) { if(g_rs[i].dir > 0) b += g_rs[i].pts; else s += g_rs[i].pts; }
   g_rsB = b; g_rsS = s;
   int nd = 0;
   if(b - s >= InpRsMin) nd = 1; else if(s - b >= InpRsMin) nd = -1;
   if(nd == g_rsDir) return;
   g_rsDir = nd;
   string t = ""; double sd, so; bool hf;
   if(nd != 0) RsEval(nd, 0, 0, t, sd, so, hf);
   /*P294*/{if(TsLogAllowed(2,172)) PrintFormat("TrueSMC RSD | جهت امتیازی %s | خرید=%.0f فروش=%.0f | %s", nd > 0 ? "خرید" : nd < 0 ? "فروش" : "خنثی", b, s, t);}
   if(nd != 0) RepAdd(StringFormat("🧭%s %+.0f: %s", nd > 0 ? "Buy" : "Sell", b - s, t));
  }

//--- 14.107 فلیپ M15 «تازه» = پیش از ساخت آن (حداکثر InpFlipFreshBars کندل قبل) BOS/ChoCh همان تایم‌فریم/سطح هم‌جهت رخ داده
bool RsFlipFresh(CTsmcEngine *M, const int d, const int q)
  {
   if(M == NULL) return false;
   RsEng(M, q);                                                // رویداد همین لحظه را همین الان در ژورنال ثبت کن
   int fb = M.fBrk[d], n = ArraySize(M.T);
   if(fb < 0 || fb >= n) return false;
   datetime ft = M.T[fb];
   long bar = (long)PeriodSeconds((ENUM_TIMEFRAMES)M.tf);
   int dir = (d == 1) ? 1 : -1;
   for(int i = ArraySize(g_rs) - 1; i >= 0; i--)
      if(g_rs[i].tf == (int)M.tf && g_rs[i].lvl == q && (g_rs[i].kind == 1 || g_rs[i].kind == 2) && g_rs[i].dir == dir
         && g_rs[i].t <= ft && (long)(ft - g_rs[i].t) <= (long)InpFlipFreshBars * bar)
         return true;
   return false;
  }

//+------------------------------------------------------------------+
//| 14.180 حفاظت پیش از واکنش                                         |
//| رویداد تازه‌ی ژورنال (لمس ناحیه/سویپ نقدینگی) با جهتِ خلافِ پوزیشن‌ها |
//| ۱) همه‌ی پوزیشن‌های سودده → SL = ورود ± (اسپرد+کمیسیون)           |
//| ۲) قدیمی‌ترین پوزیشن (اگر سودش کافی و تعداد کافی باز است) بسته می‌شود |
//+------------------------------------------------------------------+
datetime g_grdLastClose = 0;
string   g_grdSeen[];                                             // رویدادهای دیده‌شده (کلید = تایم‌فریم|نوع|سطح|جهت|زمان)
bool MtGuardKind(const int k)
  {
   if(k == 4 || k == 5 || k == 6) return InpGuardPoi;                       // گروه POI: لمس
   if(k == 3 || k == 13 || k == 14 || k == 15) return InpGuardSweep;   // گروه نقدینگی: سویپ
   return false;
  }
bool MtGuardSeen(const string key)
  {
   for(int i = ArraySize(g_grdSeen) - 1; i >= 0; i--) if(g_grdSeen[i] == key) return true;
   int n = ArraySize(g_grdSeen);
   if(n >= 300) { for(int i = 0; i < n - 1; i++) g_grdSeen[i] = g_grdSeen[i + 1]; n--; }
   ArrayResize(g_grdSeen, n + 1);
   g_grdSeen[n] = key;
   return false;
  }
void MtGuard()
  {
   if(!InpGuardOn || !InpRsOn) return;
   int np = ArraySize(g_mtP);
   //--- هر رویدادِ ندیده: اگر قدیمی‌تر از آخرین ورود است فقط علامت می‌خورد، وگرنه ماشه است
   datetime newest = 0;
   for(int i = 0; i < np; i++) if(g_mtP[i].t0 > newest) newest = g_mtP[i].t0;
   int pd = (np > 0) ? g_mtP[0].dir : 0;
   datetime evT = 0; string evN = "";
   for(int i = ArraySize(g_rs) - 1; i >= 0; i--)
     {
      if(!MtGuardKind(g_rs[i].kind)) continue;
      if(g_rs[i].kind == 5 && StringFind(g_rs[i].nm, "ENG") >= 0) continue;   // 14.185 لمس ENG جزو POI نیست؛ ENG فقط با سویپ (kind 15) ماشه است
      bool sess = (g_rs[i].kind == 13);                // نقدینگی سشن تایم‌فریم ساختاری ندارد
      if(!sess && g_rs[i].tf != (int)InpStructTF) continue;                  // 14.183 فقط تایم‌فریم ساختار؛ هر سه سطح ماژور/مینور/ساب‌مینور
      string key = IntegerToString(g_rs[i].tf) + "|" + IntegerToString(g_rs[i].kind) + "|" + IntegerToString(g_rs[i].lvl) + "|" + IntegerToString(g_rs[i].dir) + "|" + IntegerToString((long)g_rs[i].t);
      if(MtGuardSeen(key)) continue;                              // قبلاً دیده شده
      if(np < 1 || g_rs[i].t < newest || g_rs[i].dir != -pd) continue;   // پیش از ورود / هم‌جهت / بدون پوزیشن
      if(g_rs[i].t >= evT) { evT = g_rs[i].t; evN = g_rs[i].nm; }
     }
   if(evT == 0) return;
   /*P294*/{if(TsLogAllowed(2,173)) PrintFormat("TrueSMC GRD | ماشه‌ی حفاظت: %s (خلاف جهت %s) | پوزیشن‌ها=%d | sym=%s", evN, pd > 0 ? "خرید" : "فروش", np, _Symbol);}
   //--- ۱) ریسک‌فری همه
   double stl = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID), ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   int nBe = 0;
   for(int i = 0; i < np; i++)
     {
      ulong tk = g_mtP[i].tk;
      if(!PositionSelectByTicket(tk)) continue;
      int dr = g_mtP[i].dir;
      double want = NormalizeDouble(g_mtP[i].e0 + dr * MtCost(), _Digits);
      double curSL = PositionGetDouble(POSITION_SL), tpN = PositionGetDouble(POSITION_TP);
      if(curSL != 0.0 && (want - curSL) * dr <= 0.0) { g_mtP[i].be = true; continue; }   // از قبل ریسک‌فری یا بهتر
      if(dr > 0 ? (want >= bid - stl - _Point) : (want <= ask + stl + _Point)) continue;  // هنوز به‌اندازه‌ی کافی در سود نیست
      if(TsModify(g_mt,tk, want, tpN)) { g_mtP[i].be = true; nBe++; }
     }
   //--- ۲) بستن قدیمی‌ترین
   if(InpGuardBeOnly) { /*P294*/{if(TsLogAllowed(2,174)) PrintFormat("TrueSMC GRD | ریسک‌فری شد=%d | بستن خاموش", nBe);} return; }
   if(np <= InpGuardKeepMin || TimeCurrent() - g_grdLastClose < InpGuardCoolMin * 60) { /*P294*/{if(TsLogAllowed(2,175)) PrintFormat("TrueSMC GRD | ریسک‌فری شد=%d | بستن: تعداد/خنک‌سازی اجازه نداد", nBe);} return; }
   int oi = -1; datetime ot = 0;
   for(int i = 0; i < np; i++)
     {
      if(!PositionSelectByTicket(g_mtP[i].tk)) continue;
      datetime pt = (datetime)PositionGetInteger(POSITION_TIME);
      if(oi < 0 || pt < ot) { oi = i; ot = pt; }
     }
   if(oi < 0) return;
   ulong tk = g_mtP[oi].tk;
   if(!PositionSelectByTicket(tk)) return;
   double dd = MathAbs(g_mtP[oi].e0 - g_mtP[oi].sl0);
   double px = (g_mtP[oi].dir > 0) ? bid : ask;
   double r = (dd > 0.0) ? (px - g_mtP[oi].e0) * g_mtP[oi].dir / dd : 0.0;
   double gain = (px - g_mtP[oi].e0) * g_mtP[oi].dir;
   if(gain <= MtCost() || r < InpGuardCloseMinR)
     {
      /*P294*/{if(TsLogAllowed(2,176)) PrintFormat("TrueSMC GRD | ریسک‌فری شد=%d | قدیمی‌ترین id=%d بسته نشد (سود %.2fR < %.2fR)", nBe, g_mtP[oi].id, r, InpGuardCloseMinR);}
      return;
     }
   if(TsClose(g_mt,tk))
     {
      g_grdLastClose = TimeCurrent();
      /*P294*/{if(TsLogAllowed(2,177)) PrintFormat("TrueSMC GRD | ریسک‌فری شد=%d | قدیمی‌ترین id=%d با %.2fR بسته شد | علت: %s", nBe, g_mtP[oi].id, r, evN);}
      AlSend(3, StringFormat("🛡 حفاظت | %s\nهمه ریسک‌فری، قدیمی‌ترین با %+.2fR بسته شد\n%s", _Symbol, r, evN));
     }
  }

//+------------------------------------------------------------------+
//| 14.186 ناحیه‌ی تو در تو: بلندترین زنجیره‌ی (بزرگ ⊃ کوچک ⊃ کوچک‌تر) از ناحیه‌های |
//| لمس‌شده‌ی ژورنال هم‌جهت؛ ورود = اوردر نرم‌افزاری در برخورد به آخرین (کوچک‌ترین) باکس |
//| و SL = لبه‌ی دور همان باکس ∓ اسپرد. true = اوردر ثبت شد (مارکت نزن)          |
//+------------------------------------------------------------------+
bool MtNestTry(const bool buy, const int q)
  {
   if(!InpNestOn || !InpRsOn) return false;
   int dir = buy ? 1 : -1;
   int idx[]; double zT[], zB[]; long sec[];
   int m = 0;
   for(int i = 0; i < ArraySize(g_rs); i++)
     {
      int k = g_rs[i].kind;
      if(g_rs[i].dir != dir || !(k == 4 || k == 5 || k == 6)) continue;
      if(g_rs[i].zt <= 0.0 || g_rs[i].zb <= 0.0 || g_rs[i].zt - g_rs[i].zb < _Point * 2.0) continue;   // ENG نقطه است، باکس نیست
      ArrayResize(idx, m + 1); ArrayResize(zT, m + 1); ArrayResize(zB, m + 1); ArrayResize(sec, m + 1);
      idx[m] = i; zT[m] = g_rs[i].zt; zB[m] = g_rs[i].zb; sec[m] = PeriodSeconds((ENUM_TIMEFRAMES)g_rs[i].tf); m++;
     }
   if(m < InpNestMinChain) return false;
   //--- بلندترین زنجیره: هر عضو داخل قبلی و کوچک‌تر (ارتفاع < ۹۰٪)
   int best = -1, bestLen = 0;
   int len[], prv[];
   ArrayResize(len, m); ArrayResize(prv, m);
   for(int a = 0; a < m; a++)                                       // ترتیب: ارتفاع نزولی
      for(int b = a + 1; b < m; b++)
         if(zT[b] - zB[b] > zT[a] - zB[a]) { double t1 = zT[a], t2 = zB[a]; long t3 = sec[a]; int t4 = idx[a];
                                              zT[a] = zT[b]; zB[a] = zB[b]; sec[a] = sec[b]; idx[a] = idx[b];
                                              zT[b] = t1; zB[b] = t2; sec[b] = t3; idx[b] = t4; }
   for(int a = 0; a < m; a++)
     {
      len[a] = 1; prv[a] = -1;
      for(int b = 0; b < a; b++)
        {
         double hb = zT[b] - zB[b], ha = zT[a] - zB[a], tol = 0.05 * hb;
         if(ha < 0.9 * hb && zB[a] >= zB[b] - tol && zT[a] <= zT[b] + tol && len[b] + 1 > len[a]) { len[a] = len[b] + 1; prv[a] = b; }
        }
      if(len[a] > bestLen) { bestLen = len[a]; best = a; }
     }
   if(bestLen < InpNestMinChain || best < 0) return false;
   double zt = zT[best], zb = zB[best];
   double px = buy ? SymbolInfoDouble(_Symbol, SYMBOL_ASK) : SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double a15 = MtAtr(g_hAtr15);
   if(px <= 0.0 || a15 <= 0.0) return false;
   double dist = buy ? px - zt : zb - px;                           // مثبت = باکس پشت قیمت
   if(dist > InpNestMaxAtr * a15) return false;                     // خیلی دور
   if(buy ? (px < zb) : (px > zt)) return false;                    // قیمت از باکس رد شده
   double slO = buy ? zb - SlBuf() : zt + SlBuf();
   double eP = buy ? zt : zb;
   if(MathAbs(eP - slO) < InpNestMinCostK * MtCost()) return false; // SL به نسبت هزینه خیلی کوچک
   if(ArraySize(g_pd) >= 24) return false;
   int np = ArraySize(g_pd);
   ArrayResize(g_pd, np + 1);
   g_pdId++;
   g_pd[np].typ = 7; g_pd[np].kind = 1; g_pd[np].a = 9; g_pd[np].dir = dir; g_pd[np].src = 1; g_pd[np].q = q;
   g_pd[np].id = g_pdId; g_pd[np].zt = zt; g_pd[np].zb = zb; g_pd[np].slO = slO; g_pd[np].slS = slO; g_pd[np].tgt = 0.0;
   g_pd[np].t0 = TimeCurrent();
   string chain = "";
   for(int c = best; c >= 0; c = prv[c]) chain = g_rs[idx[c]].nm + (chain == "" ? "" : " < ") + chain;
   /*P294*/{if(TsLogAllowed(2,178)) PrintFormat("TrueSMC NEST | ثبت پله‌ی باکس کوچک #%d d=%d | زنجیره %d سطح: %s | باکس %.5f-%.5f | SL %.5f | فاصله %.2f×ATR | sym=%s", g_pdId, dir, bestLen, chain, zb, zt, slO, dist / a15, _Symbol);}
   return true;
  }
