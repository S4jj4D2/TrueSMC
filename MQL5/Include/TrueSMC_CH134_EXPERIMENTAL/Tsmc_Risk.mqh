//+------------------------------------------------------------------+
//| Tsmc_Risk.mqh — 14.87 نسخه سبک                                    |
//| موتور قدیمی ریسک/سرمایه (نردبان، کوشن، کلی، ادها، حاکم‌ها، تریل و   |
//| ...) حذف شد: معاملات حالت مربی با Magic+11 و ریسک ثابت خودشان را    |
//| مدیریت می‌کنند (Tsmc_Mentor.mqh) و این کلاس هیچ‌کدام را نمی‌دید.    |
//| فقط معامله دستی (حجم از ریسک ثابت InpMtRisk) و امتیاز بهینه‌ساز.    |
//+------------------------------------------------------------------+
#include <Trade\Trade.mqh>

const double InpRkCommLot    = 7.0;   // کمیسیون رفت‌وبرگشت هر لات (مقدار پیش‌فرض داخلی)
const double InpRkMinTargetR = 2.0;   // هدف ساختار کمتر از این R → رد
bool         InpSdDiag       = false; // در OnInit = !InpMtfStrict
const int    InpSdDiagHyst   = 0;     // پسماند جهت (فقط وقتی InpMtfStrict خاموش باشد)
int          g_diagD         = 0;     // جهت تعیین‌شده (+1 خرید | -1 فروش | 0 نامشخص)
string       g_rpDone = "";
int          g_rpDoneN = 0;           // آخرین نتیجه معامله بسته‌شده برای باکس گزارش پنل

//--- نام قابل‌فهم ستاپ برای پنل/لاگ: cat (0..9) و منبع (0 نقدینگی | 1 ناحیه POI | 2 فلیپ)
string SetupName(const int cat, const int src)
  {
   string z = (src == 0) ? "IDM Sweep" : (src == 2) ? "Flip Zone" : "POI Zone";
   if(cat >= 0 && cat <= 2) return z + " + M15 SC " + (cat == 0 ? "major" : cat == 1 ? "minor" : "sub");
   if(cat >= 3 && cat <= 5) return z + " + 1m SC " + (cat == 3 ? "major" : cat == 4 ? "minor" : "sub");
   if(cat == 6) return (src == 0) ? "PD / Session / Fib + 1m ChoCh" : "Zone Trigger + 1m ChoCh";
   if(cat == 7) return "Flip Zone + SC";
   if(cat == 8) return "Counter Flip + SC";
   return "Manual";
  }

class CTsmcRisk
  {
private:
   long             m_magic;
   string           m_sym;
   ENUM_TIMEFRAMES  m_tf;

   double LossTo(const int dir, const double vol, const double from, const double sl)
     {
      double pl = 0;
      if(!OrderCalcProfit(dir > 0 ? ORDER_TYPE_BUY : ORDER_TYPE_SELL, m_sym, vol, from, sl, pl)) return -1;
      return (pl < 0 ? -pl : 0) + InpRkCommLot * vol;
     }
   int VolDigits(const double st)
     {
      int dg = 0; double x = st;
      while(dg < 8 && MathAbs(x - MathRound(x)) > 1e-9) { x *= 10.0; dg++; }
      return dg;
     }
   //--- حجم را تا حدی کم می‌کند که مارجین لازم ≤ ۸۵٪ مارجین آزاد باشد
   double MarginCap(const int dir, double v, const double px)
     {
      double st = SymbolInfoDouble(m_sym, SYMBOL_VOLUME_STEP), mn = SymbolInfoDouble(m_sym, SYMBOL_VOLUME_MIN);
      if(st <= 0) st = 0.01;
      double mg = 0;
      if(!OrderCalcMargin(dir > 0 ? ORDER_TYPE_BUY : ORDER_TYPE_SELL, m_sym, v, px, mg) || mg <= 0) return v;
      double fm = AccountInfoDouble(ACCOUNT_MARGIN_FREE) * 0.85;
      if(mg <= fm) return v;
      v = MathFloor(v * fm / mg / st + 1e-9) * st;
      return (v >= mn - 1e-12) ? v : 0;
     }
   //--- حجم از ریسک پولی (گرد به پایین)؛ زیر حداقل لات = 0 (فراخواننده حداقل لات بروکر را می‌گذارد)
   double LotFor(const double riskM, const int dir, const double e, const double sl)
     {
      double per = LossTo(dir, 1.0, e, sl); if(per <= 0) return 0;
      double st = SymbolInfoDouble(m_sym, SYMBOL_VOLUME_STEP), mn = SymbolInfoDouble(m_sym, SYMBOL_VOLUME_MIN), mx = SymbolInfoDouble(m_sym, SYMBOL_VOLUME_MAX);
      if(st <= 0) st = 0.01;
      double v = MathFloor(riskM / per / st + 1e-9) * st;
      if(v < mn - 1e-12) return 0;
      v = MarginCap(dir, MathMin(v, mx), e);
      return (v > 0) ? NormalizeDouble(v, VolDigits(st)) : 0;
     }

public:
   void Init(const long magic, const string sym, const ENUM_TIMEFRAMES tf)
     { m_magic = magic; m_sym = sym; m_tf = tf; }
   void Deinit() { }
   void OnTick() { }
   void OnTrans(const MqlTradeTransaction &t) { }

   //--- امتیاز بهینه‌ساز: SQN-مانند روی سود هر معامله بسته‌شده (مربی و دستی): میانگین / انحراف × √min(n,100)
   double Tester()
     {
      if(!HistorySelect(0, TimeCurrent())) return 0;
      double s = 0.0, s2 = 0.0; int n = 0;
      for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
        {
         ulong dt = HistoryDealGetTicket(i);
         if(dt == 0) continue;
         long mg = HistoryDealGetInteger(dt, DEAL_MAGIC);
         if(mg != m_magic && mg != m_magic + 11) continue;
         long en = HistoryDealGetInteger(dt, DEAL_ENTRY);
         if(en != DEAL_ENTRY_OUT && en != DEAL_ENTRY_OUT_BY) continue;
         double p = HistoryDealGetDouble(dt, DEAL_PROFIT) + HistoryDealGetDouble(dt, DEAL_SWAP) + HistoryDealGetDouble(dt, DEAL_COMMISSION);
         s += p; s2 += p * p; n++;
        }
      if(n < 20) return 0;
      double mu = s / n, var = s2 / n - mu * mu;
      return (var > 0) ? mu / MathSqrt(var) * MathSqrt(MathMin(n, 100)) : 0;
     }

   //--- R7 حجم پنل دستی اکسپرت: درصد ثابت بالانس جاری، بدون تغییر معاملات دستی موجود
   double ManualLot(const int dir, const double e, const double sl, double &riskOut)
     {
      double base = AccountInfoDouble(ACCOUNT_BALANCE);
      riskOut=0;
      if(!MathIsValidNumber(base) || base<=0 || !MathIsValidNumber(InpMtRisk) || InpMtRisk<=0) return 0;
      riskOut = base * InpMtRisk / 100.0;
      return LotFor(riskOut, dir, e, sl);
     }
  };
