//+------------------------------------------------------------------+
//| 14.162 ارسال بازاری مقاوم + تشخیص (دستی و خودکار)                  |
//| علت‌های شناخته‌شده‌ی «بعد از قطع/وصل سرور درست می‌شود»:             |
//|  - حالت پر‌شدن (FOK/IOC/RETURN) نماد عوض می‌شود ولی ترمینال حالت   |
//|    قدیمی را نگه می‌دارد ← INVALID_FILL (10030)                      |
//|  - اتصال/قیمت قدیمی (10031/10021) ← ریتکد و سن تیک در لاگ          |
//+------------------------------------------------------------------+
string TsSendDiag()
  {
   long fm = SymbolInfoInteger(_Symbol, SYMBOL_FILLING_MODE);
   long tt = SymbolInfoInteger(_Symbol, SYMBOL_TIME);
   long age = (tt > 0) ? (long)(TimeCurrent() - (datetime)tt) : -1;
   return StringFormat("اتصال=%d | معامله‌ی ترمینال=%d | اجازه‌ی اکسپرت=%d | معامله‌ی حساب=%d | اکسپرت‌های حساب=%d | حالت معامله‌ی نماد=%d | پر‌شدن نماد=%d | سن آخرین تیک=%d ثانیه | پینگ=%d ms | اسپرد=%d | ask=%s bid=%s",
                       (int)TerminalInfoInteger(TERMINAL_CONNECTED), (int)TerminalInfoInteger(TERMINAL_TRADE_ALLOWED), (int)MQLInfoInteger(MQL_TRADE_ALLOWED),
                       (int)AccountInfoInteger(ACCOUNT_TRADE_ALLOWED), (int)AccountInfoInteger(ACCOUNT_TRADE_EXPERT),
                       (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_MODE), (int)fm, (int)age,
                       (int)(TerminalInfoInteger(TERMINAL_PING_LAST) / 1000), (int)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD),
                       DoubleToString(SymbolInfoDouble(_Symbol, SYMBOL_ASK), _Digits), DoubleToString(SymbolInfoDouble(_Symbol, SYMBOL_BID), _Digits));
  }
bool g_tsAutoLocalRefusal339=false; // distinguishes definite local no-send from unknown transport result
bool TsNormalAttempt339(const bool buy,const double lot); // defined in339 serialized entry boundary
bool TsDirPermit45(const int requested,const string stage); // defined after live chains
bool Ts117WireRisk(const bool buy,const double lot,const double reference); // defined after risk include
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_Research46.mqh> //46 isolated experimental entry vetoes, all default OFF
bool TsMarket(CTrade &t, const bool buy, const double lot, const double sl, const double tp, const string cmt, uint &rc,const bool autoOwned=false)
  {
   rc = 0;g_tsAutoLocalRefusal339=false;
   if(!MQLInfoInteger(MQL_TESTER) && !TerminalInfoInteger(TERMINAL_CONNECTED))
     {
      g_tsAutoLocalRefusal339=autoOwned;rc=autoOwned?0:TRADE_RETCODE_CONNECTION; // no broker request occurred
      /*P294*/{if(TsLogAllowed(2,258)) PrintFormat("TrueSMC SEND | ارسال نشد: ترمینال به سرور بروکر وصل نیست | %s", TsSendDiag());}
      return false;
     }
   long fm = SymbolInfoInteger(_Symbol, SYMBOL_FILLING_MODE);
   ENUM_ORDER_TYPE_FILLING seq[3];
   int ns = 0;
   if((fm & SYMBOL_FILLING_FOK) != 0) seq[ns++] = ORDER_FILLING_FOK;
   if((fm & SYMBOL_FILLING_IOC) != 0) seq[ns++] = ORDER_FILLING_IOC;
   seq[ns++] = ORDER_FILLING_RETURN;
   int fi = 0;
   for(int a = 0; a < 5; a++)
     {
      //339 Revalidate whole-basket risk on EACH actual AUTO send. Local refusal
      // is tagged as local no-send, not fabricated broker rejection or stale CTrade result.
      if(autoOwned && !TsNormalAttempt339(buy,lot)) {g_tsAutoLocalRefusal339=true;rc=0;return false;}
      if(autoOwned && !TsDirPermit45(buy?1:-1,"WIRE_SEND")) {g_tsAutoLocalRefusal339=true;rc=0;return false;}
      if(autoOwned && !Ts117WireRisk(buy,lot,sl)) {g_tsAutoLocalRefusal339=true;rc=0;return false;}
      if(autoOwned && !TsResearchPermit46(buy,g_researchTyp46,g_researchKind46,g_researchLayer46,sl,tp,"WIRE_SEND"))
        {g_tsAutoLocalRefusal339=true;rc=0;return false;}
      t.SetTypeFilling(seq[fi]);
      //37 Reference geometry/sizing is retained; ONLY final AUTO wire stops are zero.
      double wireSL=(autoOwned && TsModeOn37())?0.0:sl;
      double wireTP=(autoOwned && TsModeOn37())?0.0:tp;
      bool ok = buy ? t.Buy(lot, _Symbol, 0.0, wireSL, wireTP, cmt) : t.Sell(lot, _Symbol, 0.0, wireSL, wireTP, cmt);
      rc = t.ResultRetcode();
      if(autoOwned && (rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL)) return true; // broker completion is authoritative
      if(ok && (rc == TRADE_RETCODE_DONE || rc == TRADE_RETCODE_PLACED || (autoOwned && rc==TRADE_RETCODE_DONE_PARTIAL))) return true;
      if(autoOwned && (rc==TRADE_RETCODE_TIMEOUT || rc==TRADE_RETCODE_DONE_PARTIAL || rc==TRADE_RETCODE_PLACED)) break;
      if(rc == TRADE_RETCODE_INVALID_FILL)
        {
         /*P294*/{if(TsLogAllowed(2,259)) PrintFormat("TrueSMC SEND | حالت پر‌شدن %d رد شد (10030) ← تلاش با حالت بعدی", (int)seq[fi]);}
         if(fi + 1 < ns) { fi++; continue; }
         break;
        }
      if(rc == TRADE_RETCODE_REQUOTE || rc == TRADE_RETCODE_PRICE_CHANGED || rc == TRADE_RETCODE_PRICE_OFF || rc == TRADE_RETCODE_TIMEOUT ||
         rc == TRADE_RETCODE_REJECT || rc == TRADE_RETCODE_TOO_MANY_REQUESTS)
        { Sleep(250); continue; }
      break;
     }
   /*P294*/{if(TsLogAllowed(0,260)) PrintFormat("TrueSMC SEND | ناموفق rc=%u %s | خطای ترمینال=%d | %s", rc, t.ResultRetcodeDescription(), GetLastError(), TsSendDiag());}
   return false;
  }
