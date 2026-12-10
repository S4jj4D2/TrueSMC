//+------------------------------------------------------------------+
//| TrueSMC.mq5                                                      |
//| Copyright © S4jj4D_Finance                                       |
//| TrueSMC — ساختار بازار، IDM، EX/MPL/DP/ENG، فلیپ و SCOB             |
//| رسم: همگام با اصلاحات ساختاری و فلیپ TrueSMC EA 14.377.60          |
//|  • ساختار ماژور/مینور/ساب‌مینور با رنگ/فونت/ضخامت قابل تنظیم        |
//|  • هشدار تک‌خطی فقط برای اولین تاچ نقدینگی یا ناحیه               |
//|  • پنل کامل قبلی؛ رنگ، قلم و اندازه از تنظیمات قابل تغییر است      |
//+------------------------------------------------------------------+
#property copyright   "S4jj4D_Finance"
#property description "TrueSMC"
#property version     "14.386"
#define TSMC_INDICATOR_REVISION "14.377.117"
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

//--- کلید قانون 2.96 فلیپ — باید قبل از include موتور باشد (مثل EA)
#define K_R296    false

//+------------------------------------------------------------------+
//| ورودی‌ها                                                          |
//+------------------------------------------------------------------+
enum ENUM_PL_MODE { PL_ACCOUNT = 0,   // همه معاملات حساب
                    PL_SYMBOL  = 1,   // فقط نماد همین چارت
                    PL_MAGIC   = 2 }; // فقط یک Magic Number

enum ENUM_PANEL_CORNER40
  {
   PANEL_TR40=CORNER_RIGHT_UPPER, // بالا راست
   PANEL_TL40=CORNER_LEFT_UPPER,  // بالا چپ
   PANEL_BR40=CORNER_RIGHT_LOWER, // پایین راست
   PANEL_BL40=CORNER_LEFT_LOWER   // پایین چپ
  };

enum ENUM_ALERT_LAYERS40
  {
   ALERT_MAIN40=0,       // فقط ماژور
   ALERT_MAIN_MINOR40=1, // ماژور و مینور
   ALERT_ALL40=2         // ماژور، مینور و ساب‌مینور
  };

input group "۱ ـ داده و تایم‌فریم"
input ENUM_TIMEFRAMES InpStructTF=PERIOD_M15; // ساختار
input ENUM_TIMEFRAMES InpEntryTF=PERIOD_M1;  // ورود
input ENUM_TIMEFRAMES InpBigTF=PERIOD_D1;    // مرجع بالاتر
input int InpMaxBars=5000;                  // کندل هر تایم‌فریم؛ ۱۰۰ تا ۵۰۰۰۰

input group "۲ ـ نمایش ساختار"
input bool InpShowStructObj=true; // رسم روی تایم‌فریم ساختار
input bool InpShowEntryObj=true;  // رسم روی تایم‌فریم ورود
input bool InpShowMinor=true;     // نمایش مینور
input bool InpShowSub=true;       // نمایش ساب‌مینور
input bool InpShowCirc=true;      // نشانهٔ سقف و کف تأییدشده
input bool InpShowCurveLn=true;   // منحنی گرب ساختار

input group "۳ ـ پنل قبلی؛ نمایش و محاسبه"
input bool InpShowPanel=true;                    // نمایش پنل
input ENUM_PANEL_CORNER40 InpPanelCorner=PANEL_TL40; // گوشهٔ پنل
input int InpPanelX=8;                           // فاصلهٔ افقی
input int InpPanelY=24;                          // فاصلهٔ عمودی
input int InpPanelScale=100;                     // مقیاس کلی؛ ۸۰ تا ۱۳۰ درصد
input int InpPanelWidth=292;                     // عرض پایه؛ ۲۹۲ تا ۷۰۰ پیکسل
input bool InpPanelCurve=true;                   // نمایش منحنی قبلی
input int InpCurveN=40;                          // تعداد خروج‌های اخیر منحنی؛ ۵ تا ۳۰۰
input bool InpPanelTf=true;                      // جهت ساختار و زمان کندل
input ENUM_PL_MODE InpPlMode=PL_ACCOUNT;         // محدودهٔ آمار سودوزیان
input long InpPlMagic=0;                         // شناسه؛ فقط فیلتر آمار شناسه‌دار

input group "۴ ـ رنگ‌های پنل"
input color InpPanelBg=C'15,23,42';              // پس‌زمینه
input color InpPanelCard=C'30,41,59';            // کارت‌ها و سربرگ
input color InpPanelBorder=C'51,65,85';          // کادر و جداکننده‌ها
input color InpPanelText=C'226,232,240';         // متن اصلی
input color InpPanelMuted=C'148,163,184';        // متن فرعی
input color InpPanelAccent=C'20,184,166';        // تأکید و نوار پیشرفت
input color InpPanelPositive=C'34,197,94';       // سود و جهت صعودی
input color InpPanelNegative=C'248,113,113';     // زیان و جهت نزولی
input color InpPanelWarning=C'251,191,36';       // هشدار زمان کندل

input group "۵ ـ قلم پنل؛ مستقل از قلم رسم چارت"
input string InpPanelFont="Segoe UI";           // قلم متن عادی
input string InpPanelHeadFont="Segoe UI Semibold"; // قلم عنوان‌ها و ارقام برجسته
input string InpPanelNumFont="Consolas";        // قلم ساعت‌ها
input int InpPanelFontSize=8;                   // اندازهٔ پایه؛ ۶ تا ۱۲، همراه با چیدمان

input group "۶ ـ هشدارهای فارسی"
input bool InpAlertOn=true;           // فعال‌سازی هشدار
input ENUM_ALERT_LAYERS40 InpAlLayers=ALERT_ALL40; // لایه‌های هشدار
input bool InpAlEnter=true;           // اولین تاچ نقدینگی یا ناحیه

input group "۷ ـ سبک رسم سفارشی؛ با خاموش‌کردن تطبیق فعال می‌شود"
input bool InpMatchEaStyle=true;       // تطبیق ظاهر رسم با اکسپرت
input color InpMajCol=C'103,58,183';    // رنگ ماژور
input color InpMinCol=C'211,47,47';     // رنگ مینور
input color InpSubCol=C'30,144,255';    // رنگ ساب‌مینور
input string InpFont="Arial";         // قلم رسم روی چارت
input int InpTextSize=8;               // اندازهٔ متن اصلی؛ ۶ تا ۱۴
input int InpLineW=1;                  // ضخامت خط؛ ۱ تا ۵

// Derived presentation values; these do not change engine eligibility or signals.
#define InpMajConfCol clrRed
#define InpMajZoneEx Tint(InpMajCol,0.75)
#define InpMajZoneMpl Tint(InpMajCol,0.82)
#define InpMinZoneEx Tint(InpMinCol,0.88)
#define InpMinZoneMpl Tint(InpMinCol,0.92)
#define InpSubZoneEx Tint(InpSubCol,0.88)
#define InpSubZoneMpl Tint(InpSubCol,0.92)
#define InpMajFont InpTextSize
#define InpMinFont MathMax(6,InpTextSize-1)
#define InpSubFont MathMax(6,InpTextSize-2)
#define InpMajStyle STYLE_SOLID
#define InpMinStyle STYLE_DASH
#define InpSubStyle STYLE_DOT
#define InpFlipD2S C'255,179,179'
#define InpFlipS2D C'178,235,242'
#define InpScobCol C'255,245,157'
#define InpPoiTxt clrBlack
#define InpCircCol clrTomato
#define InpCurveCol clrMediumOrchid

//--- ثابت‌های موتور (همان مقادیر EA)
#define K_MTF2    true
#define K_HTFMIN  true
#define K_HTFSUB  true
#define K_WICKR   0.8
#define K_SC      (InpMatchEaStyle?C'255,245,157':InpScobCol)
#define K_TINT_Z  0.70
#define K_TINT_M  0.78
#define K_D2S     C'255,179,179'
#define K_S2D     C'178,235,242'
#define MAXE      9
const int    InpTc2      = 1;
const int    InpTc2Mask  = 127;
const bool   InpTc2First = true;
const bool   InpTc2BosFree = true;
const bool   InpTc2ReExt = true;
const bool   InpTc2Wait  = false;
const bool   InpTc2Log   = true;
const bool   InpTc2NoReact = true;  // 14.249: گرب دوکندلی برای لگ‌های واکنشی/ماشه دوم و سوم اعمال نمی‌شود

//--- تنظیمات داخلی موتور؛ پیش‌فرض مطابق EA14.377.60
const bool   InpFlipNeedBrk = false; //60 completion is formation; no extra BOS/CH drawing gate
const bool   InpFlipTrigMin = true;
const bool   InpHtfFlipTrig = true;
const bool   InpSwDirChk = true;
const bool   InpNearSwCH = true;
const bool   InpFlipSubTrade = true;



const bool   InpIdmRule = true;
const bool   InpIdmLast = true;
const bool   InpIdmReact = true;
const bool   InpDpPre = true;


//--- دید اشیاء از لحظه ساخت + فونت متن‌ها (پیشوند ← پرچم تایم‌فریم)
#define VIS_MAX 12
string g_vP[VIS_MAX]; long g_vF[VIS_MAX]; int g_vN = 0;
ulong g_ld97ObjUs = 0; long g_ld97ObjN = 0; ulong g_ld97Init = 0; bool g_ld97Ready = false; //97 LOAD timing (diagnostic only)
//98 in-memory index of OUR engine object names (superset of live ones). Replaces full-chart ObjectName scans.
string g_reg98[]; int g_reg98N = 0; string g_reg98Cid = ""; ulong g_ld98ScanUs = 0; ulong g_ld98FindUs = 0; long g_ld98FindN = 0;
bool Reg98Want(const string nm)
  {
   if(g_reg98Cid == "" || StringLen(nm) < 5) return false;
   string t = StringSubstr(nm, 0, 3);
   if(t != "TSA" && t != "TSB" && t != "TSC" && t != "TSP") return false;
   int p = 3; ushort c = StringGetCharacter(nm, 3);
   if(c == 'h' || c == 'm' || c == 's') p = 4;
   return StringSubstr(nm, p, StringLen(g_reg98Cid) + 1) == g_reg98Cid + "_";
  }
void Reg98Add(const string nm)
  {
   if(!Reg98Want(nm)) return;
   if(ArrayResize(g_reg98, g_reg98N + 1, 4096) != g_reg98N + 1) { g_reg98Cid = ""; return; } //98 never silently partial: see Reg98Ok
   g_reg98[g_reg98N++] = nm;
  }
void Reg98Drop(const int j) { if(j < 0 || j >= g_reg98N) return; g_reg98N--; if(j != g_reg98N) g_reg98[j] = g_reg98[g_reg98N]; g_reg98[g_reg98N] = ""; }
void Reg98Prune(const string pfx) { for(int j = g_reg98N - 1; j >= 0; j--) if(StringFind(g_reg98[j], pfx) == 0) Reg98Drop(j); }
//98 false only after an allocation failure: callers then use the original full-chart scan (96/97 behaviour)
bool Reg98Ok() { return g_reg98Cid != ""; }
bool TsmcObjCreate(const long ch, const string nm, const ENUM_OBJECT ty, const int win,
                   const datetime t1, const double p1, const datetime t2 = 0, const double p2 = 0,
                   const datetime t3 = 0, const double p3 = 0)
  {
   ulong t97 = GetMicrosecondCount();   //97 LOAD timing only
   bool ok = ObjectCreate(ch, nm, ty, win, t1, p1, t2, p2, t3, p3);
   g_ld97ObjUs += GetMicrosecondCount() - t97; g_ld97ObjN++;
   if(ok) Reg98Add(nm); //98
   if(ok)
     {
      for(int k = 0; k < g_vN; k++)
         if(StringFind(nm, g_vP[k]) == 0) { ObjectSetInteger(ch, nm, OBJPROP_TIMEFRAMES, g_vF[k]); break; }
      if(!InpMatchEaStyle && ty == OBJ_TEXT && StringFind(nm, "TSIp60_") != 0) ObjectSetString(ch, nm, OBJPROP_FONT, InpFont);
     }
   return ok;
  }
//98 timing only: ObjectFind is a synchronous terminal call; measure what remains after 98
int TsmcObjFind98(const long ch, const string nm) { ulong t98 = GetMicrosecondCount(); int r98 = ObjectFind(ch, nm); g_ld98FindUs += GetMicrosecondCount() - t98; g_ld98FindN++; return r98; }
#define ObjectCreate TsmcObjCreate
#define ObjectFind TsmcObjFind98
#include <TrueSMC_Indicator_14_386_134/Tsmc_Load74.mqh>
#include <TrueSMC_Indicator_14_386_134/Tsmc_Performance.mqh> // logging only; no trade/finance include
#include <TrueSMC_Indicator_14_386_134/TrueSMC_Engine.mqh>
#include <TrueSMC_Indicator_14_386_134/TrueSMC_Scob.mqh>
#include <TrueSMC_Indicator_14_386_134/Tsmc_Priority48.mqh> //60 drawing-only shared-source priority
#include <Canvas\Canvas.mqh>

//--- ابزارهای رنگ و نردبان تایم‌فریم (از EA)
color Tint(const color c, const double k)
  {
   uint u = (uint)c;
   int r = (int)(u & 0xFF), g = (int)((u >> 8) & 0xFF), b = (int)((u >> 16) & 0xFF);
   r = (int)MathRound(r + (255 - r) * k); g = (int)MathRound(g + (255 - g) * k); b = (int)MathRound(b + (255 - b) * k);
   return (color)((uint)r | ((uint)g << 8) | ((uint)b << 16));
  }
ENUM_TIMEFRAMES Up2(ENUM_TIMEFRAMES t)
  { return TsMajorPrimary82(t); }
ENUM_TIMEFRAMES Up1(ENUM_TIMEFRAMES t)
  {
   int s = PeriodSeconds(t);
   if(s <= 60)     return PERIOD_M5;
   if(s <= 300)    return PERIOD_M15;
   if(s <= 900)    return PERIOD_H1;
   if(s <= 3600)   return PERIOD_H4;
   if(s <= 14400)  return PERIOD_D1;
   if(s <= 86400)  return PERIOD_W1;
   if(s <= 604800) return PERIOD_MN1;
   return PERIOD_CURRENT;
  }
string TfName(ENUM_TIMEFRAMES t)
  {
   int s = PeriodSeconds(t);
   if(s >= 2419200) return "1M";
   if(s >= 604800)  return "1W";
   if(s >= 86400)   return "1D";
   if(s >= 3600)    return IntegerToString(s / 3600) + "H";
   return IntegerToString(s / 60) + "m";
  }

//+------------------------------------------------------------------+
//| سبک‌ها — از ورودی‌های اندیکاتور                                    |
//+------------------------------------------------------------------+
void EaSetStyle(CTsmcEngine *e, bool isChart)
  {
   e.st.showMaj = true;        e.st.showIDM = true;
   e.st.txtBOS  = "BOS";       e.st.txtCH   = "CH";
   e.st.txtGrab = "x";         e.st.txtIDM  = "IDM";
   e.st.majCol  = InpMajCol;   e.st.confCol = clrRed;
   e.st.circCol = clrTomato;   e.st.curvCol = clrMediumOrchid;
   e.st.fontSize= 8;           e.st.debug   = false;
   e.st.showEX  = true;
   e.st.exCol   = Tint(InpMajCol, K_TINT_Z);   e.st.mplCol = Tint(InpMajCol, K_TINT_M);
   e.st.poiTxt  = clrBlack;    e.st.wickR   = K_WICKR;
   e.st.keepDel = false;       e.st.delCol  = C'224,224,224';
   e.st.txtENG  = "ENG";       e.st.engFade = clrSilver;
   e.st.htfCol  = C'255,109,0'; e.st.htfBg  = C'255,224,204';
   e.st.solid   = STYLE_SOLID; e.st.grabSty = STYLE_DASH;
   e.st.chCol   = InpMajCol;   e.st.showCirc= true;  e.st.showCurve = true;
   e.st.txtEX   = "EX";        e.st.txtDP   = "DP";  e.st.tag = "";
   e.st.showFlip= isChart || g_FlipTrig;    // 14.22 HTF بدون رسم هم فلیپ را (مجازی) محاسبه می‌کند
   e.st.fD2S    = K_D2S;       e.st.fS2D    = K_S2D;
   e.st.dgA     = isChart ? InpDebugFrom : 0;  e.st.dgB = 0;
  }
void EaSetStyleMin(CTsmcEngine *e)
  {
   EaSetStyle(e, true);
   e.st.showMaj = true;        e.st.showIDM = true;
   e.st.txtBOS  = "BOS.i";     e.st.txtCH   = "Ch.i";
   e.st.txtIDM  = "IDM.i";     e.st.txtENG  = "ENG.i";
   e.st.txtEX   = "EX.i";      e.st.txtDP   = "DP.i";
   e.st.majCol  = InpMinCol;   e.st.chCol   = InpMinCol;
   e.st.confCol = InpMinCol;   e.st.fontSize= 7;
   e.st.exCol   = Tint(InpMinCol, 0.88);       e.st.mplCol = Tint(InpMinCol, 0.92);
   e.st.showEX  = true;
   e.st.solid   = STYLE_DASH;  e.st.grabSty = STYLE_DOT;
   e.st.showCirc= false;       e.st.showCurve = false;
   e.st.tag     = "[مینور] ";
  }
void EaSetStyleSub(CTsmcEngine *e)
  {
   EaSetStyleMin(e);
   e.st.txtBOS  = "BOS.ii";    e.st.txtCH   = "Ch.ii";
   e.st.txtIDM  = "IDM.ii";    e.st.txtENG  = "ENG.ii";
   e.st.txtEX   = "EX.ii";     e.st.txtDP   = "DP.ii";
   e.st.majCol  = InpSubCol;   e.st.chCol   = InpSubCol;
   e.st.confCol = InpSubCol;   e.st.fontSize= 6;
   e.st.exCol   = Tint(InpSubCol, 0.87);       e.st.mplCol = Tint(InpSubCol, 0.90);
   e.st.solid   = STYLE_DOT;   e.st.grabSty = STYLE_DASHDOTDOT;
   e.st.tag     = "[ساب‌مینور] ";
  }

void SetStyle(CTsmcEngine *e, bool isChart)
  {
   if(InpMatchEaStyle) { EaSetStyle(e,isChart);return; }
   e.st.showMaj = true;        e.st.showIDM = true;
   e.st.txtBOS  = "BOS";       e.st.txtCH   = "CH";
   e.st.txtGrab = "x";         e.st.txtIDM  = "IDM";
   e.st.majCol  = InpMajCol;   e.st.confCol = InpMajConfCol;
   e.st.circCol = InpCircCol;  e.st.curvCol = InpCurveCol;
   e.st.fontSize= InpMajFont;  e.st.debug   = false;
   e.st.showEX  = true;
   e.st.exCol   = InpMajZoneEx; e.st.mplCol = InpMajZoneMpl;
   e.st.poiTxt  = InpPoiTxt;   e.st.wickR   = K_WICKR;
   e.st.keepDel = false;       e.st.delCol  = C'224,224,224';
   e.st.txtENG  = "ENG";       e.st.engFade = clrSilver;
   e.st.htfCol  = C'255,109,0'; e.st.htfBg  = C'255,224,204';
   e.st.solid   = InpMajStyle; e.st.grabSty = STYLE_DASH;
   e.st.chCol   = InpMajCol;   e.st.showCirc= InpShowCirc;  e.st.showCurve = InpShowCurveLn;
   e.st.txtEX   = "EX";        e.st.txtDP   = "DP";  e.st.tag = "";
   e.st.showFlip= isChart || g_FlipTrig;
   e.st.fD2S    = InpFlipD2S;  e.st.fS2D    = InpFlipS2D;
   e.st.dgA     = 0;           e.st.dgB     = 0;
  }
void SetStyleMin(CTsmcEngine *e)
  {
   if(InpMatchEaStyle) { EaSetStyleMin(e);return; }
   SetStyle(e, true);
   e.st.showMaj = true;        e.st.showIDM = true;
   e.st.txtBOS  = "BOS.i";     e.st.txtCH   = "Ch.i";
   e.st.txtIDM  = "IDM.i";     e.st.txtENG  = "ENG.i";
   e.st.txtEX   = "EX.i";      e.st.txtDP   = "DP.i";
   e.st.majCol  = InpMinCol;   e.st.chCol   = InpMinCol;
   e.st.confCol = InpMinCol;   e.st.fontSize= InpMinFont;
   e.st.exCol   = InpMinZoneEx; e.st.mplCol = InpMinZoneMpl;
   e.st.showEX  = true;
   e.st.solid   = InpMinStyle; e.st.grabSty = STYLE_DOT;
   e.st.showCirc= false;       e.st.showCurve = false;
   e.st.tag     = "[مینور] ";
  }
void SetStyleSub(CTsmcEngine *e)
  {
   if(InpMatchEaStyle) { EaSetStyleSub(e);return; }
   SetStyleMin(e);
   e.st.txtBOS  = "BOS.ii";    e.st.txtCH   = "Ch.ii";
   e.st.txtIDM  = "IDM.ii";    e.st.txtENG  = "ENG.ii";
   e.st.txtEX   = "EX.ii";     e.st.txtDP   = "DP.ii";
   e.st.majCol  = InpSubCol;   e.st.chCol   = InpSubCol;
   e.st.confCol = InpSubCol;   e.st.fontSize= InpSubFont;
   e.st.exCol   = InpSubZoneEx; e.st.mplCol = InpSubZoneMpl;
   e.st.solid   = InpSubStyle; e.st.grabSty = STYLE_DASHDOTDOT;
   e.st.tag     = "[ساب‌مینور] ";
  }


//+------------------------------------------------------------------+
//| زنجیره موتور (کپی عین EA)                                         |
//+------------------------------------------------------------------+
class CChain
  {
public:
   CTsmcEngine *e[MAXE];            // موتورهای ماژور هر تایم‌فریم (بالاترین اول)
   CTsmcEngine *m[MAXE];            // مینور مخفی HTF
   CTsmcEngine *s[MAXE];            // ساب‌مینور مخفی HTF
   CTsmcEngine *mi;                 // مینور تایم‌فریم زنجیره
   CTsmcEngine *si;                 // ساب‌مینور تایم‌فریم زنجیره
   CTsmcScob   *sc[3];              // SCOB: 0 ماژور | 1 مینور | 2 ساب‌مینور
   bool         pending74,rebuilt74; // cooperative replay, never a ready/trade permission
   int          n;
   bool         nsw;                // 14.80 زنجیره ورود: ماژور با قاعده نزدیک‌ترین سوینگ
   int          ci;                 // اندیس موتور ماژور تایم‌فریم زنجیره
   int          done[MAXE];
   datetime     from[MAXE];
   datetime     clT[];                   // 14.77 گرب دوکندلی: کندل‌های اصلاح‌شده (Close به سطح کشیده شد)
   double       clV[];
   int          clK[];                   // اندیس موتور در زنجیره
   int          clW[];                   // 0 ماژور | 1 مینور | 2 ساب‌مینور
   ENUM_TIMEFRAMES ctf;
   string       pf;                 // پیشوند اشیاء رسم‌شده (همه موتورهای زنجیره)
   //97 LOAD timing (diagnostic only; never a ready/trade input)
   bool         ld97On; ulong ld97T0; ulong ld98S0,ld98F0; long ld98FN0; ulong ld97Data[MAXE],ld97Calc[MAXE],ld97Draw[MAXE]; long ld97Bars[MAXE],ld97Obj[MAXE];
   ulong        ld99Us[15],ld99Tm[15],ld99T,ld99K; //99 drawn-engine section profile (timing only; never a ready/trade input)
   void         Ld99Lap(const int x) { ulong now=GetMicrosecondCount(),tk=g_ld97ObjUs+g_ld98FindUs; ld99Us[x]+=now-ld99T; ld99Tm[x]+=tk-ld99K; ld99T=now; ld99K=tk; }
   void         Ld97Begin() { ld97On=true; ld97T0=GetMicrosecondCount(); ld98S0=g_ld98ScanUs; ld98F0=g_ld98FindUs; ld98FN0=g_ld98FindN; for(int k=0;k<MAXE;k++){ld97Data[k]=0;ld97Calc[k]=0;ld97Draw[k]=0;ld97Bars[k]=0;ld97Obj[k]=0;} for(int x99=0;x99<15;x99++){ld99Us[x99]=0;ld99Tm[x99]=0;} ld99T=0; ld99K=0; }
   void         Ld97Acc(const int k,const ulong c0,const ulong s0,const ulong o0,const long n0,const long bars)
     { if(!ld97On || k<0 || k>=MAXE) return; ulong now=GetMicrosecondCount(); ld97Data[k]+=s0-c0; ld97Calc[k]+=now-s0; ld97Draw[k]+=g_ld97ObjUs-o0; ld97Obj[k]+=g_ld97ObjN-n0; if(bars>0) ld97Bars[k]+=bars; }
   void         Ld97Report();

                     CChain() { ld97On=false;ld97T0=0; ld98S0=0; ld98F0=0; ld98FN0=0; ld99T=0; ld99K=0; for(int x99=0;x99<15;x99++){ld99Us[x99]=0;ld99Tm[x99]=0;}pending74=false;rebuilt74=false;Tc2MemClear(); n=0; nsw=false; ci=-1; mi=NULL; si=NULL; ctf=PERIOD_CURRENT; pf=""; for(int k=0;k<MAXE;k++){e[k]=NULL;m[k]=NULL;s[k]=NULL;done[k]=-1;from[k]=0;} for(int a=0;a<3;a++) sc[a]=NULL; }
                    ~CChain() { Free(); }
   CTsmcEngine      *Maj() { return (ci>=0)?e[ci]:NULL; }
   int               FindE(ENUM_TIMEFRAMES t) { for(int k=0;k<n;k++) if(e[k].tf==t) return k; return -1; }
   void              AddTf(ENUM_TIMEFRAMES t);
   void              BuildA(ENUM_TIMEFRAMES stf,ENUM_TIMEFRAMES big,const string cid,const string tag="TSA");
   void              BuildB(ENUM_TIMEFRAMES etf,CChain *A,const string cid);
   void              Peers(CTsmcEngine *pe0,CTsmcEngine *pe1,CTsmcEngine *pe2);
   bool              RunEngine(const int k);
   int               Tc2Gate(const int k,CTsmcEngine *E,CTsmcEngine *M,CTsmcEngine *S,const int i,const int lastClosed,const int cnt);
   void              Tc2Clip(const int k,const int w,CTsmcEngine *X,const int i,const double v);
   void              Tc2Reapply(const int k,CTsmcEngine *E,CTsmcEngine *M,CTsmcEngine *S,const int base);
   double            tcLv[MAXE][3][2];   // 14.198 حافظه‌ی اولین لمس هر سطح چاک (هر زنجیره جدا)
   datetime          tcT[MAXE][3][2];
   double            tcX[MAXE][3][2];
   void              Tc2MemClear() { for(int a=0;a<MAXE;a++) for(int b=0;b<3;b++) for(int c=0;c<2;c++) { tcLv[a][b][c]=0.0; tcT[a][b][c]=0; tcX[a][b][c]=0.0; } }
   void              Tc2Clear() { ArrayResize(clT,0); ArrayResize(clV,0); ArrayResize(clK,0); ArrayResize(clW,0); Tc2MemClear(); }
   bool              RunAll(const bool reset);
   void              Free();
  };

void CChain::AddTf(ENUM_TIMEFRAMES t)
  {
   if(t == PERIOD_CURRENT || FindE(t) >= 0 || n >= MAXE) return;
   e[n] = new CTsmcEngine();
   e[n].tf = t;
   e[n].tfNm = TfName(t);
   n++;
   AddTf(Up2(t));
   AddTf(TsMajorSecondary82(t)); //82 construct BOTH listed parents
   if(K_MTF2 && Up1(t) != Up2(t)) AddTf(Up1(t));
  }

//--- هر موتور نمودار: همسایه‌های فلیپ + SCOB
void CChain::Peers(CTsmcEngine *pe0,CTsmcEngine *pe1,CTsmcEngine *pe2)
  {
   CTsmcEngine *pe[3]; pe[0]=pe0; pe[1]=pe1; pe[2]=pe2;
   for(int a=0;a<3;a++)
      if(pe[a]!=NULL) for(int b=0;b<3;b++) pe[a].fPeer[b]=pe[b];
   for(int a=0;a<3;a++)
      if(pe[a]!=NULL)
        {
         sc[a]=new CTsmcScob();
         sc[a].E=pe[a];
         sc[a].on=true;
         sc[a].col=K_SC;
        }
   for(int a=0;a<3;a++)
      if(sc[a]!=NULL) for(int b=0;b<3;b++) sc[a].peer[b]=sc[b];
  }

//--- زنجیره A: تایم‌فریم ساختار + نردبان + Big Picture
void CChain::BuildA(ENUM_TIMEFRAMES stf,ENUM_TIMEFRAMES big,const string cid,const string tag)
  {
   Free();
   ctf=stf; pf=tag+cid+"_";                  // 11.02 پیشوند جدا برای زنجیره نمایش (TSC)
   AddTf(stf);
   AddTf(TsMajorPrimary82(InpEntryTF));AddTf(TsMajorSecondary82(InpEntryTF)); //82 required entry sources independent of structure role
   if(big!=stf && PeriodSeconds(big)>PeriodSeconds(stf)) AddTf(big);
   for(int a=0;a<n;a++)
      for(int b=a+1;b<n;b++)
         if(PeriodSeconds(e[b].tf)>PeriodSeconds(e[a].tf)) { CTsmcEngine *x=e[a]; e[a]=e[b]; e[b]=x; }
   for(int k=0;k<n;k++)
     {
      bool isChart=(e[k].tf==stf);
      e[k].draw=isChart;
      e[k].pfx=isChart?pf+"M_":tag+"h"+cid+"_"+IntegerToString(k)+"_";
      SetStyle(e[k],isChart);
      int p=FindE(Up2(e[k].tf));
      int q=FindE(TsMajorSecondary82(e[k].tf)); //82 exact listed second source, not generic one-up
      e[k].srcP=(p>=0)?e[p]:NULL;
      e[k].srcS=(q>=0)?e[q]:NULL;
      //82 srcP no cross-TF source promotion; canonical chart children linked below.
      done[k]=-1; from[k]=0;
      if(isChart) ci=k;
     }
   //--- Big Picture: تایم‌فریم ساختار از Big Picture تغذیه می‌شود (به‌جای دو پله بالاتر نردبان)
   if(ci>=0 && stf!=PERIOD_D1 && TsMajorAllowed82(stf,big,false))
     {
      int bi=FindE(big),other82=FindE(TsMajorOther82(stf,big));
      if(bi>=0) {e[ci].srcP=e[bi];e[ci].srcS=other82>=0?e[other82]:NULL;}
     }
   //--- مینور و ساب‌مینور مخفی HTF
   for(int k=0;k<n;k++)
     {
      m[k]=NULL; s[k]=NULL;
      if(!K_HTFMIN || k==ci) continue;
      m[k]=new CTsmcEngine();
      m[k].isMin=true; m[k].tf=e[k].tf; m[k].tfNm=e[k].tfNm; m[k].draw=false;
      m[k].pfx=tag+"m"+cid+"_"+IntegerToString(k)+"_";
      SetStyleMin(m[k]);
      m[k].st.showEX=true; m[k].st.showFlip=g_FlipTrig;
      m[k].srcP=e[k]; m[k].srcS=NULL;
      if(K_HTFSUB)
        {
         s[k]=new CTsmcEngine();
         s[k].isMin=true; s[k].tf=e[k].tf; s[k].tfNm=e[k].tfNm; s[k].draw=false;
         s[k].pfx=tag+"s"+cid+"_"+IntegerToString(k)+"_";
         SetStyleSub(s[k]);
         s[k].st.showEX=true; s[k].st.showFlip=g_FlipTrig;
         s[k].srcP=m[k]; s[k].srcS=NULL;
         m[k].child=s[k];
        }
     }
   for(int k=0;k<n;k++)
     {
      CTsmcEngine *P=e[k].srcP,*S=e[k].srcS;
      for(int j=0;j<n;j++)
        {
         if(P!=NULL && e[j]==P) { e[k].srcPm=m[j]; e[k].srcPs=s[j]; }
         if(S!=NULL && e[j]==S) { e[k].srcSm=m[j]; e[k].srcSs=s[j]; }
        }
      //82 srcPm no cross-TF source promotion; canonical chart children linked below.
      //82 srcPs no cross-TF source promotion; canonical chart children linked below.
     }
   ObjectsDeleteAll(0,pf);
   if(ci<0) return;
   mi=new CTsmcEngine();
   mi.isMin=true; mi.tf=stf; mi.tfNm=TfName(stf); mi.draw=true;   // نام تایم‌فریم (برچسب ماشه روی تایم‌فریم ورود: «M15 IDM.ii»)
   mi.pfx=pf+"I_";
   SetStyleMin(mi);
   mi.srcP=e[ci]; mi.srcS=NULL;    //342 daily-price triggers removed
   si=new CTsmcEngine();
   si.isMin=true; si.tf=stf; si.tfNm=TfName(stf); si.draw=true;    //342 structural sources only
   si.pfx=pf+"J_";
   SetStyleSub(si);
   si.srcP=mi; si.srcS=NULL;
   mi.child=si;
   Peers(e[ci],mi,si);
   for(int k82=0;k82<n;k82++)
     {
      if(e[k82].srcP==e[ci]) {e[k82].srcPm=mi;e[k82].srcPs=si;}
      if(e[k82].srcS==e[ci]) {e[k82].srcSm=mi;e[k82].srcSs=si;}
     } //82 canonical chart-parent children, no unprocessed duplicate engines
  }

//--- زنجیره B: تایم‌فریم ورود (ماشه = موتورهای زنجیره A)
void CChain::BuildB(ENUM_TIMEFRAMES etf,CChain *A,const string cid)
  {
   Free();
   ctf=etf; pf="TSB"+cid+"_";
   n=1; ci=0;
   e[0]=new CTsmcEngine();
   e[0].tf=etf; e[0].tfNm=TfName(etf);
   e[0].draw=true; e[0].pfx=pf+"M_";
   SetStyle(e[0],true);
   int p82=A.FindE(TsMajorPrimary82(etf)),q82=A.FindE(TsMajorSecondary82(etf));
   e[0].srcP=p82>=0?A.e[p82]:NULL;e[0].srcS=q82>=0?A.e[q82]:NULL;
   e[0].srcPm=p82<0?NULL:(p82==A.ci?A.mi:A.m[p82]);
   e[0].srcPs=p82<0?NULL:(p82==A.ci?A.si:A.s[p82]);
   e[0].srcSm=q82<0?NULL:(q82==A.ci?A.mi:A.m[q82]);
   e[0].srcSs=q82<0?NULL:(q82==A.ci?A.si:A.s[q82]); //82 bind by TF, not assumed A.Maj role
   done[0]=-1; from[0]=0;
   ObjectsDeleteAll(0,pf);
   mi=new CTsmcEngine();
   mi.isMin=true; mi.tf=etf; mi.tfNm="ماژور"; mi.draw=true;
   mi.pfx=pf+"I_";
   SetStyleMin(mi);
   mi.srcP=e[0]; mi.srcS=NULL;
   si=new CTsmcEngine();
   si.isMin=true; si.tf=etf; si.tfNm="مینور"; si.draw=true;
   si.pfx=pf+"J_";
   SetStyleSub(si);
   si.srcP=mi; si.srcS=NULL;
   mi.child=si;
   Peers(e[0],mi,si);
  }

void CChain::Free()
  {
   for(int a=0;a<3;a++) if(sc[a]!=NULL) { delete sc[a]; sc[a]=NULL; }
   if(si!=NULL) { delete si; si=NULL; }
   if(mi!=NULL) { delete mi; mi=NULL; }
   for(int k=0;k<MAXE;k++)
     {
      if(s[k]!=NULL) { delete s[k]; s[k]=NULL; }
      if(m[k]!=NULL) { delete m[k]; m[k]=NULL; }
      if(e[k]!=NULL) { delete e[k]; e[k]=NULL; }
      done[k]=-1; from[k]=0;
     }
   n=0; ci=-1;
  }

//+------------------------------------------------------------------+
//| 14.77 گرب با کلوز دوکندلی (قانون کاربر، ویدئوی ۹)                    |
//|  کندل ۱ پشت سطح ساختار Close داد و کندل ۲ برگشت = «مشکوک به گرب».      |
//|  حکم: تایم‌فریم ماژور بعدی (M1→M5 …). فقط سایه = گرب (Close کندل ۱ به   |
//|  سطح کشیده می‌شود تا موتور آن را فقط سایه ببیند) | Close پشت سطح = چاک.|
//|  اگر کندل ۱ آخرین کندل پایینی کندل بالایی بود یا کندل ۲ هم پشت سطح      |
//|  Close داد، بدون انتظار معتبر است. فقط وقتی کندل ۲ لازم باشد، پردازش     |
//|  همان کندل ۱ تا بسته‌شدن کندل ۲ نگه داشته می‌شود.                       |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES Tc2Htf(const ENUM_TIMEFRAMES t)
  {
   switch(t)
     {
      case PERIOD_M1:  return PERIOD_M5;
      case PERIOD_M5:  return PERIOD_M15;
      case PERIOD_M15: return PERIOD_H1;
      case PERIOD_H1:  return PERIOD_H4;
      case PERIOD_H4:  return PERIOD_D1;
      case PERIOD_D1:  return PERIOD_W1;
      case PERIOD_W1:  return PERIOD_MN1;
     }
   return PERIOD_CURRENT;
  }
int Tc2Bit(const ENUM_TIMEFRAMES t)
  {
   switch(t)
     {
      case PERIOD_M1:  return 1;
      case PERIOD_M5:  return 2;
      case PERIOD_M15: return 4;
      case PERIOD_H1:  return 8;
      case PERIOD_H4:  return 16;
      case PERIOD_D1:  return 32;
      case PERIOD_W1:  return 64;
     }
   return 0;
  }
//--- سطح چاک فعلی موتور X (همان منطق Tc2Cand)
void Tc2Levels(CTsmcEngine *X,double &up,double &dn)
  {
   up=X.mhPend?X.mhLvl:(X.mHOn?X.mH:NA_D);
   dn=X.mlPend?X.mlLvl:(X.mLOn?X.mL:NA_D);
  }
//--- کندل i در موتور X «Close پشت سطح ساختار» است؟ +1 بالا | −1 پایین | 0 خیر؛ lv = سطح
int Tc2Cand(CTsmcEngine *X,const int i,double &lv)
  {
   lv=0.0;
   if(X==NULL || i<=0 || i>=ArraySize(X.C) || X.mTrend==0) return 0;
   if((Tc2Bit(X.tf) & InpTc2Mask)==0) return 0;
   double up=X.mhPend?X.mhLvl:(X.mHOn?X.mH:NA_D);
   double dn=X.mlPend?X.mlLvl:(X.mLOn?X.mL:NA_D);
   bool chUp=(X.mTrend==-1), chDn=(X.mTrend==1);
   //--- 14.80 BOS هرگز بررسی نمی‌شود؛ حتی یک پیپ Close پشت سطح قبول است. گرب دوکندلی فقط برای چاک (سقف/کف تأییدشده ساختار)
   if(chUp && !IsNa(up) && X.C[i]>up) { lv=up; return 1; }
   if(chDn && !IsNa(dn) && X.C[i]<dn) { lv=dn; return -1; }
   return 0;
  }
//--- حکم: 0 = هنوز نامعلوم (کندل ۲ یا Close کندل بالاتر نیامده) | 1 = چاک معتبر | 2 = گرب
int Tc2Verdict(CTsmcEngine *X,const int i,const double lv,const int dir,const int lastClosed,const int cnt,string &why)
  {
   ENUM_TIMEFRAMES h=Tc2Htf(X.tf);
   if(h==PERIOD_CURRENT) { why="no-htf"; return 1; }
   int hs=iBarShift(_Symbol,h,X.T[i],false);
   if(hs<0) { why="no-data"; return 1; }
   datetime hOpen=iTime(_Symbol,h,hs);
   datetime hEnd=(hs>0)?iTime(_Symbol,h,hs-1):(hOpen+PeriodSeconds(h));
   if(X.T[i]+PeriodSeconds(X.tf)>=hEnd) { why="htf-close"; return 1; }                 // کندل ۱ = آخرین کندل پایینی؛ Close بالایی همان Close پشت سطح
   if(i+1<cnt && iBarShift(_Symbol,h,X.T[i+1],false)!=hs) { why="htf-close"; return 1; }   // (شکاف بازار)
   if(i+1>lastClosed) return 0;                                                          // کندل ۲ هنوز بسته نشده
   bool beyond2=(dir>0)?(X.C[i+1]>lv):(X.C[i+1]<lv);
   if(beyond2) { why="two-close"; return 1; }                                            // دو Close پشت سطح = چاک
   if(!InpTc2Wait) { why="htf-shadow"; return 2; }                                       // کندل ۲ برگشت: بالاتر هم فقط سایه فرض می‌شود
   //--- صبر تا Close کندل بالاتر که کندل ۲ در آن است
   int hs2=iBarShift(_Symbol,h,X.T[i+1],false);
   datetime hOpen2=iTime(_Symbol,h,hs2);
   datetime hEnd2=(hs2>0)?iTime(_Symbol,h,hs2-1):(hOpen2+PeriodSeconds(h));
   for(int j=i+1;j<cnt;j++)
     {
      bool last=(X.T[j]+PeriodSeconds(X.tf)>=hEnd2) || (j+1<cnt && iBarShift(_Symbol,h,X.T[j+1],false)!=hs2);
      if(!last) continue;
      if(j>lastClosed) return 0;
      bool beyondH=(dir>0)?(X.C[j]>lv):(X.C[j]<lv);
      why=beyondH?"htf-close-beyond":"htf-shadow";
      return beyondH?1:2;
     }
   return 0;
  }
string g_tc2Last = "";
void CChain::Tc2Clip(const int k,const int w,CTsmcEngine *X,const int i,const double v)
  {
   X.C[i]=v;
   int nn=ArraySize(clT);
   if(nn>=400)                                   // قدیمی‌ترین‌ها حذف
     {
      ArrayRemove(clT,0,100); ArrayRemove(clV,0,100); ArrayRemove(clK,0,100); ArrayRemove(clW,0,100);
      nn=ArraySize(clT);
     }
   ArrayResize(clT,nn+1); ArrayResize(clV,nn+1); ArrayResize(clK,nn+1); ArrayResize(clW,nn+1);
   clT[nn]=X.T[i]; clV[nn]=v; clK[nn]=k; clW[nn]=w;
  }
//--- بارگذاری دوباره داده خام از کندل base به بعد، کندل‌های اصلاح‌شده را برمی‌گرداند
void CChain::Tc2Reapply(const int k,CTsmcEngine *E,CTsmcEngine *M,CTsmcEngine *S,const int base)
  {
   int nn=ArraySize(clT);
   for(int z=0;z<nn;z++)
     {
      if(clK[z]!=k) continue;
      int j=ArrayBsearch(E.T,clT[z]);
      if(j<base || j>=ArraySize(E.T) || E.T[j]!=clT[z]) continue;
      if(clW[z]==0) E.C[j]=clV[z];
      else if(clW[z]==1 && M!=NULL) M.C[j]=clV[z];
      else if(clW[z]==2 && S!=NULL) S.C[j]=clV[z];
     }
  }
//--- قبل از پردازش کندل i: 1 = نگه دار (کندل ۲ لازم است و هنوز نیامده) | 0 = ادامه
int CChain::Tc2Gate(const int k,CTsmcEngine *E,CTsmcEngine *M,CTsmcEngine *S,const int i,const int lastClosed,const int cnt)
  {
   CTsmcEngine *X[3]; X[0]=E; X[1]=M; X[2]=S;
   int hold=0;
   for(int w=0;w<3;w++)
     {
      if(X[w]==NULL) continue;
      double lv; int d=Tc2Cand(X[w],i,lv);
      //--- 14.198 حافظه‌ی اولین لمس: سطح جدید → از نو؛ لمس این کندل بعد از حکم ثبت می‌شود (کندل نگه‌داشته‌شده دوباره ارزیابی می‌شود، پس زمان اولین لمس نگه داشته می‌شود)
      int kk=(k<MAXE)?k:MAXE-1;
      bool prevTouch=false; double prevExt=0.0;
      if(InpTc2First && X[w].mTrend!=0)
        {
         double up,dn; Tc2Levels(X[w],up,dn);
         int sd=(X[w].mTrend==-1)?0:1;                         // −1 = روند نزولی: چاک با شکست سقف
         double L0=(sd==0)?up:dn;
         if(!IsNa(L0))
           {
            if(MathAbs(tcLv[kk][w][sd]-L0)>1e-9) { tcLv[kk][w][sd]=L0; tcT[kk][w][sd]=0; tcX[kk][w][sd]=0.0; }
            prevTouch=(tcT[kk][w][sd]!=0 && tcT[kk][w][sd]<X[w].T[i]);
            prevExt=tcX[kk][w][sd];
            bool tch=(sd==0)?(X[w].H[i]>=L0):(X[w].L[i]<=L0);
            if(tch)
              {
               if(tcT[kk][w][sd]==0) { tcT[kk][w][sd]=X[w].T[i]; tcX[kk][w][sd]=(sd==0)?X[w].H[i]:X[w].L[i]; }
               else if(tcT[kk][w][sd]<X[w].T[i]) tcX[kk][w][sd]=(sd==0)?MathMax(tcX[kk][w][sd],X[w].H[i]):MathMin(tcX[kk][w][sd],X[w].L[i]);
              }
           }
        }
      if(d==0) continue;
      //49 ALL layers: an earlier native wick sweep transferred the break frontier.
      // Tc2Cand requires a STRICT close beyond that frontier (equality is NOT a break).
      // Confirm immediately: this is not a fresh first-close/two-candle-grab candidate.
      // BOS is already exempt in Tc2Cand; retain untouched CH two-close processing.
      if(
         ((d>0 && X[w].mTrend==-1 && X[w].mhPend && X[w].mhBar<i) ||
          (d<0 && X[w].mTrend==1 && X[w].mlPend && X[w].mlBar<i)))
        {
         if(TsLogAllowed(2,528)) PrintFormat("TrueSMC EA 14.377.49_CH_FRONTIER_CONFIRM | tf=%s layer=%d bar=%d dir=%d frontier=%.8f realClose=%.8f rule=PRIOR_WICK_ALL_LAYERS_STRICT_FRONTIER_CLOSE_NO_SECOND_GRAB",TfName(X[w].tf),w,i,d,lv,X[w].C[i]);
         continue;
        }
      if(X[w].tDir==d) continue;
      if(InpTc2NoReact && (X[w].trB.tDir==d || X[w].trC.tDir==d)) continue;   // 14.249 ماشه دوم/سوم (.i/.ii) در جهت شکست = منشأ واکنشی → بدون گرب دوکندلی
      if(InpTc2BosFree && w>0 && E!=NULL && E.mTrend==d)      // 14.206 شکست در جهت ماژور (ادامه‌ی ترند = BOS ماژور): اولین Close پشت سطح فوراً قبول، بدون گرب دوکندلی
        {
         string key3=TimeToString(X[w].T[i],TIME_DATE|TIME_MINUTES)+"|"+IntegerToString(k)+"|"+IntegerToString(w)+"|b";
         if(InpTc2Log && key3!=g_tc2Last && (TimeCurrent()-X[w].T[i])<=3*PeriodSeconds(X[w].tf)+60)
           {
            g_tc2Last=key3;
            /*P294*/{if(TsLogAllowed(2,294)) PrintFormat("TrueSMC TC2 | %s %s lvl=%d | VALID | dir=%+d lv=%.2f c1=%.2f | bos-continuation",TimeToString(X[w].T[i],TIME_DATE|TIME_MINUTES),TfName(X[w].tf),w,d,lv,X[w].C[i]);}
           }
         continue;
        }
      if(InpTc2First && prevTouch)                              // 14.198 سطح قبلاً لمس شده: بدون گرب دوکندلی و بدون انتظار
        {
         bool okExt=(!InpTc2ReExt) || (d>0 ? X[w].C[i]>prevExt : X[w].C[i]<prevExt);
         int v2=okExt?1:2;
         string why2=okExt?"re-touch":"below-sweep-ext";
         if(v2==2) Tc2Clip(k,w,X[w],i,lv);
         string key2=TimeToString(X[w].T[i],TIME_DATE|TIME_MINUTES)+"|"+IntegerToString(k)+"|"+IntegerToString(w)+"|"+IntegerToString(v2);
         if(InpTc2Log && key2!=g_tc2Last && (TimeCurrent()-X[w].T[i])<=3*PeriodSeconds(X[w].tf)+60)
           {
            g_tc2Last=key2;
            /*P294*/{if(TsLogAllowed(2,295)) PrintFormat("TrueSMC TC2 | %s %s lvl=%d | %s | dir=%+d lv=%.2f c1=%.2f | %s ext=%.2f",
                        TimeToString(X[w].T[i],TIME_DATE|TIME_MINUTES),TfName(X[w].tf),w,v2==2?"GRAB":"VALID",d,lv,X[w].C[i],why2,prevExt);}
           }
         continue;
        }   // 14.80 ماشه‌دار (تأییدیه ناحیه/نقدینگی HTF) هم‌جهت: دنبال بهانه ورود هستیم؛ گرب دوکندلی بررسی نمی‌شود
      string why="";
      int v=Tc2Verdict(X[w],i,lv,d,lastClosed,cnt,why);
      if(v==0) { hold=1; continue; }
      string key=TimeToString(X[w].T[i],TIME_DATE|TIME_MINUTES)+"|"+IntegerToString(k)+"|"+IntegerToString(w)+"|"+IntegerToString(v);
      if(v==2) Tc2Clip(k,w,X[w],i,lv);
      if(InpTc2Log && key!=g_tc2Last && (TimeCurrent()-X[w].T[i])<=3*PeriodSeconds(X[w].tf)+60)
        {
         g_tc2Last=key;
         /*P294*/{if(TsLogAllowed(2,296)) PrintFormat("TrueSMC TC2 | %s %s lvl=%d | %s | dir=%+d lv=%.2f c1=%.2f | %s",
                     TimeToString(X[w].T[i],TIME_DATE|TIME_MINUTES),TfName(X[w].tf),w,v==2?"GRAB":"VALID",d,lv,X[w].C[i],why);}
        }
     }
   return hold;
  }

//--- بارگذاری داده یک تایم‌فریم و پردازش کندل‌های بسته‌شده تازه (همان RunEngine اندیکاتور)
string g_jBrk[3]; datetime g_jBrkT[3];     // 14.164 آخرین شکست هر سطح ساختار (C = ChoCh | B = BOS) و زمانش (0 ماژور، 1 مینور، 2 ساب‌مینور)
void JrnRec(CTsmcEngine *X, const int q, const int i)
  {
   if(X == NULL || i < 0 || i >= ArraySize(X.T)) return;
   string b = (X.evBullCH || X.evBearCH || X.rst) ? "C" : ((X.evBullBOS || X.evBearBOS) ? "B" : "");   // 14.191 rst = Ch.i/Ch.ii شروع ساختار مینور/ساب‌مینور (پرچم ev ندارد)
   if(b == "") return;
   g_jBrk[q] = b; g_jBrkT[q] = X.T[i];
  }
bool CChain::RunEngine(const int k)
  {
   ulong c97=GetMicrosecondCount(); //97 timing only
   CTsmcEngine *E=e[k];
   E.nearSw=(nsw && k==ci);   // 14.80
   CTsmcEngine *M=(k==ci)?mi:m[k];
   CTsmcEngine *S=(k==ci)?si:s[k];
   if(M==NULL) S=NULL;
   MqlRates r[];
   ArraySetAsSeries(r,false);
   int got,base=0;
   if(from[k]==0 || done[k]<0)
     {
      int want=Bars(_Symbol,E.tf);
      if(InpMaxBars>0) want=MathMin(want,InpMaxBars);
      if(want<3) return false;
      got=CopyRates(_Symbol,E.tf,0,want,r);
      if(got<3) return false;
      from[k]=r[0].time;
     }
   else
     {
      int dn=done[k];
      datetime lt=iTime(_Symbol,E.tf,0);
      bool sClosed=TimeTradeServer()>=E.T[ArraySize(E.T)-1]+PeriodSeconds(E.tf);
      // Catch up closed effective bars held after CH or TC2; never step the open bar.
      if(lt>0 && lt==E.T[ArraySize(E.T)-1] && dn>=ArraySize(E.T)-(sClosed?1:2)) return true;
      got=CopyRates(_Symbol,E.tf,E.T[dn],TimeCurrent()+PeriodSeconds(E.tf),r);
      if(got<1) return !rebuilt74;
      if(r[0].time!=E.T[dn]) return false;
      base=dn;
     }
   //71 Normalize at the single ingestion boundary, BEFORE TC2, scenario raw
   // observers, all3 engine layers, snapshots, parent retirement and SCOB.
   // Keeping raw timestamps avoids inventing clock times; incremental anchor is done[k].
   datetime rawClosed71=0;
   for(int z71=got-1;z71>=0;z71--) if(r[z71].time+PeriodSeconds(E.tf)<=TimeTradeServer()) {rawClosed71=r[z71].time;break;}
   got=Ts71Compact(r);if(got<1) return false;
   Ts71Remember((int)E.tf,r,base==0,TimeTradeServer(),rawClosed71);
   int cnt=base+got;
   /*PERF79_INGEST_BEGIN*/
   E.MotherInvalidate79(base);
   if(M!=NULL) M.MotherInvalidate79(base);
   if(S!=NULL) S.MotherInvalidate79(base);
   /*PERF79_INGEST_END*/
   ArrayResize(E.T,cnt); ArrayResize(E.O,cnt); ArrayResize(E.H,cnt); ArrayResize(E.L,cnt); ArrayResize(E.C,cnt);
   if(M!=NULL) { ArrayResize(M.T,cnt); ArrayResize(M.O,cnt); ArrayResize(M.H,cnt); ArrayResize(M.L,cnt); ArrayResize(M.C,cnt); }
   if(S!=NULL) { ArrayResize(S.T,cnt); ArrayResize(S.O,cnt); ArrayResize(S.H,cnt); ArrayResize(S.L,cnt); ArrayResize(S.C,cnt); }
   for(int j=base;j<cnt;j++)
     {
      int x=j-base;
      E.T[j]=r[x].time; E.O[j]=r[x].open; E.H[j]=r[x].high; E.L[j]=r[x].low; E.C[j]=r[x].close;
      if(M!=NULL) { M.T[j]=r[x].time; M.O[j]=r[x].open; M.H[j]=r[x].high; M.L[j]=r[x].low; M.C[j]=r[x].close; }
      if(S!=NULL) { S.T[j]=r[x].time; S.O[j]=r[x].open; S.H[j]=r[x].high; S.L[j]=r[x].low; S.C[j]=r[x].close; }
     }
   if(InpTc2>0 && base>0) Tc2Reapply(k,E,M,S,base);   // 14.77 کندل‌های گرب دوکندلی که از داده خام دوباره بارگذاری شدند
   int lastClosed=cnt-2;
   if(TimeTradeServer()>=E.T[cnt-1]+PeriodSeconds(E.tf)) lastClosed=cnt-1;
   ulong s97=GetMicrosecondCount(),o97=g_ld97ObjUs; long n97=g_ld97ObjN; int b97=done[k]; //97 timing only
   bool p99=(ld97On && k==ci); if(p99) {ld99T=GetMicrosecondCount();ld99K=g_ld97ObjUs+g_ld98FindUs;} //99 drawn-engine profile (timing only)
   int holdAt=-1;
   for(int i=done[k]+1;i<=lastClosed;i++)
     {
      if(InpTc2>0 && Tc2Gate(k,E,M,S,i,lastClosed,cnt)==1) { holdAt=i; break; }   // 14.77 کندل ۲ لازم است
      if(p99) Ld99Lap(0); //99
      if(k==ci) for(int a=0;a<3;a++) if(sc[a]!=NULL) sc[a].Snap();
      if(p99) Ld99Lap(1); //99
      g_ts74Dirty=true;
      E.Step(i);
      if(p99) Ld99Lap(3); //99
      if(M!=NULL) M.Step(i);
      if(p99) Ld99Lap(4); //99
      if(S!=NULL) S.Step(i);
      if(p99) Ld99Lap(5); //99
      TsPriorityResolve48(E,M,S,k==ci?sc[1]:NULL,k==ci?sc[2]:NULL,i); //60 same-source same-TF drawing priority BEFORE arbitration/SCOB
      if(p99) Ld99Lap(7); //99
      //142 Event-driven: use this bar's confirmed BOS/CH flags from ANY of the three structure layers.
      if(k==ci)
        {
         bool break142=(E.evBullBOS||E.evBearBOS||E.evBullCH||E.evBearCH);
         if(M!=NULL) break142=break142||(M.evBullBOS||M.evBearBOS||M.evBullCH||M.evBearCH);
         if(S!=NULL) break142=break142||(S.evBullBOS||S.evBearBOS||S.evBullCH||S.evBearCH);
         if(break142)
           {
            datetime cut142=E.CloseTime(i); int removed142=0;
            for(int sc142=0;sc142<3;sc142++) if(sc[sc142]!=NULL) removed142+=sc[sc142].InvalidateUntouched142(cut142);
            if(TsLogAllowed(1,542)) PrintFormat("TrueSMC S142_SC_BREAK_INVALIDATE | chain=%s tf=%s at=%s layers=%d removedObjects=%d target=UNTOUCHED_SC only order=AFTER_ALL3_STEP_BEFORE_SCOB_RUN",pf,E.tfNm,TimeToString(cut142,TIME_DATE|TIME_MINUTES),1+(M!=NULL)+(S!=NULL),removed142);
           }
        }
      if(k==ci && ctf==InpStructTF) { JrnRec(E,0,i); JrnRec(M,1,i); JrnRec(S,2,i); }   // 14.164
      if(p99) Ld99Lap(10); //99
      if(k==ci)
        {
         E.FlipChk(); //342 chart-wide arbitration once AFTER allthreeSteps
         if(p99) Ld99Lap(11); //99
         E.PoiPublish342(i); if(M!=NULL) M.PoiPublish342(i); if(S!=NULL) S.PoiPublish342(i); //342 publish resolved currentbar, never rewrite earlier snapshots
         if(p99) Ld99Lap(9); //99
         for(int a=0;a<3;a++) if(sc[a]!=NULL) sc[a].Run(i);
         if(p99) Ld99Lap(13); //99
         E.PoiPublish342(i); if(M!=NULL) M.PoiPublish342(i); if(S!=NULL) S.PoiPublish342(i); //365 retire failed flip from CURRENT snapshot only, after all SC confirmations
         if(p99) Ld99Lap(9); //99
        }
      //--- 14.77 چاک این کندل باید قبل از پردازش کندل بعد توسط CheckCH دیده شود (پرچم‌ها هر Step پاک می‌شوند)
      if(InpTc2>0 && k==ci && i<lastClosed && lastClosed-i<=3 && (E.evBullCH || E.evBearCH)) { holdAt=i+1; break; }
      if(rebuilt74 && i<lastClosed && Ts74Yield()) {done[k]=i;pending74=true;Ld97Acc(k,c97,s97,o97,n97,(long)(i-b97));return false;} //74 resume ONLY AFTER TC2 hold decision
     }
   int dn2=(holdAt>=0)?holdAt-1:lastClosed;
   if(dn2>done[k]) done[k]=dn2;
   Ld97Acc(k,c97,s97,o97,n97,(long)(done[k]-b97)); //97
   return true;
  }

//97 one summary per FULL rebuild (first complete pass), printed with LogLevel>=1
void CChain::Ld97Report()
  {
   if(!ld97On) return;
   ld97On=false;
   if(!TsLogAllowed(1)) return;
   ulong d=0,c=0,w=0; long b=0,o=0;
   for(int k=0;k<n;k++) {d+=ld97Data[k];c+=ld97Calc[k];w+=ld97Draw[k];b+=ld97Bars[k];o+=ld97Obj[k];}
   PrintFormat("TrueSMC LOAD97 | chain=%s chartTF=%s engines=%d wall=%.0fms data=%.0fms calc=%.0fms objectCreate=%.0fms objects=%I64d bars=%I64d objectScan98=%.1fms index98=%d findSync98=%.1fms finds98=%I64d",
               pf,TfName(ctf),n,(GetMicrosecondCount()-ld97T0)/1000.0,d/1000.0,c/1000.0,w/1000.0,o,b,(g_ld98ScanUs-ld98S0)/1000.0,g_reg98N,(g_ld98FindUs-ld98F0)/1000.0,g_ld98FindN-ld98FN0);
   ulong tm99=0; for(int x99=0;x99<15;x99++) tm99+=ld99Tm[x99]; //99 fine profile of the drawn engine (chain chart TF)
   PrintFormat("TrueSMC LOAD99_DRAWN | chain=%s tf=%s ms: tc2=%.0f snap=%.0f stepMaj=%.0f stepMin=%.0f stepSub=%.0f prio48=%.0f publish=%.0f journal=%.0f flip=%.0f scob=%.0f | terminalObjCreateFind ms: stepMaj=%.0f stepMin=%.0f stepSub=%.0f prio48=%.0f rest=%.0f",
               pf,TfName(ctf),ld99Us[0]/1000.0,ld99Us[1]/1000.0,ld99Us[3]/1000.0,ld99Us[4]/1000.0,ld99Us[5]/1000.0,ld99Us[7]/1000.0,ld99Us[9]/1000.0,ld99Us[10]/1000.0,ld99Us[11]/1000.0,ld99Us[13]/1000.0,ld99Tm[3]/1000.0,ld99Tm[4]/1000.0,ld99Tm[5]/1000.0,ld99Tm[7]/1000.0,(tm99-ld99Tm[3]-ld99Tm[4]-ld99Tm[5]-ld99Tm[7])/1000.0);
   for(int k=0;k<n;k++)
      PrintFormat("TrueSMC LOAD97_TF | chain=%s tf=%s bars=%I64d data=%.1fms calc=%.1fms objectCreate=%.1fms objects=%I64d%s",
                  pf,TfName(e[k].tf),ld97Bars[k],ld97Data[k]/1000.0,ld97Calc[k]/1000.0,ld97Draw[k]/1000.0,ld97Obj[k],k==ci?" chart":"");
  }
bool CChain::RunAll(const bool reset)
  {
   pending74=false;
   if(reset)
     {
      rebuilt74=true;
      if(ctf==InpStructTF) for(int jq=0;jq<3;jq++) { g_jBrk[jq]=""; g_jBrkT[jq]=0; }   // 14.164
      ObjectsDeleteAll(0,pf); Reg98Prune(pf); //98
      for(int k=0;k<n;k++)
        {
         e[k].Reset(); e[k].objN=0; done[k]=-1; from[k]=0;
         if(m[k]!=NULL) { m[k].Reset(); m[k].objN=0; }
         if(s[k]!=NULL) { s[k].Reset(); s[k].objN=0; }
        }
      if(mi!=NULL) { mi.Reset(); mi.objN=0; }
      if(si!=NULL) { si.Reset(); si.objN=0; }
      for(int a=0;a<3;a++) if(sc[a]!=NULL) {sc[a].SourceReset73();sc[a].Clr();} //73 full history replay reconstructs one-use facts
      Tc2Clear();
      Ld97Begin(); //97
     }
   for(int k=0;k<n;k++)
      if(!RunEngine(k)) return false;
   Ld97Report(); //97 first complete pass after a full rebuild only
   return true;
  }

//+------------------------------------------------------------------+
//| متغیرهای سراسری                                                   |
//+------------------------------------------------------------------+
CChain  *gChA = NULL;               // زنجیره ساختار (نمایش روی تایم‌فریم ساختار؛ منبع زنجیره ورود)
CChain  *gChB = NULL;               // زنجیره ورود (نمایش روی تایم‌فریم ورود)
CChain  *gChP = NULL; //41 supplementary higher-TF rows ONLY; never overrides visible current-TF chain
bool gRdP=false;
CChain  *gChC = NULL;               // زنجیره نمایش تایم‌فریم‌های دیگر
bool     gRdA = false, gRdB = false, gRdC = false;
int      g_mode = 2;                // 0 = چارت تایم‌فریم ساختار | 1 = تایم‌فریم ورود | 2 = تایم‌فریم دیگر
ENUM_TIMEFRAMES g_ctf = PERIOD_CURRENT;
string   gCid = "";
bool     gReady = false;
datetime gLastBar = 0;
datetime gLastEntryBar=0;
bool gHistoryReset=false;
int      gHideCntA = 0, gHideCntB = 0, gHideCntC = 0;

int TfFlag(const ENUM_TIMEFRAMES t)
  {
   switch(t)
     {
      case PERIOD_M1:  return OBJ_PERIOD_M1;
      case PERIOD_M2:  return OBJ_PERIOD_M2;
      case PERIOD_M3:  return OBJ_PERIOD_M3;
      case PERIOD_M4:  return OBJ_PERIOD_M4;
      case PERIOD_M5:  return OBJ_PERIOD_M5;
      case PERIOD_M6:  return OBJ_PERIOD_M6;
      case PERIOD_M10: return OBJ_PERIOD_M10;
      case PERIOD_M12: return OBJ_PERIOD_M12;
      case PERIOD_M15: return OBJ_PERIOD_M15;
      case PERIOD_M20: return OBJ_PERIOD_M20;
      case PERIOD_M30: return OBJ_PERIOD_M30;
      case PERIOD_H1:  return OBJ_PERIOD_H1;
      case PERIOD_H2:  return OBJ_PERIOD_H2;
      case PERIOD_H3:  return OBJ_PERIOD_H3;
      case PERIOD_H4:  return OBJ_PERIOD_H4;
      case PERIOD_H6:  return OBJ_PERIOD_H6;
      case PERIOD_H8:  return OBJ_PERIOD_H8;
      case PERIOD_H12: return OBJ_PERIOD_H12;
      case PERIOD_D1:  return OBJ_PERIOD_D1;
      case PERIOD_W1:  return OBJ_PERIOD_W1;
      case PERIOD_MN1: return OBJ_PERIOD_MN1;
     }
   return OBJ_ALL_PERIODS;
  }
void SetObjVis(const string prefix, const ENUM_TIMEFRAMES tf, const bool show, int &cnt)
  {
   int tot = ObjectsTotal(0, 0, -1);
   cnt = tot;
   int fl = show ? TfFlag(tf) : OBJ_NO_PERIODS;
   for(int q = tot - 1; q >= 0; q--)
     {
      string nm = ObjectName(0, q, 0, -1);
      if(StringFind(nm, prefix) == 0) ObjectSetInteger(0, nm, OBJPROP_TIMEFRAMES, fl);
     }
  }

//+------------------------------------------------------------------+
//| اجرای موتورها + ارزیابی سیگنال‌ها (هر کندل بسته‌شده تایم‌فریم ورود) |
//+------------------------------------------------------------------+
//--- 11.02 یک زنجیره: آماده → فقط افزایشی | افزایشی ناموفق (تاریخچه عوض شد) یا هنوز آماده نیست → فقط همین زنجیره از نو
//    (قبلاً شکست هر زنجیره هر دو را روی هر تیک پاک و از نو می‌کشید → «رسم و بلافاصله حذف» بعد از عوض کردن تایم‌فریم)
bool RunChain(CChain *ch, bool &rdy, bool &rs)
  {
   rs = false;
   if(ch == NULL) return true;
   if(rdy)
     {
      if(ch.RunAll(false)) return true;
      if(ch.pending74) {rdy=false;return false;}
     }
   if(ch.pending74)
     {
      rdy=ch.RunAll(false);
      if(rdy) {rs=ch.rebuilt74;ch.rebuilt74=false;}
      return rdy;
     }
   //--- 14.22 رفع پرش/چشمک نواحی: وقتی داده کامل نیست (بعد از تغییر تایم‌فریم) بازسازی کامل هر تیک همه‌ی اشیاء را پاک و دوباره می‌کشید؛ حالا حداکثر هر ۳ ثانیه
   static uint lastFull[4] = {0, 0, 0, 0};
   int cid2 = (ch == gChA) ? 0 : (ch == gChB) ? 1 : (ch == gChC) ? 2 : 3;
   //317 tester retry clock uses simulated seconds, never PC elapsed milliseconds.
   uint nowTk = MQLInfoInteger(MQL_TESTER)?(uint)((long)TimeCurrent()*1000):GetTickCount();
   if(!rdy && lastFull[cid2] != 0 && (uint)(nowTk - lastFull[cid2]) < 3000) return false;
   lastFull[cid2] = nowTk;
   rdy = ch.RunAll(true);
   rs = rdy;
   if(rdy) ch.rebuilt74=false;
   return rdy;
  }

//+------------------------------------------------------------------+
//| اجرای زنجیره‌ها                                                    |
//+------------------------------------------------------------------+
//--- rebuilt = حداقل یکی از زنجیره‌ها از نو ساخته شد (تاریخچه عوض شده)
bool RunAllChains(bool &rebuilt)
  {
   bool rA = false, rB = false, rC = false;
   rebuilt = false;
   if(gChA != NULL)
     {
      if(!RunChain(gChA, gRdA, rA)) return false;
      if(rA) {gRdB=false;if(gChB!=NULL) gChB.pending74=false;rebuilt=true;}
     }
   if(gChB != NULL)
     {
      if(!RunChain(gChB, gRdB, rB)) return false;
      if(rB) rebuilt = true;
     }
  
   if(gChC != NULL)
     {
      if(!RunChain(gChC, gRdC, rC)) return false;
      if(rC) rebuilt = true;
     }
   if(gChP!=NULL) {bool rP=false;RunChain(gChP,gRdP,rP);}
   return true;
  }

//--- دید اشیاء: هر زنجیره فقط روی تایم‌فریم خودش؛ مینور/ساب‌مینور قابل پنهان‌شدن
void VisReg(CChain *ch, const bool show)
  {
   if(ch == NULL) return;
   ENUM_TIMEFRAMES tf = ch.ctf;
   long fMain = show ? TfFlag(tf) : OBJ_NO_PERIODS;
   long fMin  = (show && InpShowMinor) ? TfFlag(tf) : OBJ_NO_PERIODS;
   long fSub  = (show && InpShowSub)   ? TfFlag(tf) : OBJ_NO_PERIODS;
   if(g_vN + 3 > VIS_MAX) return;
   g_vP[g_vN] = ch.pf + "I_"; g_vF[g_vN] = fMin;  g_vN++;      // مینور و ساب‌مینور پیش از پیشوند کلی ثبت می‌شوند
   g_vP[g_vN] = ch.pf + "J_"; g_vF[g_vN] = fSub;  g_vN++;
   g_vP[g_vN] = ch.pf;        g_vF[g_vN] = fMain; g_vN++;
  }
void VisInit()
  {
   g_vN = 0;
   VisReg(gChA, InpShowStructObj);
   VisReg(gChB, InpShowEntryObj);
   VisReg(gChC, true);
  }
void VisApply(CChain *ch, const bool show, int &cnt)
  {
   if(ch == NULL) return;
   ENUM_TIMEFRAMES tf = ch.ctf;
   SetObjVis(ch.pf + "M_", tf, show, cnt);
   SetObjVis(ch.pf + "I_", tf, show && InpShowMinor, cnt);
   SetObjVis(ch.pf + "J_", tf, show && InpShowSub, cnt);
  }
void VisAll()
  {
   VisApply(gChA, InpShowStructObj, gHideCntA);
   VisApply(gChB, InpShowEntryObj, gHideCntB);
   VisApply(gChC, true, gHideCntC);
  }
bool IsOurObj(const string nm)
  {
   if(gChA != NULL && StringFind(nm, gChA.pf) == 0) return true;
   if(gChB != NULL && StringFind(nm, gChB.pf) == 0) return true;
   if(gChC != NULL && StringFind(nm, gChC.pf) == 0) return true;
   return false;
  }
//--- ضخامت خطوط ساختار (موتور همیشه 1 می‌گذارد)
void WidthPass()
  {
   if(InpMatchEaStyle || InpLineW <= 1) return;
   int w = MathMin(5, InpLineW);
   int tot = ObjectsTotal(0, 0, OBJ_TREND);
   for(int q = tot - 1; q >= 0; q--)
     {
      string nm = ObjectName(0, q, 0, OBJ_TREND);
      if(!IsOurObj(nm)) continue;
      if((int)ObjectGetInteger(0, nm, OBJPROP_WIDTH) != w) ObjectSetInteger(0, nm, OBJPROP_WIDTH, w);
     }
  }

//+------------------------------------------------------------------+
//| هشدار (فقط Alert متاتریدر)                                         |
//+------------------------------------------------------------------+
//131 Restore the panel's visible-chart chain after 129 alert extraction.
// Panel must follow the chart TF, not the first (structure) alert chain.
CChain *VisChain() { return g_mode==0?gChA:g_mode==1?gChB:gChC; }
//129 Indicator host; enabled setting gates tick, bar, seeding output and popup.
CChain *A129_ChainAt(const int n) { if(g_mode==2) return n==0?gChC:NULL; return n==0?gChA:(g_mode==1?gChB:NULL); }
bool A129_MasterEnabled() { return InpAlertOn; }
bool A129_AllowedTf(const ENUM_TIMEFRAMES tf) { return tf==InpStructTF || tf==InpEntryTF; }
bool A129_EnterEnabled() { return InpAlEnter; }
int A129_MaxLayer() { return (int)InpAlLayers; }
void A129_Deliver(const string msg) { if(InpAlertOn && InpAlEnter) Alert(msg); }
#include <TrueSMC_ALERT134_COMMON/Tsmc_TouchAlert134.mqh>

//--- پنل فارسی سازگار با چارت
#define PN "TSIp60_"
#define PW InpPanelWidth
#define C_BG InpPanelBg
#define C_CARD InpPanelCard
#define C_LINE InpPanelBorder
#define C_TXT InpPanelText
#define C_MUTE InpPanelMuted
#define C_ACC InpPanelAccent
#define C_GRN InpPanelPositive
#define C_RED InpPanelNegative
#define C_AMB InpPanelWarning
#define PY_HDR   0
#define PY_ACC   46      // کارت حساب
#define PY_CRV   160     // منحنی
#define CRV_H    74
#define ROW_H    26

int gPx = 8, gPy = 24;
CCanvas gCv; bool gCvOk = false;
double gTotPL = 0.0, gTodayPL = 0.0, gOpenPL = 0.0;
double gCurve[];                       // سود هر معامله‌ی بسته‌شده (آخرین InpCurveN)
int    gTradeN = 0, gWinN = 0;
ENUM_TIMEFRAMES gRowTf[3]; int gRowN = 0;
int    gPanelH = 0;

//41 Default scale/font/width exactly preserve39 panel geometry.
bool gSavedForeground41=false,gOwnForeground41=false;
double PanelScale41() { return (InpPanelScale/100.0)*(InpPanelFontSize/8.0); }
int PanelPx41(const int n) { return (int)MathRound(n*PanelScale41()); }
int PanelFont41(const int n) { return MathMax(6,(int)MathRound(n*PanelScale41())); }
void PanelPlace41()
  {
   int cw=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS),ch=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
   bool right=(int)InpPanelCorner==(int)CORNER_RIGHT_UPPER || (int)InpPanelCorner==(int)CORNER_RIGHT_LOWER;
   bool lower=(int)InpPanelCorner==(int)CORNER_LEFT_LOWER || (int)InpPanelCorner==(int)CORNER_RIGHT_LOWER;
   gPx=MathMax(0,right?cw-InpPanelX-PanelPx41(PW):InpPanelX);
   gPy=MathMax(0,lower?ch-InpPanelY-PanelPx41(gPanelH):InpPanelY);
  }

void PRect(const string n, int x, int y, int w, int h, color bg, color bd)
  {
   string nm = PN + n;
   if(ObjectFind(0, nm) < 0)
     {
      ObjectCreate(0, nm, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BORDER_TYPE, BORDER_FLAT);
     }
   ObjectSetInteger(0, nm, OBJPROP_BACK, false);
   ObjectSetInteger(0, nm, OBJPROP_ZORDER, 0);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, gPx + PanelPx41(x));
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, gPy + PanelPx41(y));
   ObjectSetInteger(0, nm, OBJPROP_XSIZE, PanelPx41(w));
   ObjectSetInteger(0, nm, OBJPROP_YSIZE, PanelPx41(h));
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, bd);
  }
void PLbl(const string n, int x, int y, const string txt, color c, int sz = 8, const string font = "", ENUM_ANCHOR_POINT an = ANCHOR_LEFT_UPPER)
  {
   string nm = PN + n;
   if(ObjectFind(0, nm) < 0)
     {
      ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_ZORDER, 1);
     }
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR, an);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, gPx + PanelPx41(x));
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, gPy + PanelPx41(y));
   ObjectSetInteger(0, nm, OBJPROP_COLOR, c);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, PanelFont41(sz));
   ObjectSetString(0, nm, OBJPROP_FONT, font==""?InpPanelFont:font);
   ObjectSetString(0, nm, OBJPROP_TEXT, txt == "" ? " " : txt);
  }
void PCard(const string n, int y, int h)
  {
   PRect(n, 10, y, PW - 20, h, C_CARD, C_CARD);
   PRect(n + "s", 10, y, 3, h, C_ACC, C_ACC);
  }
//--- عدد با جداکننده‌ی هزارگان
string FmtNum(const double v, const int dec = 2)
  {
   string s = DoubleToString(MathAbs(v), dec);
   int dot = StringFind(s, ".");
   string ip = (dot >= 0) ? StringSubstr(s, 0, dot) : s;
   string fp = (dot >= 0) ? StringSubstr(s, dot) : "";
   string out = "";
   int L = StringLen(ip);
   for(int i = 0; i < L; i++)
     {
      out += StringSubstr(ip, i, 1);
      int rem = L - 1 - i;
      if(rem > 0 && rem % 3 == 0) out += ",";
     }
   return ((v < 0.0 && MathAbs(v) >= 0.005) ? "-" : "") + out + fp;
  }
string FmtSigned(const double v) { return (v >= 0.0 ? "+" : "") + FmtNum(v); }
color  PlCol(const double v) { return (v > 0.004) ? C_GRN : ((v < -0.004) ? C_RED : C_MUTE); }

bool DealWanted(const ulong dt)
  {
   if(InpPlMode == PL_SYMBOL) return HistoryDealGetString(dt, DEAL_SYMBOL) == _Symbol;
   if(InpPlMode == PL_MAGIC)  return HistoryDealGetInteger(dt, DEAL_MAGIC) == InpPlMagic;
   return true;
  }
void TotalStats()
  {
   gTotPL = 0.0; gTodayPL = 0.0; gOpenPL = 0.0; gTradeN = 0; gWinN = 0;
   ArrayResize(gCurve, 0);
   int keep = MathMax(5, MathMin(300, InpCurveN));
   if(HistorySelect(0, TimeCurrent() + 3600))
     {
      datetime d0 = iTime(_Symbol, PERIOD_D1, 0);
      int n = HistoryDealsTotal();
      for(int i = 0; i < n; i++)
        {
         ulong dt = HistoryDealGetTicket(i);
         if(dt == 0) continue;
         ENUM_DEAL_TYPE ty = (ENUM_DEAL_TYPE)HistoryDealGetInteger(dt, DEAL_TYPE);
         if(ty != DEAL_TYPE_BUY && ty != DEAL_TYPE_SELL) continue;
         if(!DealWanted(dt)) continue;
         double v = HistoryDealGetDouble(dt, DEAL_PROFIT) + HistoryDealGetDouble(dt, DEAL_SWAP)
                  + HistoryDealGetDouble(dt, DEAL_COMMISSION) + HistoryDealGetDouble(dt, DEAL_FEE);
         gTotPL += v;
         if((datetime)HistoryDealGetInteger(dt, DEAL_TIME) >= d0) gTodayPL += v;
         ENUM_DEAL_ENTRY en = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(dt, DEAL_ENTRY);
         if(en == DEAL_ENTRY_OUT || en == DEAL_ENTRY_INOUT || en == DEAL_ENTRY_OUT_BY)
           {
            gTradeN++;
            if(HistoryDealGetDouble(dt, DEAL_PROFIT) > 0.0) gWinN++;
            int m = ArraySize(gCurve);
            if(m >= keep) { for(int q = 1; q < m; q++) gCurve[q - 1] = gCurve[q]; gCurve[m - 1] = v; }
            else { ArrayResize(gCurve, m + 1); gCurve[m] = v; }
           }
        }
     }
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(InpPlMode == PL_SYMBOL && PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(InpPlMode == PL_MAGIC && PositionGetInteger(POSITION_MAGIC) != InpPlMagic) continue;
      gOpenPL += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
     }
  }

//--- منحنی سود تجمعی معاملات بسته‌شده
void CurveDraw()
  {
   if(!gCvOk) return;
   const int W = PanelPx41(PW - 44), H = PanelPx41(40);
   gCv.Erase(0x00000000);
   int n = ArraySize(gCurve);
   double cum[]; ArrayResize(cum, n + 1); cum[0] = 0.0;
   for(int i = 0; i < n; i++) cum[i + 1] = cum[i] + gCurve[i];
   double mn = 0.0, mx = 0.0;
   for(int i = 0; i <= n; i++) { mn = MathMin(mn, cum[i]); mx = MathMax(mx, cum[i]); }
   double rng = MathMax(mx - mn, 1e-9);
   int y0 = (int)(H - 4 - (0.0 - mn) / rng * (H - 8));
   for(int x = 0; x < W; x += 5) gCv.Line(x, y0, x + 2, y0, ColorToARGB(C_MUTE, 140));
   if(n < 1) { gCv.Update(); return; }
   color cc = (cum[n] >= 0.0) ? C_GRN : C_RED;
   int px[], py[];
   ArrayResize(px, n + 1); ArrayResize(py, n + 1);
   for(int i = 0; i <= n; i++) { px[i] = 3 + (int)((double)i * (W - 6) / n); py[i] = (int)(H - 4 - (cum[i] - mn) / rng * (H - 8)); }
   for(int i = 0; i < n; i++)
      for(int x = px[i]; x <= px[i + 1]; x++)
        {
         double f = (px[i + 1] > px[i]) ? (double)(x - px[i]) / (px[i + 1] - px[i]) : 0.0;
         int yy = (int)(py[i] + f * (py[i + 1] - py[i]));
         gCv.Line(x, y0, x, yy, ColorToARGB(cc, 55));
        }
   for(int i = 0; i < n; i++)
     {
      gCv.LineAA(px[i], py[i], px[i + 1], py[i + 1], ColorToARGB(cc, 255));
      gCv.LineAA(px[i], py[i] + 1, px[i + 1], py[i + 1] + 1, ColorToARGB(cc, 200));
     }
   gCv.FillCircle(px[n], py[n], 3, ColorToARGB(cc, 255));
   gCv.Update();
  }

//--- ردیف‌های تایم‌فریم: چارت + دو تایم‌فریم بالاتر (اگر دو تا نبود یکی، اگر یکی هم نبود فقط خود چارت)
void RowsBuild()
  {
   gRowN = 0;
   ENUM_TIMEFRAMES c = g_ctf;
   gRowTf[gRowN++] = c;
   ENUM_TIMEFRAMES u1 = Up1(c), u2 = Up2(c);
   if(u1 != PERIOD_CURRENT && PeriodSeconds(u1) > PeriodSeconds(c)) gRowTf[gRowN++] = u1;
   if(u2 != PERIOD_CURRENT && PeriodSeconds(u2) > PeriodSeconds(c) && u2 != u1) gRowTf[gRowN++] = u2;
  }
CChain *PanelChain() { return VisChain(); }
//--- جهت ساختار: 1 صعودی | -1 نزولی | 0 نامشخص | -9 تایم‌فریم در زنجیره نیست
int RowTrend(CChain *ch, const ENUM_TIMEFRAMES tf, const int q)
  {
   if(ch == NULL || !gReady || (ch==gChP && !gRdP)) return -9;
   for(int k = 0; k < ch.n; k++)
     {
      if(ch.e[k] == NULL || ch.e[k].tf != tf) continue;
      if(ch.done[k]<0) return -9;
      CTsmcEngine *X = NULL;
      if(k == ch.ci) X = (q == 0) ? ch.e[k] : ((q == 1) ? ch.mi : ch.si);
      else           X = (q == 0) ? ch.e[k] : ((q == 1) ? ch.m[k] : ch.s[k]);
      return (X == NULL) ? 0 : X.mTrend;
     }
   return -9;
  }
int PanelTrend41(const ENUM_TIMEFRAMES tf,const int q)
  {
   int d=RowTrend(VisChain(),tf,q);
   if(tf==g_ctf || d!=-9) return d;
   d=RowTrend(gChA,tf,q);if(d!=-9) return d;
   return RowTrend(gChP,tf,q);
  }
//--- ثانیه‌های باقی‌مانده تا بسته‌شدن کندل جاری تایم‌فریم
long SecLeft(const ENUM_TIMEFRAMES tf, double &frac)
  {
   frac = 0.0;
   datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0) return -1;
   datetime t1;
   if(tf == PERIOD_MN1)
     {
      MqlDateTime d; TimeToStruct(t0, d);
      d.mon++; if(d.mon > 12) { d.mon = 1; d.year++; }
      d.day = 1; d.hour = 0; d.min = 0; d.sec = 0;
      t1 = StructToTime(d);
     }
   else t1 = t0 + PeriodSeconds(tf);
   datetime now=TimeTradeServer();if(now<=0) now=TimeCurrent();
   long left = (long)(t1 - now);
   if(left < 0) left = 0;
   double tot = (double)(t1 - t0);
   if(tot > 0.0) frac = 1.0 - (double)left / tot;
   if(frac < 0.0) frac = 0.0;
   if(frac > 1.0) frac = 1.0;
   return left;
  }
string FmtLeft(const long s)
  {
   if(s < 0) return "--:--:--";
   long d = s / 86400, h = (s % 86400) / 3600, m = (s % 3600) / 60, x = s % 60;
   if(d > 0) return StringFormat("%dd %02d:%02d", (int)d, (int)h, (int)m);
   return StringFormat("%02d:%02d:%02d", (int)h, (int)m, (int)x);
  }
string TfLong(const ENUM_TIMEFRAMES t)
  {
   int s = PeriodSeconds(t);
   if(s >= 2419200) return "MN1";
   if(s >= 604800)  return "W1";
   if(s >= 86400)   return "D1";
   if(s >= 3600)    return "H" + IntegerToString(s / 3600);
   return "M" + IntegerToString(s / 60);
  }

#define TFX_TF   24
#define TFX_MAJ  92
#define TFX_MIN  138
#define TFX_SUB  184
void PanelBuild()
  {
   if(!InpShowPanel) return;
   gPx = InpPanelX; gPy = InpPanelY;
   RowsBuild();
   int h = PY_CRV;
   if(InpPanelCurve) h += CRV_H + 8;
   int tfY = h;
   if(InpPanelTf) h += 30 + gRowN * ROW_H + 8;
   gPanelH = h + 4;
   PanelPlace41();
   PRect("bg", 0, 0, PW, gPanelH, C_BG, C_LINE);
   PRect("hd", 0, 0, PW, 38, C_CARD, C_CARD);
   PRect("hl", 0, 38, PW, 2, C_ACC, C_ACC);
   PLbl("t1", 14, 9, "TrueSMC", C_TXT, 11, InpPanelHeadFont);
   
   PLbl("sy", PW - 14, 12, _Symbol + "  " + TfLong(g_ctf), C_MUTE, 8, InpPanelFont, ANCHOR_RIGHT_UPPER);
   //--- کارت حساب
   PCard("ca", PY_ACC, 106);
   PLbl("e0", 24, PY_ACC + 8, "EQUITY", C_MUTE, 7, InpPanelHeadFont);
   PLbl("e1", 24, PY_ACC + 20, "", C_TXT, 15, InpPanelHeadFont);
   PLbl("e2", PW - 24, PY_ACC + 10, "", C_MUTE, 8, InpPanelFont, ANCHOR_RIGHT_UPPER);
   PLbl("e3", PW - 24, PY_ACC + 24, "", C_MUTE, 8, InpPanelFont, ANCHOR_RIGHT_UPPER);
   PRect("dv", 22, PY_ACC + 50, PW - 44, 1, C_LINE, C_LINE);
   int cw = (PW - 44) / 3;
   string tl[3] = {"TOTAL P/L", "TODAY", "OPEN"};
   for(int i = 0; i < 3; i++)
     {
      PLbl("s" + IntegerToString(i) + "a", 24 + i * cw, PY_ACC + 58, tl[i], C_MUTE, 7, InpPanelHeadFont);
      PLbl("s" + IntegerToString(i) + "b", 24 + i * cw, PY_ACC + 72, "", C_TXT, 11, InpPanelHeadFont);
     }
   //--- منحنی
   if(InpPanelCurve)
     {
      PCard("cc", PY_CRV, CRV_H);
      PLbl("c0", 24, PY_CRV + 7, "EQUITY CURVE", C_MUTE, 7, InpPanelHeadFont);
      PLbl("c1", PW - 24, PY_CRV + 7, "", C_MUTE, 7, InpPanelFont, ANCHOR_RIGHT_UPPER);
      if(gCvOk) { gCv.Destroy(); gCvOk = false; }
      gCvOk = gCv.CreateBitmapLabel(PN + "crv", gPx + PanelPx41(22), gPy + PanelPx41(PY_CRV + 24), PanelPx41(PW - 44), PanelPx41(40), COLOR_FORMAT_ARGB_NORMALIZE);
      if(gCvOk)
        {
         ObjectSetInteger(0, PN + "crv", OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, PN + "crv", OBJPROP_HIDDEN, true);
         ObjectSetInteger(0, PN + "crv", OBJPROP_ZORDER, 0);
        }
     }
   //--- ساختار و ساعت کندل
   if(InpPanelTf)
     {
      int ty = tfY;
      PCard("ct", ty, 30 + gRowN * ROW_H);
      PLbl("h0", TFX_TF, ty + 8, "TIMEFRAME", C_MUTE, 7, InpPanelHeadFont);
      PLbl("h1", TFX_MAJ, ty + 8, "MAJ", C_MUTE, 7, InpPanelHeadFont);
      PLbl("h2", TFX_MIN, ty + 8, "MIN", C_MUTE, 7, InpPanelHeadFont);
      PLbl("h3", TFX_SUB, ty + 8, "SUB", C_MUTE, 7, InpPanelHeadFont);
      PLbl("h4", PW - 24, ty + 8, "CANDLE CLOSE", C_MUTE, 7, InpPanelHeadFont, ANCHOR_RIGHT_UPPER);
      for(int r = 0; r < gRowN; r++)
        {
         int ry = ty + 28 + r * ROW_H;
         string k = IntegerToString(r);
         PLbl("r" + k + "t", TFX_TF, ry, TfLong(gRowTf[r]), (r == 0) ? C_ACC : C_TXT, 10, InpPanelHeadFont);
         PLbl("r" + k + "a", TFX_MAJ, ry, "-", C_MUTE, 10, InpPanelHeadFont);
         PLbl("r" + k + "b", TFX_MIN, ry, "-", C_MUTE, 10, InpPanelHeadFont);
         PLbl("r" + k + "c", TFX_SUB, ry, "-", C_MUTE, 10, InpPanelHeadFont);
         PLbl("r" + k + "d", PW - 24, ry, "--:--:--", C_TXT, 10, InpPanelNumFont, ANCHOR_RIGHT_UPPER);
         PRect("r" + k + "p0", TFX_TF, ry + 19, PW - 48, 2, C_LINE, C_LINE);
         PRect("r" + k + "p1", TFX_TF, ry + 19, 1, 2, C_ACC, C_ACC);
        }
     }
   ChartRedraw();
  }
//--- مقدار y ردیف‌ها در PanelBuild ثابت شد؛ برای تغییر متن فقط خصوصیات متن/رنگ را عوض می‌کنیم
void PSet(const string n, const string txt, const color c)
  {
   string nm = PN + n;
   if(ObjectFind(0, nm) < 0) return;
   ObjectSetString(0, nm, OBJPROP_TEXT, txt == "" ? " " : txt);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, c);
  }
void PanelDirsUpdate()
  {
   if(!InpShowPanel || !InpPanelTf) return;
   CChain *ch = PanelChain();
   for(int r = 0; r < gRowN; r++)
     {
      string k = IntegerToString(r);
      string suf[3] = {"a", "b", "c"};
      for(int q = 0; q < 3; q++)
        {
         int d = PanelTrend41(gRowTf[r], q);
         PSet("r" + k + suf[q], (d == 1) ? "▲" : ((d == -1) ? "▼" : "–"), (d == 1) ? C_GRN : ((d == -1) ? C_RED : C_MUTE));
        }
     }
  }
void PanelClocks()
  {
   if(!InpShowPanel || !InpPanelTf) return;
   for(int r = 0; r < gRowN; r++)
     {
      string k = IntegerToString(r);
      double fr = 0.0;
      long left = SecLeft(gRowTf[r], fr);
      PSet("r" + k + "d", FmtLeft(left), (left >= 0 && left < 30) ? C_AMB : C_TXT);
      string pn = PN + "r" + k + "p1";
      if(ObjectFind(0, pn) >= 0) ObjectSetInteger(0, pn, OBJPROP_XSIZE, MathMax(1, (int)(PanelPx41(PW - 48) * fr)));
     }
  }
void PanelStats()
  {
   if(!InpShowPanel) return;
   string cur = AccountInfoString(ACCOUNT_CURRENCY);
   double eq = AccountInfoDouble(ACCOUNT_EQUITY), bal = AccountInfoDouble(ACCOUNT_BALANCE);
   PSet("e1", FmtNum(eq) + " " + cur, C_TXT);
   PSet("e2", "Balance " + FmtNum(bal), C_MUTE);
   PSet("e3", "Floating " + FmtSigned(eq - bal), PlCol(eq - bal));
   PSet("s0b", FmtSigned(gTotPL), PlCol(gTotPL));
   PSet("s1b", FmtSigned(gTodayPL), PlCol(gTodayPL));
   PSet("s2b", FmtSigned(gOpenPL), PlCol(gOpenPL));
   if(InpPanelCurve)
     {
      double last = 0.0;
      for(int i = 0; i < ArraySize(gCurve); i++) last += gCurve[i];
      double wr = (gTradeN > 0) ? 100.0 * gWinN / gTradeN : 0.0;
      PSet("c1", StringFormat("last %d trades  %s   win %.0f%%", ArraySize(gCurve), FmtSigned(last), wr), PlCol(last));
      CurveDraw();
     }
  }
void PanelDeleteAll()
  {
   if(gCvOk) { gCv.Destroy(); gCvOk = false; }
   ObjectsDeleteAll(0, PN);
  }

void OnNewBar(); //74 cooperative continuation forward declaration
void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(id==CHARTEVENT_CUSTOM+74 && sparam=="TS74IND" && g_ts74Queued) {g_ts74Queued=false;OnNewBar();return;}
   if(id!=CHARTEVENT_CHART_CHANGE || !InpShowPanel) return;
   PanelBuild();PanelStats();PanelDirsUpdate();PanelClocks();
  }

//+------------------------------------------------------------------+
//| چرخه‌ی اجرا                                                       |
//+------------------------------------------------------------------+
//97 time from OnInit to the first complete (ready) state
void Ld97ReadyOnce()
  {
   if(g_ld97Ready) return;
   g_ld97Ready=true;
   if(TsLogAllowed(1)) PrintFormat("TrueSMC LOAD97_READY | sinceInit=%.0fms tester=%d",(GetMicrosecondCount()-g_ld97Init)/1000.0,(int)MQLInfoInteger(MQL_TESTER));
  }
//97 display-only: while the 74 background replay is still running, show the drawings made so far (<=4 redraws/s)
void Ld97Peek()
  {
   static ulong last97=0;
   ulong now97=GetMicrosecondCount();
   if(last97!=0 && now97-last97<250000) return;
   last97=now97;
   ChartRedraw();
  }
void OnNewBar()
  {
   Ts74Begin();
   bool rebuilt = false;
   bool was = gReady;
   if(gHistoryReset) {gRdA=false;gRdB=false;gRdC=false;gRdP=false;if(gChA!=NULL)gChA.pending74=false;if(gChB!=NULL)gChB.pending74=false;if(gChC!=NULL)gChC.pending74=false;if(gChP!=NULL)gChP.pending74=false;gHistoryReset=false;}
   gReady = RunAllChains(rebuilt);
   if((gChA!=NULL && gChA.pending74) || (gChB!=NULL && gChB.pending74) || (gChC!=NULL && gChC.pending74) || (gChP!=NULL && gChP.pending74)) Ts74Request("TS74IND");
   if(!gReady) {PanelDirsUpdate();Ld97Peek();return;} //97 Peek = display only
   Ld97ReadyOnce(); //97
   if(rebuilt || !was) A129_g_alSeeded = false;                 // بازسازی کامل: وضعیت فعلی بی‌صدا ثبت می‌شود
   bool paint74=g_ts74Dirty || rebuilt || !was;
   if(paint74) {VisAll();WidthPass();g_ts74Dirty=false;}
   A129_AlScanBar();
   PanelDirsUpdate();
   if(paint74) ChartRedraw();
  }

int OnInit()
  {
   Print("TrueSMC INSIDE71_POLICY | revision=14.386.146-EXPERIMENTAL indicator_base=14.377.117 source=EFFECTIVE_MOTHER inside=IGNORE_ALL live=IRREVERSIBLE_RANGE_ESCAPE rawTime=KEEP brokerStops=UNCHANGED");
   if(InpStructTF==PERIOD_CURRENT || InpEntryTF==PERIOD_CURRENT || InpBigTF==PERIOD_CURRENT ||
      PeriodSeconds(InpEntryTF)<=0 || PeriodSeconds(InpStructTF)<=PeriodSeconds(InpEntryTF) || PeriodSeconds(InpBigTF)<=PeriodSeconds(InpStructTF))
     {Print("تنظیمات نامعتبر: تایم‌فریم مرجع باید بزرگ‌تر از ساختار و ساختار بزرگ‌تر از ورود باشد؛ تایم‌فریم جاری را انتخاب نکنید.");return INIT_PARAMETERS_INCORRECT;}
   if(InpPanelWidth<292 || InpPanelWidth>700 || InpPanelFontSize<6 || InpPanelFontSize>12 ||
      InpCurveN<5 || InpCurveN>300 || StringLen(InpPanelFont)==0 || StringLen(InpPanelHeadFont)==0 || StringLen(InpPanelNumFont)==0 || (int)InpPlMode<0 || (int)InpPlMode>2)
     {Print("تنظیمات پنل نامعتبر: عرض ۲۹۲ تا ۷۰۰، اندازهٔ پایهٔ قلم ۶ تا ۱۲ و تعداد خروج‌های منحنی ۵ تا ۳۰۰ باشد؛ نام قلم‌ها خالی نباشد.");return INIT_PARAMETERS_INCORRECT;}
   if(InpMaxBars<100 || InpMaxBars>50000 || InpPanelScale<80 || InpPanelScale>130 || InpPanelX<0 || InpPanelY<0 ||
      InpTextSize<6 || InpTextSize>14 || InpLineW<1 || InpLineW>5 || StringLen(InpFont)==0 || (int)InpAlLayers<0 || (int)InpAlLayers>2 || (int)InpPanelCorner<0 || (int)InpPanelCorner>3)
     {Print("تنظیمات نامعتبر: کندل ۱۰۰ تا ۵۰۰۰۰، اندازهٔ پنل ۸۰ تا ۱۳۰، اندازهٔ متن ۶ تا ۱۴، ضخامت ۱ تا ۵ و فاصله‌ها نامنفی باشند.");return INIT_PARAMETERS_INCORRECT;}
   Print("TrueSMC | هشدار فقط برای اولین تاچ نقدینگی یا ناحیه فعال است.");
   TsPerfConfig();
   g_FlipNeedBrk = InpFlipNeedBrk; g_FlipTrigMin = InpFlipTrigMin;
   g_FlipTrig = InpHtfFlipTrig;                            // باید قبل از ساخت موتورها باشد
   g_TrgLog = false;
   g_SwDirChk = InpSwDirChk; // retired daily-price liquidity is NOT restored
   g_idmRule = InpIdmRule; g_idmLast = InpIdmLast;
   g_idmReact = InpIdmReact; g_dpPre = InpDpPre;
   gCid = "I60_"+IntegerToString(ChartID()); // own object namespace; never delete EA drawings
   g_reg98N = 0; ArrayResize(g_reg98, 0, 4096); g_reg98Cid = gCid; //98
   g_ctf = (ENUM_TIMEFRAMES)_Period;
   g_mode = (g_ctf == InpStructTF) ? 0 : ((g_ctf == InpEntryTF) ? 1 : 2);
   gChA = NULL; gChB = NULL; gChC = NULL; gChP=NULL;gRdP=false;
   gRdA = false; gRdB = false; gRdC = false;
   if(g_mode <= 1)
     {
      gChA = new CChain();
      gChA.BuildA(InpStructTF, InpBigTF, gCid);
     }
   if(g_mode == 1)
     {
      gChB = new CChain();
      gChB.nsw = InpNearSwCH; // match EA entry-major nearest-swing CH
      gChB.BuildB(InpEntryTF, gChA, gCid);
      if(gChB.si != NULL) gChB.si.noFlipTrade = !InpFlipSubTrade;
     }
   if(g_mode==1 && InpShowPanel && InpPanelTf)
     {
      gChP=new CChain();gChP.BuildA(g_ctf,g_ctf,gCid,"TSP");
      for(int k=0;k<gChP.n;k++) if(gChP.e[k]!=NULL) gChP.e[k].draw=false;
      if(gChP.mi!=NULL) gChP.mi.draw=false;
      if(gChP.si!=NULL) gChP.si.draw=false;
     }
   if(g_mode == 2)
     {
      gChC = new CChain();
      gChC.BuildA(g_ctf, g_ctf, gCid, "TSC");
     }
   VisInit();
   ArrayResize(A129_g_alKey, 0); A129_g_alSeeded = false;
   gReady = false; gLastBar = 0;
   if(InpShowPanel)
     {
      gSavedForeground41=(bool)ChartGetInteger(0,CHART_FOREGROUND);gOwnForeground41=true;
      ChartSetInteger(0,CHART_FOREGROUND,false);TotalStats();PanelBuild();PanelStats();PanelClocks();
     }
   if(!EventSetTimer(1)) {Print("راه‌اندازی زمان‌سنج ناموفق بود؛ اندیکاتور دوباره بارگذاری شود.");return INIT_FAILED;}
   g_ld97Init=GetMicrosecondCount();g_ld97Ready=false; //97
   OnNewBar();
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(gChA != NULL) { ObjectsDeleteAll(0, gChA.pf); delete gChA; gChA = NULL; }
   if(gChB != NULL) { ObjectsDeleteAll(0, gChB.pf); delete gChB; gChB = NULL; }
   if(gChC != NULL) { ObjectsDeleteAll(0, gChC.pf); delete gChC; gChC = NULL; }
   if(gChP!=NULL) {ObjectsDeleteAll(0,gChP.pf);delete gChP;gChP=NULL;}
   PanelDeleteAll();
   if(gOwnForeground41 && gSavedForeground41 && !ChartGetInteger(0,CHART_FOREGROUND)) ChartSetInteger(0,CHART_FOREGROUND,true);
   ChartRedraw();
  }

int OnCalculate(const int rates_total, const int prev_calculated, const datetime &time[], const double &open[],
                const double &high[], const double &low[], const double &close[], const long &tick_volume[],
                const long &volume[], const int &spread[])
  {
   datetime t0 = iTime(_Symbol, g_ctf, 0);
   datetime entryBar=iTime(_Symbol,InpEntryTF,0);
   if(prev_calculated==0) gHistoryReset=true;
   if(gHistoryReset || (entryBar>0 && entryBar!=gLastEntryBar) || (t0 != gLastBar && t0 > 0))
     {
      gLastBar = t0;gLastEntryBar=entryBar;
      OnNewBar();
     }
   if(gReady) A129_AlScanTick();
   return rates_total;
  }

void OnTimer()
  {
   OnNewBar();
   if(gReady) A129_AlScanTick();
   static datetime lastWidth=0,lastStats=0;datetime now=TimeLocal();
   if(now-lastWidth>=5) {lastWidth=now;WidthPass();}
   if(InpShowPanel && (lastStats==0 || now-lastStats>=10)) {lastStats=now;TotalStats();PanelStats();}
   PanelClocks();
  }
