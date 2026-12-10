#define TSMC_STRUCTURE342 14342 //342 required by the matching main runtime
//+------------------------------------------------------------------+
//| TrueSMC_Engine.mqh                                               |
//| Copyright © S4jj4D_Finance                                       |
//| ماژول ۱، ۲ و ۳ — سوینگ + ساختار ماژور (IDM) + POI (EX/MPL/ENG/DP) |
//| ترجمه مستقیم از Pine: TrueSMC_04_MTF v4.28 بخش‌های [2] [3] [5] [6] |
//| نسخه MT5: 3.18 (ماژول ۴: زنجیره آبشاری + ماژول ۶ مینور + ماژول ۷ ساب‌مینور + ماژول ۸ فلیپ زون) |
//| 3.18: موتور به ۷ فایل شکسته شد (Core / Swing / Minor / Struct / Poi / Mtf / Flip) — منطق بدون تغییر |
//| 3.17: فلیپ زون باید پیش از IDM باشد: IDM لگ (همان ساختار، یا ساختار ادامه‌دهنده برای فلیپ 3.15)     |
//|       بعد از کندل شکست فلیپ ساخته شد و فلیپ هنوز تاچ نشده → فلیپ حذف. طلا D1 20 Oct 2026 D2S مینور   |
//| 3.16: فلیپ زون ثابت روی نمودار (واکنش‌داده / تاچ‌شده و جایگزین‌شده / مانده با 3.15) هم با نواحی    |
//|       ساختار (EX/MPL/DP، هر سه ساختار) بررسی می‌شود: هم‌زمان + چسبیده (< ۱ پیپ) → فلیپ حذف، POI   |
//|       می‌ماند (قبلاً فقط فلیپ فعال). فهرست fxR.. با FixAdd. طلا M1 3 Nov 17:17: D2S زیر DP ماژور   |
//| 3.15: پایان ساختار (مینور/ساب‌مینور) با شکست ساختار مرجع هم‌جهت فلیپ → فلیپ ثابت روی نمودار می‌ماند |
//|       (قبلاً «پایان ساختار» حذفش می‌کرد). طلا M15 3 Nov: S2D 14:00 ساب‌مینور با BOS.i مینور 15:45     |
//| 3.14: لگ ماژور بدون IDM (فقط اکستریم) → پولبک مینور خلاف جهت می‌سازد؛ با ساخته شدن IDM ماژور همه   |
//|       مینورهای خلاف جهت همین لگ پاک (طلا M1 3 Nov 15:24–17:10)                                     |
//| 3.13: (۱) ObZone به حالت 2.88 برگشت؛ IFC با کندل داخلی فقط در Flip                                  |
//|       (۲) 2.43 محدود: ماشه نقدینگی همیشه COUNTER را پاک می‌کند (حفظ zHit فقط برای ماشه ناحیه)       |
//| 3.08/3.09: قانون 2.96 فلیپ حذف (کلید K_R296 = false در TrueSMC.mq5)                                 |
//| 2.89: ماژول ۸ — فلیپ زون (D2S نزولی قرمز / S2D صعودی آبی)، همه موتورها روی نمودار   |
//|       (ماژور، مینور، ساب‌مینور) بدون پسوند:                                          |
//|       ① فقط در لگ باز (IDM همان ساختار تاچ نشده): کندل i با Close سوینگی (پیوت کندلی  |
//|          با قانون مادر، بعد از مبدأ لگ) را می‌شکند که هنوز با Close شکسته نشده بود       |
//|       ② کندل i-1 (اگر درون کندل چپ است → کندل مادر) = فلیپ؛ همه قوانین اوردربلاک:     |
//|          ObJ (خروج با بدنه + FVG + تاچ‌نشده) و محدوده ObZone (IFC). کندل خروج = کندل   |
//|          جاری → موقت تا کندل بعد (مثل 2.85)                                          |
//|       ③ هر موتور در هر جهت فقط یک فلیپ فعال: فلیپ تازه جای فلیپ تاچ‌نشده قبلی را      |
//|          می‌گیرد؛ فلیپ تاچ‌شده با شکست بعدی ثابت روی نمودار می‌ماند                   |
//|       ④ تاچ (سایه) → باکس ثابت؛ واکنش = اکستریم تازه لگ بعد از تاچ → باکس می‌ماند    |
//|       ⑤ پایان لگ (تاچ IDM / Ch / پایان ساختار) با فلیپ تاچ‌نشده یا تاچ‌شده بی‌واکنش   |
//|          → حذف (تمرین: کم‌رنگ). بعد از تاچ IDM فلیپ تازه ساخته نمی‌شود (DP جایش)     |
//|       ⑥ فلیپ هم‌محدوده EX/DP همین ساختار یا فلیپ ساختار بالاتر رسم نمی‌شود           |
//|       طلا D1: S2D 9 Oct 2025 (مادر) | S2D 29 May 2025 (مادر) | D2S 6 Jun 2024 (IFC)   |
//| 2.90: فلیپ زون — (۱) کندل قبل از کندل BOS/CH (ماژور، مینور، ساب‌مینور) هم فلیپ می‌سازد  |
//|       (لگ تازه، IDM آن تاچ‌نشده)؛ سطح شکست ساختار در brkLv (Layer2 / MinorStart)       |
//|       (۲) فلیپ اصلی = مبدأ حرکت: حرکت = از آخرین پیوت مقابل (نزولی: سقف) تا کندل شکست؛ |
//|       بین همه کندل‌های شکست سوینگ این حرکت، کندل قبل از اولین شکست (مادرش) که اوردربلاک  |
//|       معتبر است فلیپ است — اگر مبدأ شکست سوینگ ریز و سوینگ ساختار بود، همان می‌ماند   |
//|       (۳) سوینگ شکسته‌شده می‌تواند قبل از مبدأ لگ هم باشد (هر سوینگ)                    |
//| 3.01: DP و اکستریم (EX/MPL) هر ساختار نمی‌توانند درون یک سوینگ باشند → فقط اکستریم می‌ماند:    |
//|       کاندید DP فقط وقتی معتبر است که بین کندل اکستریم و کندل DP (شامل خود DP) سوینگ مقابل         |
//|       ساخته شده باشد (نزولی: سقف سوینگ — ماژور: استخر کامل‌شده | مینور/ساب‌مینور: پیوت)          |
//| 3.00: اوردربلاک‌ها (EX / DP / D2S / S2D، هر سه ساختار) نباید به هم بچسبند یا همدیگر را تاچ کنند:   |
//|       فاصله عمودی دو باکس هم‌زمان کمتر از FGAP (= ۱ پیپ = 10 پوینت) → «چسبیده»                      |
//|       فلیپ + ناحیه ساختار → فلیپ حذف (اولویت ساختار) | فلیپ + فلیپ (هر موتور، هر جهت) → قدیمی‌تر    |
//|       حذف (کندل فلیپ جدیدتر می‌ماند؛ هم‌کندل → ساختار بالاتر). جایگزین شرط ۵۰٪ نسخه 2.91           |
//|       طلا M15 26 Oct 08:45 / 09:00: دو D2S چسبیده → فقط جدیدتر                                     |
//| 2.99: لگ مرجع بدون IDM — برخورد به اکستریم (EX/MPL) آن لگ ماشه هم‌جهت مینور/ساب‌مینور است:     |
//|       (۱) TSnap.zA: ناحیه لگ باز بدون IDM (فاز A) برای موتور فرزند همان تایم‌فریم دیده می‌شود     |
//|       (۲) شروع از NONE بدون تأیید سقف/کف مرجع وقتی لگ مرجع IDM ندارد (ماشه ناحیه/نقدینگی →      |
//|       شکست نزدیک‌ترین سوینگ = Ch.i PRO). طلا M15 26 Oct 2026: ریزش یکسره 4034→3976 بدون IDM؛    |
//|       برخورد به EX ماژور 05:45 → Ch.i نزولی 4008 و ساب‌مینور هم‌جهت (قبلاً هیچ مینوری رسم نمی‌شد) |
//| 2.98: فلیپ زون (مینور/ساب‌مینور) — سوینگ سه‌کندلی با کندل راست بیرونی: کف b، کندل راست سقف b را  |
//|       گرفت (اول بالا) و فقط با سایه زیر کف b رفت ولی زیرش Close نداد → b سوینگ است؛ کندل بعدی که   |
//|       زیر کف b Close دهد = شکست، کندل راست = فلیپ (صعودی قرینه). FlipPiv = Piv یا همین حالت        |
//|       طلا M15 3 Nov: کف 09:15، کندل 09:30 (سقف 09:15 را زد، Close نداد)، 09:45 Close زیر → D2S 09:30  |
//| 2.97: فلیپ زون — سوینگ شکسته‌شده باید در همان لگ باشد (کندل سوینگ > مبدأ لگ)؛ فقط سقف/کف ساختار   |
//|       (BOS/CH، هر سه ساختار) می‌تواند خیلی قبل‌تر باشد — برگشت 2.90 (۳). قانون مبدأ حرکت (شکست      |
//|       دو سوینگ پی‌درپی، 2.90 ۲) برای سوینگ‌ها برقرار است. طلا M15 3 Nov 10:45: D2S کندل 10:30 از    |
//|       شکست کف دیروز 3898.64 (قبل از مبدأ لگ ساب‌مینور) → اشتباه                                    |
//| 2.96: (حذف در 3.09) فلیپ زون — حرکتی که از پولبک به داخل فلیپ قبلی همین لگ شروع شده واکنش همان فلیپ |
//| 2.95: فلیپ زون بدون شرط FVG: به محض Close کندل شکست آن‌سوی کندل فلیپ (خروج با بدنه) فلیپ قطعی   |
//|       است؛ برگشت کندل بعد به آن = تاچ (ورود معامله) نه رد اوردربلاک. EX / DP همچنان با FVG     |
//|       ObJ(..., fvgReq=false): خروج با بدنه + تاچ‌نشده تا کندل جاری | محدوده همان ObZone (IFC)  |
//| 2.94: عیب‌یابی یکپارچه: dgA > 0 → از آن زمان همه لاگ‌ها (st.debug) + خطوط DIAG هر موتور نمودار |
//| 2.93: (۱) اکستریم لگ بدون IDM که قیمت به آن رسید و واکنش داد ثابت و «تاچ‌شده» می‌ماند در  |
//|       همه ساختارها (2.71 فقط مینور/ساب‌مینور بود؛ ماژور با 2.44 جایگزین/حذف می‌کرد)       |
//|       (۲) عیب‌یابی بازه زمانی (st.dgA..dgB): هر کندل وضعیت کامل هر موتور نمودار            |
//| 2.92: IDM.i / IDM.ii شروع لگ (MinLegIdm): سوینگ استخر جدیدتر (2.59) فقط وقتی جای نتیجه   |
//|       بازپخش 2.26 را می‌گیرد که هم‌عمق یا عمیق‌تر باشد — سقف ریز داخل ریزش IDM نمی‌شود    |
//| 2.91: فلیپ زون — (۱) ماژور: فقط سوینگ کامل‌شده با Close (استخر ۱.۵ / خام، زمان کامل شدن  |
//|       قبل از کندل شکست) — پیوت سایه‌ای کامل‌نشده فلیپ نمی‌سازد (طلا M1 3 Nov 09:26)       |
//|       (۲) نواحی ساختار (EX / MPL / DP؛ ماژور، مینور، ساب‌مینور) اولویت دارند              |
//| 2.71–2.88: مینور/ساب‌مینور، ماشه HTF، ENG، اوردربلاک FVG، IFC (ObZone) — جزئیات در اسناد پروژه |
//| 2.70: ساب‌مینور (.ii) = همین موتور با isMin=true و srcP = موتور مینور    |
//| 2.10–2.64: ساختار مینور (isMin) — جزئیات در اسناد پروژه 06/07          |
//+------------------------------------------------------------------+

#define NA_D  EMPTY_VALUE
#define NA_I  -1
#define POOL_MAX 300
#ifndef K_R296
#define K_R296 false                     // 3.09 قانون 2.96 فلیپ حذف شد
#endif

bool IsNa(const double v) { return v == EMPTY_VALUE; }

//--- [0] تنظیمات رسم (از ورودی‌های اندیکاتور پر می‌شود)
struct TsmcStyle
  {
   bool   showMaj;
   bool   showIDM;
   string txtBOS;
   string txtCH;
   string txtGrab;
   string txtIDM;
   color  majCol;
   color  confCol;
   color  circCol;
   color  curvCol;
   int    fontSize;
   bool   debug;
   //--- ماژول ۳ (POI)
   bool   showEX;
   color  exCol;
   color  mplCol;
   color  poiTxt;
   double wickR;
   bool   keepDel;
   color  delCol;
   string txtENG;
   color  engFade;
   //--- ماژول ۴ (MTF)
   color  htfCol;
   color  htfBg;
   //--- 2.10 ماژول ۶ (مینور): سبک خطوط و متن‌ها
   ENUM_LINE_STYLE solid;     // خط BOS/CH/IDM/ENG (ماژور: توپر | مینور: خط‌چین)
   ENUM_LINE_STYLE grabSty;   // خط گرب (ماژور: خط‌چین | مینور: نقطه‌چین)
   color  chCol;              // رنگ CH (مینور: آبی)
   bool   showCirc;           // دایره سقف/کف تأییدشده
   bool   showCurve;          // منحنی سویپ/انتقال
   string txtEX;              // EX یا EX.i
   string txtDP;              // DP یا DP.i  (MPL همیشه MPL)
   string tag;                // پیشوند لاگ
   //--- 2.89 ماژول ۸ (فلیپ زون) — همه سطوح یکسان، بدون پسوند
   bool   showFlip;
   color  fD2S;               // باکس D2S (نزولی، قرمز)
   color  fS2D;               // باکس S2D (صعودی، آبی)
   //--- 2.93 عیب‌یابی بازه زمانی (0 = خاموش)
   datetime dgA;
   datetime dgB;
  };

#include "Tsmc_Inside71.mqh" //71 normalized candles shared by engine/scenarios/SCOB
#include "Tsmc_PoiConflictCore.mqh"
#include "Tsmc_DpGap19.mqh"
#include "Tsmc_IdmEqual36.mqh"
#include "Tsmc_SourcePolicy81.mqh"

//--- [0.3] خروجی هر کندل یک تایم‌فریم برای تایم‌فریم پایین‌تر (مثل خروجی f_htf در Pine)
//--- 14.22 ماشه ناحیه فلیپ تایم‌فریم بالا (قانون سند ۷۷): لمس فلیپ D2S/S2D HTF = ماشه مثل EX/DP
bool g_FlipTrig = true;
bool g_FlipNeedBrk = false, g_FlipTrigMin = true;  //59 full-close swing completion is sufficient source formation; entry confirmation still mandatory
bool g_SwDirChk = true;     // 14.248 قانون جهت سوینگ‌ها: ماشه (نقدینگی/POI/فلیپ) وقتی سوینگ‌ها از قبل در همان جهت چاک‌اند (LH+LL یا HH+HL) چاک نمی‌سازد
bool g_TrgLog = false;   // 14.81 لاگ تغییر وضعیت ماشه موتور ماژور ورود (nearSw)

struct TSnap
  {
   datetime          cut9; // source lifecycle AS OF this snapshot
   int               trend;
   double            hH;   bool hHOn;   // سقف ساختار نزولی (سطح CH)
   double            hL;   bool hLOn;   // کف ساختار صعودی (سطح CH)
   double            idm;               // IDM زنده لگ باز
   double            idmD;              // IDM تاچ‌شده (تا اولین Close آن‌سو)
   bool              eOn;  double e;
   bool              zOn;  double zT,zB; int zTy;
   bool              dOn;  double dT,dB;
   bool              zLive358,dLive358; int zBorn358,dBorn358; // valid touched POI, LOCAL child only
   double            c;                 // Close کندل
   datetime          tm;                // زمان باز شدن کندل
   datetime          tClose;            // زمان بسته شدن کندل
   bool              arm;               // 2.74 (مینور/ساب‌مینور) ماشه PRO فعال → منبع ماشه HTF نیست
   bool              zA;                // 2.99 اکستریم لگ باز بدون IDM (فاز A) — فقط برای موتور فرزند همان تایم‌فریم
   bool              fOn0, fOn1;        // 14.22 فلیپ فعال/همین کندل تاچ‌شده: 0 = D2S (عرضه، فروش) | 1 = S2D (تقاضا، خرید)
   double            fT0, fB0, fT1, fB1;
  };

//--- [0.1.1] 2.46 وضعیت ماشه (برای ماشه دوم از مینور HTF)
struct TTrg
  {
   int               tDir,tB,tArmT_i; double tLvl,tFar,tNear; string tKind; datetime tArmT;
   double            tX; int tXB,tX0B; bool tFull; double usedZ,usedD,tRef; datetime tRefT; double usedL,usedX; double usedF;
   bool proof9; int ownerTF9; datetime sourceCut9,touch9; // arm receipt survives alternate save/restore
   int               kP,kS; bool primSeen,prevPrimSeen,justSw; datetime prevHTm; double tChL;
  };

//--- [0.2] باکس (مستطیل + متن وسط)
struct TBox
  {
   string            r;
   string            t;
   int               b1;
   int               b2;
   double            top;
   double            bot;
  };

//--- [0.1] استخر سوینگ (قیمت + کندل + پایه) — حداکثر ۳۰۰ مورد مثل Pine
class CPool
  {
public:
   double            p[];
   int               b[];
   double            z[];
   int               c[];                // 2.91 کندل کامل شدن سوینگ (زمان ورود به استخر)

/*DP68_BEGIN*/
   int left68[]; double leftPrice68[]; // native LEFT leg origin; aligned with p/b/z/c
/*DP68_END*/
   long              ver;                // 2.50 نسخه (هر تغییر +۱) برای کش
                     CPool() { ver=0; }
   int               Size() const { return ArraySize(b); }
   void              Clear() { ArrayResize(p,0); ArrayResize(b,0); ArrayResize(z,0); ArrayResize(c,0);
/*DP68_BEGIN*/
ArrayResize(left68,0);ArrayResize(leftPrice68,0);
/*DP68_END*/
 ver++; }
   void              Push(const double price,const int bar,const int done)
     {
      ver++;
      int n=ArraySize(b);
      ArrayResize(p,n+1); ArrayResize(b,n+1); ArrayResize(c,n+1);
      p[n]=price; b[n]=bar; c[n]=done;
/*DP68_BEGIN*/
      ArrayResize(left68,n+1);ArrayResize(leftPrice68,n+1);left68[n]=NA_I;leftPrice68[n]=NA_D;
/*DP68_END*/

      if(n+1>POOL_MAX) { ArrayRemove(p,0,1); ArrayRemove(b,0,1); ArrayRemove(c,0,1);
/*DP68_BEGIN*/
ArrayRemove(left68,0,1);ArrayRemove(leftPrice68,0,1);
/*DP68_END*/
 }
     }

/*DP68_BEGIN*/
   void Span68(const int left,const double price)
     {int n=Size()-1;if(n<0 || n>=ArraySize(left68) || n>=ArraySize(leftPrice68) || left<0 || left>b[n] || IsNa(price)) return;left68[n]=left;leftPrice68[n]=price;}
/*DP68_END*/
   void              PushZ(const double v)
     {
      int n=ArraySize(z);
      ArrayResize(z,n+1); z[n]=v;
      if(n+1>POOL_MAX) ArrayRemove(z,0,1);
     }
  };

//+------------------------------------------------------------------+
//| [1] موتور                                                        |
//+------------------------------------------------------------------+
bool g_idmLast   = true;    //374 retained internal flag; latest-eligible chronology is mandatory
bool g_dpPre     = true;    // 14.21 ForbSw1: دامنه سوینگ فقط تا پایه پیش از آن (نه تا کف بعد از آن)
bool g_idmReact  = true;    //374 reaction-specific eligibility exemption only; latest ranking
bool g_idmRule   = true;    // 14.18 IDM.i/ii: سقف (لگ نزولی) فقط اگر کف بعد از آن پایین‌تر از کف قبل از آن باشد (قرینه برای صعودی)

/*DP69_BEGIN*/
struct TDpLeg69
  {int origin,pivot,seen;double base,peak;bool high,primary;
   int nativeLeft72,fullClose72;double nativeBase72;bool superseded72;};
/*DP69_END*/
class CTsmcEngine
  {
public:
   //--- داده (ترتیب زمانی: اندیس 0 = قدیمی‌ترین)
   datetime          T[];
   double            O[],H[],L[],C[];
   int               cur;                // bar_index کندل در حال پردازش
   string            pfx;                // پیشوند نام اشیاء
   bool              draw;               // false = موتور محاسباتی (HTF)
   bool              flipOnly;           // 14.22 موتور HTF بدون رسم ولی با محاسبه فلیپ (برای ماشه)
   TsmcStyle         st;
   long              objN;
   double            atrV;
   double            trSum; int trCnt; double atrRma;

   //--- [2.1] کندل مرجع (لایه ۱)
   double            rHi,rLo; int rBar;
   int               obLeft354[];       // causal previous non-inside candle; reset with history
   //--- [2.2] ساختار مینور
   double            hiLvl; int hiBar; bool hiBroken;
   double            loLvl; int loBar; bool loBroken;
   int               trend;
   //--- [2.3] گرب‌های مینور
   bool              hgPend; double hgLvl; int hgBar;
   bool              lgPend; double lgLvl; int lgBar;
   //--- [2.3.1] سوینگ‌های معلق (لایه ۱.۵)

/*DP68_BEGIN*/
   int pSHstart68,pSLstart68,pSHbaseBar68,pSLbaseBar68,rwSHstart68,rwSLstart68; // observer provenance ONLY
/*DP68_END*/
   bool              pSH; double pSHtop; int pSHbar; double pSHbase; bool pSHext; double pSHorig; int lastSHt;
   bool              pSL; double pSLbot; int pSLbar; double pSLbase; bool pSLext; double pSLorig; int lastSLt;
   bool              pSHout,pSLout,rwSHout,rwSLout;   // 2.19 سوینگ با کندل پوشاننده (هر دو سمت مرجع را شکسته)
   //--- [2.4] استخرها

/*DP69_BEGIN*/
/*PERF74_DP_DECL_BEGIN*/
   int dpOwn74[],dpNextMap74[];
   int dpCacheCur74,dpCacheId74,dpCacheFrom74,dpCacheLeft74,dpCacheRight74,dpCacheSize74;
   long dpCacheVer74;bool dpCacheBear74,dpFast74;
   void DpReset74();
   int DpNext74(const int slot);
   bool DpPrepare74(const int idB,const bool bear);
   bool DpSwingOverlapSlow74(const int source,const int idB,const bool dpBear,int &left,int &right);
   int dpFamL87[],dpFamR87[]; //87 widest COMPLETED native receipt of the owner pivot; observer cache only
   bool DpFamilyOk87(const int k,const bool bear);
   void DpFamily87(const int own,const bool bear,int &a,int &b);
   //94 Swing DIRECTLY touched by the IDM retracement: its whole native swing joins the IDM swing interval
   // for the72/87 DP ownership test (strict excluded, last resort only). Observer cache, all3 layers.
   int dpTouchL94,dpTouchPiv94,dpTouchCur94,dpTouchIdB94;long dpTouchVer94;double dpTouchIdm94;bool dpTouchBear94,dpTouchOn94;
   void DpTouchScan94(const int idB,const double idm,const bool bear);
/*PERF74_DP_DECL_END*/
/*PERF78_OPEN_DECL_BEGIN*/
/*PERF79_DECL_BEGIN*/
   int motherCandidate79[],motherValid79;
   bool dpSorted79;
   void MotherInvalidate79(const int from);
   bool InOneCandleScan79(int sb,double p,bool isHigh,int toB);
/*PERF79_DECL_END*/
   int dpOpen78[],dpOpenCount78;
   bool dpOpenReady78;
   void DpSwingCloseSlow78(const int i);
   bool InOneCandleSlow78(int sb,double p,bool isHigh,int toB);
/*PERF78_OPEN_DECL_END*/
   TDpLeg69 dpLeg69[];long dpLegVer69,dcLegV69; // formed native legs, causal snapshots ONLY
/*DP69_END*/
   CPool             sh,sl;              // لایه ۱.۵
   bool              rwSH; double rwSHtop; int rwSHbar; double rwSHbase;
   bool              rwSL; double rwSLbot; int rwSLbar; double rwSLbase;
   CPool             rsh,rsl;            // خام
   //--- [2.5] ساختار ماژور
   int               mTrend;
   double            mH; int mHBar; bool mHOn;
   double            mL; int mLBar; bool mLOn;
   double            exLvl; int exBar;
   double            idLvl; int idBar; string idLine,idLbl; int idMode;
   int               aBar; double aLvl;
   int               circHiBar,circLoBar; string circHiLbl,circLoLbl;
   string            idDoneLine,idDoneLbl; int idDoneBar; double idDoneLvl; bool idSwept;
   //132 DRAWING-ONLY anchor of the live touched IDM (idDoneLvl): last bar that reached the level.
   // Used to draw each later genuine wick sweep (beyond + close back) as its OWN segment; never read by SCOB/entry/risk.
   double idRsLv134; int idRsSrc134,idRsB134; string idRsLine134,idRsLbl134;
   //132 ALERT-ONLY latch of the last leg-confirming IDM touch (evIdmT is a per-Step flag and is lost when
   // several bars are stepped between two alert scans). Never read by structure/SCOB/entry/risk.
   int               idmTouchSrc132; datetime idmTouchAt132;
   void              IdmResweep134(const int i,const int dir0,const double lv0,const int src0);
   double            gHP; int gHPBar; double gLP; int gLPBar;
   int               ncSLb,ncSHb;        // 2.05 اولین سوینگ ۱.۵ کامل‌نشده در لگ (کف / سقف)
   //--- [2.6] گرب‌های ماژور
   bool              mhPend; double mhLvl; int mhBar; string mhLine,mhLbl; int mhLineB1; bool mhOpen;
   bool              mlPend; double mlLvl; int mlBar; string mlLine,mlLbl; int mlLineB1; bool mlOpen;
   string            mhSegL[],mhSegT[]; int mhSegB[]; double mhSegY[];
   string            mlSegL[],mlSegT[]; int mlSegB[]; double mlSegY[];
   //--- 13.41 خط سطح فقط تا اولین تاچ: کندل اولین تاچ سطح فعال سقف/کف (بدون گرب/کلوز) + نام خط + سطح
   int               mhTB,mlTB; string mhTL,mlTL; double mhTLv,mlTLv;
   //--- [2.7] رویدادها
   bool              evBullBOS,evBullCH,evBearBOS,evBearCH,evIDM;
   bool              evIdmT;             // 2.79 تاچ IDM لگ (تأیید سقف/کف) در همین کندل — بدون سویپ
   bool              rst;                // 2.79 (مینور) ساختار در همین کندل از نو شروع شد → ساب‌مینور تمام
   double            brkLv;              // 2.90 سطح سقف/کف ساختار که همین کندل شکست (BOS/CH/Ch.i) — فلیپ
   bool              bullBreak,bearBreak;
   double            rSLp,rSHp; int rSLb,rSHb;
   //--- [8.5] وضعیت ناحیه، ENG و DP (ماژول ۳)
   TBox              zBox; int zBorn; bool zOn,zSrch,zNoEx; int zDir,zXB; bool zTch; double zTop,zBot; int zZB,zB0,zTyp; double zLimP;
   string            eLine,eLbl; int eLineB1; bool eOn,eTch; double eLvl; int eBar;
   TBox              dBox; bool dOn,dTch; double dTop,dBot; int dX,dBorn; bool dStr; int ePoolN; long ePoolVerA120,ePoolVerB120; int ePoolDir120; bool dScan;
   // I19 derived DP-only failure identities, scoped to one structural POI leg. Never financial state.
   int               dGapOrigin19,dGapDir19; double dGapTop19[],dGapBot19[];
   int               zLogK;
   bool              zFix;               // 2.71 اکستریم لگ بدون IDM تاچ شد → ثابت (بدون جستجوی دوباره)
   bool              zProv; int zProvJ;  // 2.85 اکستریم موقت: کندل خروج = کندل جاری (FVG هنوز نامعلوم)
   bool              fpProv;             // 2.85 خروجی FindPOI: ① موقت پذیرفته شد
   int               dgK;                // 2.49 لاگ دلیل رد نزدیک‌ترین OB برای DP
   bool              dpExChk;            // 3.01 DP با اکستریم در یک سوینگ نباشد (فقط وقتی اکستریم داریم)
   //--- 2.50 کش FindDP
   bool              dcOk,dcBe; int dcX,dcIB,dcSA,dcSR; double dcI; long dcVA,dcVR;
   double            dcFt[],dcFb[]; int dcLB[]; double dcLT[],dcLD[],dcLP[];
   double            dcPa,dcZa,dcPr,dcZr; int dcSa,dcSr;
   int               zTB,dTB,eTB;        // 2.19 کندل تاچ ناحیه / DP / ENG
   //24 Derived visual history only. Never grants an active POI/trigger/trade receipt.
   string            histPending24[],histDone24[];
   void              HistoryAdd24(const string name);
   void              HistoryStep24();
   void              HistoryKeep32(const string name);
   void              HistoryCapture32();
   void              HistoryPurge32(const bool hard34=false);
   bool              HistoryKept24(const string name);
   void              HistoryForget94(const string name); //94 relocated IDM only: drop its drawing from retained history
   void              IdmRelocDel94(string &ln,string &lb);
   //24 Active-source touch cache. A refind rescans causal OHLC; no zTch reset can revive ENG.
   int               egSrc24,egDir24,egChecked24,egTB24;
   double            egTop24,egBot24;
   bool              egExited24;
   //29 MPL formation receipts, derived per engine/ALL3. Freeze the FIRST finalized
   // near edge and its defining wick: refinds/IDM changes cannot revive a consumed source.
   int               egMplSrc29[],egMplDir29[],egMplForm29[],egMplSeen29[];
   double            egMplEdge29[];
   bool              EngSourceTouched24(const int i);
   bool              EngRetire24(const int at);

   //--- [11] 2.89 ماژول ۸ — فلیپ زون (اندیس 0 = D2S نزولی | 1 = S2D صعودی)
   TBox              fBx[2];
   string            fHistR31[],fHistT31[]; //31 DRAWING ONLY; never a live/fixed POI source
   void              FlipArchive31(const int d);
   bool              fSB[2];             // 14.129 فلیپ با شکست ساختار (BOS/ChoCh) ساخته شده (نه شکست سوینگ ساده)
   // I17 IDM-only receipts; native Layer1/CH/POI detectors and account persistence stay unchanged.
   int               idmBorn17,idmOrg17,idmDir17,idmSeedCap17;
   bool              idmPend17[2]; double idmPrice17[2],idmNeed17[2],idmOrig17[2];
   int               idmPB17[2],idmLast17[2];
   CPool             idmRawH17,idmRawL17,idmFullH17,idmFullL17;
   void              IdmMajorReceipts17(const int i);
   void              IdmInitial17(const int i,double &p,int &b);
   void              IdmBegin17(const int i);
   void              IdmUpdate17(const int i);
   bool              noFlipTrade;        // 14.129 فلیپ‌های این موتور ماشه/ترید نمی‌شوند (ساب‌مینور تایم‌فریم ورود)
   int               fSt[2];             // 0 ندارد | 1 فعال تاچ‌نشده | 2 تاچ‌شده، منتظر واکنش (اکستریم تازه لگ)
   int               fK[2],fBrk[2],fOrg[2],fTB[2];   // کندل فلیپ | کندل شکست | مبدأ لگ | کندل تاچ
   double            fT[2],fB[2],fExL[2];            // سقف / کف باکس | اکستریم لگ لحظه تاچ
   bool              fPrv[2];            // موقت: کندل بعد از خروج هنوز نیامده (FVG نامعلوم، مثل 2.85)
   int               fLK[2],fLOrg[2];    // 2.96 آخرین فلیپ همین لگ (فعال یا واکنش‌داده و ثابت) — کندل | مبدأ لگ
   double            fLT[2],fLB[2];      // 2.96 سقف / کف باکس آن
   // 377-F1: analytical identity only; independent per engine/layer and native leg.
   int               flipOneOrg377[2],flipOneK377[2],fxOrg377[];
   //57 FLIP-only strict-close receipts; native swing/IDM/CH pools remain unchanged.
   CPool             flipH57,flipL57; //58 FULL close receipts, same rolling-frontier algorithm as major IDM
   bool              flipPend58[2];
   double            flipPrice58[2],flipNeed58[2],flipOrig58[2];
   int               flipPB58[2],flipLast58[2];
   int               FlipCompleted58(const int d,const int candle,const int at);
   int               flipOneSwing57[2],flipRetired57[];
   void              FlipReceipts57(const int i);
   void              FlipSync60(const int i);
   int               flipCtxDir60,flipCtxOrg60,flipCtxBreak60,flipAt60;
   double            flipRefHi60,flipRefLo60;
   bool              FlipClosePivot57(const int candle,const bool high,const int at);
   int               FlipSwing57(const int d,const int origin,const int at);
   CTsmcEngine      *FlipRoot57(const int d,const int origin);
   bool              FlipSameLeg57(CTsmcEngine *other,const int d,const int otherOrigin);
   void              FlipMarkRetired57(const int candle,const int d);
   bool              FlipIsRetired57(const datetime born,const int d);
   void              FlipLegResolve57();
   string            fxR[],fxT[]; int fxK[],fxE[]; double fxTp[],fxBt[];   // 3.16 فلیپ‌های ثابت روی نمودار (کندل، لبه راست، سقف، کف)
   int               fxBk[],fxD[]; bool fxU[]; CTsmcEngine *fxM[];        // 3.17 کندل شکست | جهت | تاچ‌نشده | ساختار ادامه‌دهنده (3.15)
   void              FixAdd(const int d,const bool un,CTsmcEngine *M);   // 3.16 / 3.17
   void              FixDel(const int x);                                // 3.17
   void              FlipClr(const bool keepHistory32=false);
   void              PoiPublish342(const int i); //342 publicwrapper, currentbaronly
   void              ScobRetireFlip365(const int d); //365 bounded SC-confirmation cleanup using existing hard-drop
   void              FlipChk();          // 2.91 بعد از هر سه موتور نمودار: فلیپ روی ناحیه ساختار → حذف
   bool              flipOriginPend64;double flipOriginNeed64;
   void              FlipOrigin64(const int i);
   bool              PoiGapClear64(const double top,const double bot);
   //132 ENG-only view of THIS layer's EX/MPL: an MPL whose near edge was moved one point beyond the traded frontier
   // is reported with its contact-inclusive (v131) edge, so ENG eligibility/separation is EXACTLY as in v131.
   bool              ZoneLegacy132(double &top,double &bot);
   void              PoiGapRefresh64(const int i);
   CTsmcEngine      *gapPeer64[3]; //64 separation-only; do not change hidden FLIP arbitration
   bool              gapCaptured64,gapOn64[3];double gapTop64[3],gapBot64[3];
   void              PoiGapCapture64();
   CTsmcEngine      *fPeer[3];           // 2.91 موتورهای نمودار (ماژور، مینور، ساب‌مینور)
   //--- [9] ماژول ۴ — ارتباط تایم‌فریم‌ها
   ENUM_TIMEFRAMES   tf;
   string            tfNm;
   double            rxTop358[2],rxBot358[2],rxExt358[2]; int rxBorn358[2],rxDir358[2]; // local EX/MPL, DP receipts
   TSnap             snap[];             // خروجی هر کندل (برای تایم‌فریم پایین‌تر)
   CTsmcEngine      *srcP;               // تایم‌فریم اصلی (دو پله بالاتر)
   CTsmcEngine      *srcS;               // جایگزین (یک پله بالاتر)
   CTsmcEngine      *srcPm,*srcSm;       // 2.46 موتور مینور (مخفی) همان تایم‌فریم‌های بالاتر
   TTrg              trB;                // 2.46 وضعیت ماشه دوم (مینور HTF)
   CTsmcEngine      *srcPs,*srcSs;       // 2.70 موتور ساب‌مینور (مخفی) تایم‌فریم‌های بالاتر
   TTrg              trC;                // 2.70 وضعیت ماشه سوم (ساب‌مینور HTF)
   CTsmcEngine      *child;              // 2.70 موتور یک پله پایین‌تر (مینور → ساب‌مینور)
   long              ckP[],ckC[];        // 2.70 نقطه بررسی: شماره اشیاء والد بعد از کندل ↔ فرزند قبل از کندل
   void              OnParentPurge(const long fromN);   // 2.70
   string            trgSfx;             // 2.46 پسوند برچسب ماشه ("" یا ".i")
   bool              trgAny;             // 2.47 CH ماژور از هر ماشه در همین کندل
   datetime scobBreak11; // last native BOS/CH on THIS layer; derived structural state, never account state
   datetime tradeCut9; // derived per-timeframe major-trigger reset boundary, NOT financial state
   bool tProof9,trgProof9; int tOwnerTF9; datetime tSourceCut9,tTouch9,trgSourceCut9,trgTouch9;
   string trgKind9; double trgLevel9;
   int               trgOwnerLayer6; datetime trgOwnerClose6; // CH6 derived event receipt, NOT trade/account state
   CTsmcEngine      *mtfOwner6,*trgOwner6; // exact selected native HTF owner; never persisted
   int               rpA,rpX,rpB; double rpP; // 2.47 کش بازپخش سطح Ch.i (tX0B,tXB → نتیجه)
   int               kP,kS;              // اندیس کندل بسته‌شده منبع
   bool              primSeen,prevPrimSeen,justSw;
   datetime          prevHTm;
   double            idDP; bool idDead;
   //--- وضعیت ماشه
   int               tDir,tB,tArmT_i; double tLvl,tFar,tNear; string tKind; datetime tArmT;
   double            tX; int tXB; int tX0B; bool tFull; double usedZ,usedD,tRef; datetime tRefT; double usedL,usedX; double usedF;
   // 2.01 tFull = CH فقط با سوینگ کامل (برخورد دوم) | tX0B = کندل اکستریم برخورد اول
   //--- عیب‌یابی
   double            dbgPrevId;
   //--- [10] 2.10 ماژول ۶ — مینور
   bool              isMin;              // true = موتور ساختار مینور (srcP = موتور ماژور همین تایم‌فریم)
   bool              nearSw;             // 14.80 موتور ماژور تایم‌فریم ورود: بعد از برخورد به ناحیه/نقدینگی HTF، شکست نزدیک‌ترین سوینگ بعد از اکستریم = چاک ماژور (مثل قاعده مینور)
   long              cntN;               // شماره آخرین شیء قبل از شروع مینور خلاف جهت (‎-1 = ندارد)
   bool              cxOn;               // 2.41 مینور خلاف جهتِ تمام‌شده منتظر جابه‌جایی IDM ماژور
   long              cxFrom,cxTo;        // 2.41 بازه شماره اشیاء آن (fromN < n ≤ toN) | 2.64 toN=-1 → تا آخر
   int               cxIdB;              // 2.41 کندل IDM ماژور در لحظه پایان مینور خلاف جهت
   int               cntIdB;             // 2.83 کندل IDM مرجع در لحظه شروع COUNTER
   double            prvIdL; int prvIdB; // 2.86 IDM قبلی لگ (برگشت وقتی IDM تک‌کندلی تاچ شد)
   bool              rxLeg;              // 14.249 این لگ مینور/ساب‌مینور با Ch.i/Ch.ii از ماشه (واکنش به ناحیه/نقدینگی) شروع شده
   CTsmcEngine      *rxOwner89; int rxKind89; double rxTop89,rxBot89; //89 exact POI (owner, 0=EX/MPL 1=DP, edges) that triggered this reactive leg; never persisted
   bool              zHit;               // 2.42 در این لگ ماژور ماشه PRO (برخورد به ناحیه/نقدینگی ماژور) رخ داده
   bool              trgCH;              // 2.12 Ch.i این کندل از ماشه ناحیه/نقدینگی ماژور آمد
   bool              histReset34;        //34 drawing-only hard reset from confirmed MAJOR HTF POI CH; propagated to children
   bool              trgMaj;             // 2.14 (ماژور) CH این کندل از ماشه HTF = نقطه شروع ساختار
   int               chFloorB;           // 14.242 (ماژور) کندل مبدأ سطح آخرین CH ماشه‌دار؛ هر سطح/ناحیه مینور و ساب‌مینور قبل از آن بی‌اعتبار است (NA_I = ندارد)
   int               RootFloor();        // 14.242 کف اعتبار این موتور (از ماژور ریشه)
   int               lbUpB,lbDnB;        // 14.252 کندل آخرین شکست صعودی / نزولی (BOS یا CH) خودِ همین موتور؛ با Terminate/Seed پاک نمی‌شود (NA_I = ندارد)
   string            brkL,brkT;          // 2.12 خط و متن شکست همین کندل (از پاک‌سازی COUNTER مستثنا)
   int               trgFrom;            // 2.25 کندل اکستریم گرب ماشه مینور (سقف/کف ساختار تازه از آن)
   bool              bosG;               // 2.29 هدف BOS ماژور گرب شده
   bool              majBrk;             // 2.30 (مینور) شکست ماژور در همین کندل
   double            tChL;               // 2.31 آخرین سطح Ch.i ماشه (لاگ)
   double            pmH,pmL,pmhL,pmlL;  // 2.30 (ماژور) سطوح قبل از شکست همین کندل
   bool              dupOk;              // 2.16 اجازه رسم روی سطح ماژور
   bool              SameMaj(const double y);
   bool              StructLv(CTsmcEngine *M,const double y);   // 2.70
   bool              SameMajBox(const double t,const double b);
   bool              NearMaj(const double y);

                     CTsmcEngine() { pfx="TSMC_"; draw=true; flipOnly=false; objN=0; tf=PERIOD_CURRENT; tfNm=""; srcP=NULL; srcS=NULL; srcPm=NULL; srcSm=NULL; srcPs=NULL; srcSs=NULL; child=NULL; trgSfx=""; trgAny=false; rpA=NA_I; rpX=NA_I; rpB=NA_I; rpP=NA_D; isMin=false; noFlipTrade=false; fSB[0]=false; fSB[1]=false; nearSw=false; fPeer[0]=NULL; fPeer[1]=NULL; fPeer[2]=NULL; Reset(); }
   datetime          priorityRetired48; // local receipt fence; NOT an all-layer BOS/CH
   long              priorityFloor48; // first object of current seeded structure; derived/chart only
   long              priorityStepFloor86; // chart-only pre-Step object fence; never a source/trade lifetime
   void              Reset();
   int               tradeOrigin357[]; //357 0 unknown,1 CH,2 BOS; closed-bar provenance only
   int               TradeOrigin357(const int b);
   void              TradeOriginCommit357(const int i);
   void              Step(const int i);   // پردازش یک کندل بسته‌شده
   datetime          CloseTime(const int i) { return T[i]+PeriodSeconds(tf); }
   //50 Narrow public bridge; keep general Terminate protected.
   void              RetireDuplicate48() { Terminate("48 same-TF shared-source higher-priority structure"); ClearSourceArms82(); } //84 clear protected parked state through existing public bridge
   // I20_FIX1: shared DP-failure query used by SCOB and the entry registry.
   bool              DpGapBlocked19(const double top,const double bot);

protected:
   //--- [3] توابع کمکی
   string            NewName() { objN++; return pfx+IntegerToString(objN); }
/*DRAW75_DECL_BEGIN*/
   int drawWarn75;
   void DrawFault75(const string site,const string why,const int b1,const int b2,const int error);
   bool DrawCheck75(const string site,const int b1,const int b2,const double y1,const double y2);
/*DRAW75_DECL_END*/
   string            Level(int b1,int b2,double y,ENUM_LINE_STYLE s,color c);
   string            Text(int b1,int b2,double y,string t,bool isHigh,color c);
   string            Circle(int b,double y);
   void              Curve(int b1,double y1,int b2,double y2,bool isUp);
   void              IdmLive(string &ln,string &lb,int b,double y,bool isHigh);
   void              SetX2(const string ln,int b2,double y) { ObjectMove(0,ln,1,T[b2],y); }
   void              TextSetBar(const string lb,int b,double y) { ObjectMove(0,lb,0,T[b],y); }
   void              Del(const string n) { if(n!="" && !HistoryKept24(n)) ObjectDelete(0,n); } //32 confirmed/touched DRAWING ONLY history
   void              Lowest(int fromBar,double &v,int &b);
   void              Highest(int fromBar,double &v,int &b);
   void              LowRange(int a,int b,double &v,int &bb);
   void              HighRange(int a,int b,double &v,int &bb);
   void              LastSwing(CPool &pl,int afterBar,int beforeBar,double &p,int &b);
   void              CandSwing(CPool &pl,int lo,int aB,bool isHigh,double &cP,int &cB);
   void              Layer1(const int i);
   void              DoneSH(const int i);
   void              DoneSL(const int i);
   void              DoneRSH(const int i);
   void              DoneRSL(const int i);
   void              Seed(const int dir,const double lv,const int lb);
   bool              MinIdmInternal356(int sb,double p,bool isHigh,const int org); //356 IDM-only leg context
   bool              MinIdmFull355(const int b,const double p,const bool isHigh,const int to);
   void              MinSwExt(const bool isHigh,const int from,const int to,double &v,int &vb);
   bool              IdmSame36(const double a,const double b) { return TsIdmNear36(a,b,SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE)); }
   bool              IdmRuleOk(const bool isHigh,const int b,const int from,const int to);   // 14.18
   void              MinLegIdm(const bool bull,const int i);   // 2.37
   //--- 2.36 پیوت کندلی با ترتیب زمانی داخل کندل (b-1 و b+1 لازم)
   bool              PivH(const int b) { return Piv(b,true); }
   bool              PivS(const int b,const bool hi);   // 2.60 پیوت ساده (بدون مادر) — سطح Ch.i ماشه
   bool              PivL(const int b) { return Piv(b,false); }
   bool              Piv(const int b,const bool hi);   // 2.45
   bool              PivLeft(const int b,const bool hi);   // 2.45 فقط شرط چپ (با مادر)
   int               mIdEx,mIdN,mIdO;    // 2.24 کش MinIdm
   void              Terminate(const string why);
   bool              MinorStart(const int i,const bool dry=false);   // 14.242 dry: فقط بررسی شرط Ch.i خلاف جهت، بدون شروع
   void              Purge(const long fromN,const long toN);
   void              Layer2(const int i);
   void              SweepUp(const int i);
   void              SweepDn(const int i);
   void              Debug(const int i);
   //--- [9] ماژول ۴
   void              SnapOut(const int i);
   bool              SrcSnap(CTsmcEngine *src,int &k,const int i,TSnap &o);
   bool monthlySeen81;
   void ObserveMonthly81(const int i);
   bool MajorPivot82(const int i,int &bar82,double &price82);
   TTrg parked82[3];bool secondary82[3];
   void ProjectSource82(const bool secondary);
   void ClearSourceArms82();
   //101 user rule (BTCUSD D1, W1 DP.i touched while the MN1 IDM.i trigger was armed): the priority (armed) source keeps
   // priority, the NON-owner HTF source POI touch is parked as a fallback; if the armed trigger is cancelled and that POI
   // has not failed (far edge), the fallback is armed exactly as if it had been taken at its touch candle. Major only.
   bool bk101On[3]; int bk101Tf[3],bk101Dir[3],bk101Bar[3]; double bk101Top[3],bk101Bot[3]; string bk101Kind[3]; datetime bk101Cut[3],bk101Tm[3]; bool bk101Sec[3];
   bool ZoneContact101(const int i,TSnap &h,const bool secondary,string &kind,double &top,double &bot);
   void Fallback101(const int i,TSnap &h,const bool secondary,const int r);
   bool MajorContact82(const int i,TSnap &h,const bool secondary);
   bool MajorRead82(CTsmcEngine *source,const int i,int &cursor,TSnap &h);
   void MajorMtf82(const int i,TSnap &h,bool &ok,string &nm);
   void              MtfPre(const int i,TSnap &h,bool &ok,string &nm);
   void              SaveT(TTrg &o);
   void              LoadT(const TTrg &o);
   void              Trigger(const int i,TSnap &h,const string nm);
   void              TriggerCore(const int i,TSnap &h,const string nm);
   bool              GrabLq(double lv,bool isBear,double uL,double uX);
   double            spL0[],spL1[],spL2[]; // 2.72 نقدینگی مصرف‌شده HTF (ماشه اول / .i / .ii)
   bool              SpentHas(const double lv);
   void              SpentAdd(const double lv);
   bool              Fresh(const double lv) { return true; } //47 liquidity is reusable; owner-TF failure checked in source ledger
   bool              XCross(double lv,bool isB);
   bool              InOneCandle(int sb,double p,bool isHigh,int toB);
   bool              Internal1(int sb,double p,bool isHigh);
   //--- [8] ماژول ۳
   void              DpGapContext19();
   void              DpGapRemember19(const double top,const double bot,const int b,const double idm);
   void              DpGapCheck19(const int i);
   void              Layer3(const int i);
   void              BoxNew(TBox &bx,int b1,double top,int b2,double bot,color c,string txt);
   void              BoxPos(TBox &bx);
   void              BoxSetRight(TBox &bx,int b2) { if(!draw || bx.r=="") return; bx.b2=b2; BoxPos(bx); }
   void              BoxDel(TBox &bx) { Del(bx.r); Del(bx.t); bx.r=""; bx.t=""; }
   void              ZoneEnd(TBox &bx,string base,string why);
   void              EngEnd(bool faded);
   void              EngClose(const int i,const bool touchNow);   // 2.55
   void              BuildSuf(int xB,int brk,bool isBear,double &suf[]);
   int               ObJ(int i,int brk,bool isBear,double &suf[],int xB,bool prov=false,bool fvgReq=true);   // 2.95 fvgReq=false → فلیپ
   bool              ObValid(int i,int brk,bool isBear,double &suf[],int xB) { return ObJ(i,brk,isBear,suf,xB)!=NA_I; }
   bool              LimOk(int i,int j,bool isBear,double lim,int limB);
   string            ObWhy(int i,int brk,bool isBear,double lim,int limB);   // 2.84 لاگ دلیل رد اوردربلاک
   int               ObLeftMother354(int right);
   bool              IfcExtreme354(int right,int brk,bool isBear,double lim,int limB,double &t,double &b,int &mother);
   void              ObZone(int i,int j,bool isBear,double &t,double &b);   // 2.88 محدوده اوردربلاک (با IFC) — همه نواحی
   bool              SwGrab(CPool *pl,int xB,bool isBear);
   bool              SwGrabNear(CPool *pl,int xB,bool isBear,int maxBack);
   bool              CandlePivGrab92(const int i,const bool isBear,const int maxBack); //92
   bool              MplCandidate43(int i,int xB,int brk,bool isBear,bool mplBear,double lim,CPool *pA,CPool *pR,double &suf[],bool needPivot,double &t,double &b);
   bool              ExCandidate43(int i,int xB,int brk,bool isBear,double lim,int limB,double &suf[],bool allowProv,double &t,double &b,int &origin,bool &provisional);
   int               FindPOI(int xB,int brk,bool isBear,double lim,int limB,CPool *pA,CPool *pR,double &zt,double &zb,int &zbr,int lastB=-1);
   void              FindENG(CPool *pl,int afterBar,double edge,double idm,int idmBar,bool isBear,double &bp,int &bb);
   void              SwList(CPool *pl,int fromB,bool isBear,int &lB[],double &lT[],double &lD[],double &lP[]);
   bool              InSwL(int i,double hi,double lo,bool isBear,int idB,double idm,int &lB[],double &lT[],double &lD[],double &lP[]);
   void              ForbSw1(CPool *pl,int idB,double idm,bool isBear,double &fp,double &fz,int &fs);
   void              ForbList(CPool *pl,int xFrom,int idB,double idm,bool isBear,double &lt[],double &lb[]);
   bool              ForbIn(double bt,double bb,double &lt[],double &lb[]);

/*DP68_BEGIN*/
   void DpSwingClose72(const int i);
   bool DpSwingOverlap72(const int source,const int idB,const bool dpBear,int &left,int &right);
   bool DpDirectSwing69(const int idB,const double idm,const bool dpBear,int &left,int &pivot);
   bool DpRescan69(const bool bear);
/*DP69_BEGIN*/
   void DpLegAdd69(const bool high,const bool primary,const int pivot,const int origin,const double base,const double peak);
   void DpRawLeg69(const bool high,const int i);
/*DP69_END*/

/*DP68_END*/
   void              FindDP(int xFrom,double U,double idm,int idB,bool isBear,bool strict,int startI,CPool *pA,CPool *pR,double &dt,double &db,int &dB);
   bool              PoiGapDp134(const int cnd,const bool isBear,double &bt,double &bb); //134 DP vs same-layer EX/MPL separation
   //--- [11] 2.89 ماژول ۸ — فلیپ زون
   void              Flip(const int i);
   void              FlipEnd(const int d,const string why);
   bool              FlipOpen(const int d);
   bool              FlipDup(const double t,const double b,const int k,const int direction);
   bool              FlipOneReject377(const int d,const int origin,const int candle,const int swing);
   void              FlipOneCommit377(const int d,const int origin,const int candle,const int swing);
   void              FlipDrop342(const int d);
   bool              ZoneOver(CTsmcEngine *M,const double t,const double b,const int k,const int at);   // 14.222 زمان واقعی کشف DP؛ جلوگیری از حذف گذشته‌نگر فلیپ
   bool              Stick(const double t1,const double b1,const double t2,const double b2) { return TsPoiTouch342(t1,b1,t2,b2,_Point*0.5); }   //342 تماس مرز/همپوشانی/تودرتویی، با تلرانس نیم پوینت
   int               FlipBrk(const int e,const bool bear,const int org);   // 2.90/2.97 سوینگ همان لگ (> org) که Close کندل e شکست
   void              Diag(const int i);  // 2.93 عیب‌یابی بازه زمانی
   bool              FlipPiv(const int b,const bool hi);   // 2.98 پیوت فلیپ (با سوینگ سه‌کندلی کندل بیرونی)
   string            Tm(int b) { return TimeToString(T[b],TIME_DATE|TIME_MINUTES); }
   static void       ArrPushS(string &a[],const string v) { int n=ArraySize(a); ArrayResize(a,n+1); a[n]=v; }
   static void       ArrPushI(int &a[],const int v) { int n=ArraySize(a); ArrayResize(a,n+1); a[n]=v; }
   static void       ArrPushD(double &a[],const double v) { int n=ArraySize(a); ArrayResize(a,n+1); a[n]=v; }
   void              ClearMhSeg() { ArrayResize(mhSegL,0); ArrayResize(mhSegT,0); ArrayResize(mhSegB,0); ArrayResize(mhSegY,0); }
   void              ClearMlSeg() { ArrayResize(mlSegL,0); ArrayResize(mlSegT,0); ArrayResize(mlSegB,0); ArrayResize(mlSegY,0); }
  };

//+------------------------------------------------------------------+
//| 3.18 موتور به ۷ فایل شکسته شد (همه در همین پوشه)                    |
//+------------------------------------------------------------------+
//47 declared after the complete class, before native MTF method definitions.
bool TsScLiquidityLevel47(CTsmcEngine *e,const int slot,double &level,const datetime asof);
#include "Tsmc_Lifecycle24.mqh"
#include "Tsmc_Core.mqh"
#include "Tsmc_Idm17.mqh"
#include "Tsmc_Swing.mqh"
#include "Tsmc_Minor.mqh"
#include "Tsmc_Struct.mqh"
#include "Tsmc_IdmResweep134.mqh" //134 state + drawing repeat-sweep mark of the live touched IDM
#include "Tsmc_Poi.mqh"
#include "Tsmc_Mtf.mqh"
#include "Tsmc_FlipLeg57.mqh"
#include "Tsmc_Flip.mqh"
