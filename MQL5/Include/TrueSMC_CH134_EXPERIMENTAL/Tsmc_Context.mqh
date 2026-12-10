// 14.283 active/shadow multi-horizon context. Read-only features; order routing is wired in Mentor.
#ifndef TSMC_CONTEXT_MQH
#define TSMC_CONTEXT_MQH
#include <TrueSMC_CH134_EXPERIMENTAL/Tsmc_ContextCore.mqh>
AcConfig g_acCfg;
AcMemory g_ac;
AcFeature g_acFeature;
datetime g_acBar = 0, g_acSeen = 0;
long g_acSeq = 0, g_acChanges = 0, g_acCandidates = 0, g_acTakenBuy = 0, g_acTakenSell = 0;
long g_acDisagree = 0, g_acInvalid = 0, g_acEarly = 0;
int g_acLegacy = 0, g_acLegacyS = 0, g_acBig = 0, g_acStruct = 0, g_acEntry = 0;
double g_acAtr = 0.0, g_acEr15 = 0.0, g_acImp15 = 0.0, g_acPos = 0.0;
double g_acAtrRel = 0.0, g_acTr = 0.0, g_acSpreadAtr = 0.0;
string AcPhaseName(const int p)
  {
   return p == AC_UP ? "UPTREND" : (p == AC_DOWN ? "DOWNTREND" : (p == AC_RANGE ? "RANGE" : (p == AC_TRANSITION ? "TRANSITION" : "WARMUP")));
  }
bool AcIsActive() { return InpAcMode == 2; }
bool AcFresh()
  {
   if(!g_acFeature.valid || g_acSeen <= 0) return false;
   return TimeCurrent() - g_acSeen <= 3 * PeriodSeconds(InpEntryTF);
  }
int AcDirection() { return AcFresh() ? g_ac.direction : 0; }
double AcRiskFor(const int dir)
  {
   if(!AcFresh() || dir != g_ac.direction || dir == 0) return 0.0;
   return InpFixedRoleSizing328 ? 1.0 : g_ac.risk; // direction validity retained, adaptive volume disabled
  }
string AcPanel()
  {
   return StringFormat("AC %s %s q%.2f%s", AcDirection() > 0 ? "BUY" : (AcDirection() < 0 ? "SELL" : "none"), AcPhaseName(g_ac.phase), g_ac.quality, g_acFeature.shock ? " !" : "");
  }
int AcEngineDir(CTsmcEngine *e) { return e != NULL ? e.mTrend : 0; }
int AcEngineScore(CTsmcEngine *a, CTsmcEngine *b, CTsmcEngine *c)
  {
   return 5 * AcEngineDir(a) + 2 * AcEngineDir(b) + AcEngineDir(c);
  }
void AcReadStructure()
  {
   g_acBig = 0; g_acStruct = 0; g_acEntry = 0; g_acLegacy = 0; g_acLegacyS = 0;
   if(gChA == NULL || gChB == NULL) return;
   int big = gChA.FindE(InpBigTF);
   int ladder[9]; ArrayInitialize(ladder, 0);
   if(big >= 0)
     {
      ladder[0] = AcEngineDir(gChA.e[big]); ladder[1] = AcEngineDir(gChA.m[big]); ladder[2] = AcEngineDir(gChA.s[big]);
      g_acBig = AcEngineScore(gChA.e[big], gChA.m[big], gChA.s[big]);
     }
   ladder[3] = AcEngineDir(gChA.Maj()); ladder[4] = AcEngineDir(gChA.mi); ladder[5] = AcEngineDir(gChA.si);
   ladder[6] = AcEngineDir(gChB.Maj()); ladder[7] = AcEngineDir(gChB.mi); ladder[8] = AcEngineDir(gChB.si);
   g_acStruct = AcEngineScore(gChA.Maj(), gChA.mi, gChA.si);
   g_acEntry = AcEngineScore(gChB.Maj(), gChB.mi, gChB.si);
   g_acLegacyS = 12 * g_acBig + 4 * g_acStruct + g_acEntry;
   if(InpCtxModel == 0)
     {
      int threshold = MathMax(8, InpDirHyst);
      g_acLegacy = g_acLegacyS >= threshold ? 1 : (g_acLegacyS <= -threshold ? -1 : 0);
     }
   else if(MathAbs(g_acLegacyS) >= InpCtxDead) g_acLegacy = AcSign((double)g_acLegacyS);
   else for(int i = 0; i < 9; i++) if(ladder[i] != 0) { g_acLegacy = ladder[i]; break; }
  }
double AcTrueRange(const MqlRates &r[], const int i)
  {
   return MathMax(r[i].high - r[i].low, MathMax(MathAbs(r[i].high - r[i + 1].close), MathAbs(r[i].low - r[i + 1].close)));
  }
double AcAtr(const MqlRates &r[], const int n, const int start = 0)
  {
   double sum = 0.0;
   for(int i = start; i < start + n; i++) sum += AcTrueRange(r, i);
   return sum / n;
  }
double AcEfficiency(const MqlRates &r[], const int n)
  {
   double travel = 0.0;
   for(int i = 0; i < n; i++) travel += MathAbs(r[i].close - r[i + 1].close);
   return travel > 0.0 ? MathAbs(r[0].close - r[n].close) / travel : 0.0;
  }
bool AcRatesOk(const MqlRates &r[], const int n)
  {
   if(ArraySize(r) < n) return false;
   for(int i = 0; i < n; i++)
      if(r[i].time <= 0 || !MathIsValidNumber(r[i].close) || r[i].close <= 0.0 || r[i].low <= 0.0
         || r[i].high < r[i].low || r[i].close < r[i].low || r[i].close > r[i].high
         || (i > 0 && r[i].time >= r[i - 1].time)) return false;
   return true;
  }
void AcObserve()
  {
   if(InpAcMode == 0) return;
   datetime b = iTime(_Symbol, InpEntryTF, 1);
   if(b <= 0 || b == g_acBar) return;
   g_acBar = b; g_acSeen = TimeCurrent(); g_acSeq++;
   AcReadStructure();
   MqlRates e[], m[]; ArraySetAsSeries(e, true); ArraySetAsSeries(m, true);
   bool ok = CopyRates(_Symbol, InpEntryTF, 1, 64, e) == 64;
   if(CopyRates(_Symbol, PERIOD_M15, 1, 32, m) != 32) ok = false;
   if(ok) ok = AcRatesOk(e, 64) && AcRatesOk(m, 32) && e[0].time == b && gChA != NULL && gChB != NULL;
   g_acFeature.valid = false; g_acFeature.shock = false;
   g_acFeature.fast = 0.0; g_acFeature.slow = 0.0; g_acFeature.prior = 0.0;
   g_acFeature.er = 0.0; g_acFeature.impulse = 0.0;
   g_acAtr = 0.0; g_acEr15 = 0.0; g_acImp15 = 0.0; g_acPos = 0.0;
   g_acAtrRel = 0.0; g_acTr = 0.0; g_acSpreadAtr = 0.0;
   if(ok)
     {
      double atr = AcAtr(e, 14), lagAtr = AcAtr(e, 14, 1), atr50 = AcAtr(e, 50), atr15 = AcAtr(m, 14);
      ok = atr > 0.0 && lagAtr > 0.0 && atr50 > 0.0 && atr15 > 0.0;
      if(ok)
        {
         g_acAtr = atr; g_acTr = AcTrueRange(e, 0) / lagAtr; g_acAtrRel = atr / atr50;
         g_acFeature.er = AcEfficiency(e, 12); g_acEr15 = AcEfficiency(m, 12);
         g_acFeature.impulse = (e[0].close - e[3].close) / atr;
         g_acImp15 = (m[0].close - m[6].close) / atr15;
         double hi = e[1].high, lo = e[1].low;
         for(int i = 2; i <= 8; i++) { hi = MathMax(hi, e[i].high); lo = MathMin(lo, e[i].low); }
         g_acPos = hi > lo ? AcClip(2.0 * (e[0].close - lo) / (hi - lo) - 1.0, -1.0, 1.0) : 0.0;
         g_acFeature.fast = 0.35 * AcClip(g_acEntry / 8.0, -1.0, 1.0)
                           + 0.35 * AcClip(g_acFeature.impulse / 2.0, -1.0, 1.0) + 0.30 * g_acPos;
         g_acFeature.slow = 0.45 * AcClip(g_acStruct / 8.0, -1.0, 1.0) + 0.55 * AcClip(g_acImp15 / 3.0, -1.0, 1.0);
         g_acFeature.prior = AcClip(g_acBig / 8.0, -1.0, 1.0);
         double spread = MathMax(0.0, SymbolInfoDouble(_Symbol, SYMBOL_ASK) - SymbolInfoDouble(_Symbol, SYMBOL_BID));
         g_acSpreadAtr = spread / atr;
         g_acFeature.shock = g_acTr >= 3.0 || g_acAtrRel >= 1.8 || g_acSpreadAtr >= 0.15;
         g_acFeature.valid = true;
        }
     }
   int prev = g_ac.phase, prevDir = g_ac.direction;
   AcStep(g_acCfg, g_acFeature, g_ac);
   bool changed = prev != g_ac.phase || prevDir != g_ac.direction;
   if(changed) g_acChanges++;
   if(!g_acFeature.valid) g_acInvalid++;
   if(g_acFeature.valid && g_acLegacy != 0 && g_ac.direction != 0 && g_acLegacy != g_ac.direction) g_acDisagree++;
   if(changed || g_acSeq % InpAcLogEvery == 0 || !g_acFeature.valid)
     {
      /*P294*/{if(TsLogAllowed(2,220)) PrintFormat("TrueSMC AC_BAR | seq=%I64d bar=%I64d seen=%I64d mode=%d data=%d phase=%s dir=%d committed=%d probe=%d legacy=%d legacyS=%d score=%.6f fast=%.6f slow=%.6f trust=%.6f q=%.6f risk=%.6f shock=%d | sym=%s",
                  g_acSeq, (long)b, (long)g_acSeen, InpAcMode, g_acFeature.valid ? 1 : 0, AcPhaseName(g_ac.phase), g_ac.direction, g_ac.committed,
                  g_ac.probeDir, g_acLegacy, g_acLegacyS, g_ac.score, g_acFeature.fast, g_acFeature.slow, g_ac.priorTrust, g_ac.quality, g_ac.risk, g_acFeature.shock ? 1 : 0, _Symbol);}
      if(g_acFeature.valid)
         /*P294*/{if(TsLogAllowed(2,221)) PrintFormat("TrueSMC AC_FEAT | seq=%I64d bar=%I64d big=%d structure=%d entry=%d prior=%.6f er=%.6f er15=%.6f imp=%.6f imp15=%.6f pos=%.6f atr=%.6f atrRel=%.6f tr=%.6f spreadAtr=%.6f o=%.6f h=%.6f l=%.6f c=%.6f | sym=%s",
                     g_acSeq, (long)b, g_acBig, g_acStruct, g_acEntry, g_acFeature.prior, g_acFeature.er, g_acEr15, g_acFeature.impulse,
                     g_acImp15, g_acPos, g_acAtr, g_acAtrRel, g_acTr, g_acSpreadAtr, e[0].open, e[0].high, e[0].low, e[0].close, _Symbol);}
     }
  }
void AcCandidate(const int id, const int typ, const int dir, const int routed, const int why, const ulong ticket,
                 const double entry, const double stop, const double risk, const double applied, const int forced, const double nominal, const double volume)
  {
   if(InpAcMode == 0) return;
   g_acCandidates++;
   double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE), tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double sizeRisk = ts > 0.0 && tv > 0.0 && volume > 0.0 ? volume * (MathAbs(entry - stop) / ts * tv + InpRkCommLot) : 0.0;
   if(why == 0 && ticket > 0) { if(dir > 0) g_acTakenBuy++; else g_acTakenSell++; }
   /*P294*/{if(TsLogAllowed(2,222)) PrintFormat("TrueSMC AC_CAND | id=%d seq=%I64d seen=%I64d mode=%d typ=%d d=%d routed=%d adaptive=%d legacy=%d phase=%s fresh=%d why=%d taken=%d ticket=%I64u e=%.6f sl=%.6f risk=%.4f applied=%.6f minForced=%d nominal=%.4f volume=%.4f sizeRisk=%.4f | sym=%s",
               id, g_acSeq, (long)TimeCurrent(), InpAcMode, typ, dir, routed, AcDirection(), g_acLegacy, AcPhaseName(g_ac.phase), AcFresh() ? 1 : 0,
               why, why == 0 && ticket > 0 ? 1 : 0, ticket, entry, stop, risk, applied, forced, nominal, volume, sizeRisk, _Symbol);}
  }
void AcEarlySkip(const int typ, const int dir, const int why)
  {
   if(InpAcMode == 0) return;
   g_acEarly++;
   /*P294*/{if(TsLogAllowed(2,223)) PrintFormat("TrueSMC AC_SKIP | seq=%I64d seen=%I64d typ=%d d=%d why=%d | sym=%s", g_acSeq, (long)TimeCurrent(), typ, dir, why, _Symbol);}
  }
void AcPreFilter(const int typ, const int dir, const int routed, const double stop)
  {
   if(InpAcMode == 0) return;
   double entry = SymbolInfoDouble(_Symbol, dir > 0 ? SYMBOL_ASK : SYMBOL_BID);
   /*P294*/{if(TsLogAllowed(2,224)) PrintFormat("TrueSMC AC_PREFILTER | seq=%I64d seen=%I64d typ=%d d=%d routed=%d legacy=%d phase=%s e=%.6f sl=%.6f | sym=%s",
               g_acSeq, (long)TimeCurrent(), typ, dir, routed, g_acLegacy, AcPhaseName(g_ac.phase), entry, stop, _Symbol);}
  }
bool AcInit()
  {
   AcReset(g_ac); g_acFeature.valid = false; g_acFeature.shock = false;
   g_acBar = 0; g_acSeen = 0; g_acSeq = 0; g_acChanges = 0; g_acCandidates = 0;
   g_acTakenBuy = 0; g_acTakenSell = 0; g_acDisagree = 0; g_acInvalid = 0; g_acEarly = 0;
   if(InpAcMode < 0 || InpAcMode > 2) { /*P294*/{if(TsLogAllowed(0,225)) Print("TrueSMC AC_ERROR | invalid mode");} return false; }
   if(InpAcMode == 0) { /*P294*/{if(TsLogAllowed(1,226)) Print("TrueSMC AC_CFG | version=14.294 schema=1 mode=0 legacy-routing");} return true; }
   if(InpAcConfirmBars < 1 || InpAcConfirmBars > 100 || InpAcLogEvery < 1
      || !MathIsValidNumber(InpAcEnter) || !MathIsValidNumber(InpAcExit) || !MathIsValidNumber(InpAcProbe)
      || !MathIsValidNumber(InpAcErTrend) || !MathIsValidNumber(InpAcErRange)
      || !MathIsValidNumber(InpAcRiskFloor) || !MathIsValidNumber(InpAcShockMul)
      || InpAcExit < 0.0 || InpAcEnter <= InpAcExit || InpAcEnter > 1.0
      || InpAcProbe <= 0.0 || InpAcProbe > InpAcEnter
      || InpAcErRange < 0.0 || InpAcErTrend <= InpAcErRange || InpAcErTrend > 1.0
      || InpAcRiskFloor < 0.01 || InpAcRiskFloor > 1.0 || InpAcShockMul < 0.01 || InpAcShockMul > 1.0)
     { /*P294*/{if(TsLogAllowed(0,227)) Print("TrueSMC AC_ERROR | invalid thresholds; require Exit<Enter, Probe<=Enter, ErRange<ErTrend, positive risk factors");} return false; }
   g_acCfg.confirm = InpAcConfirmBars; g_acCfg.enter = InpAcEnter; g_acCfg.leave = InpAcExit;
   g_acCfg.probe = InpAcProbe; g_acCfg.erTrend = InpAcErTrend; g_acCfg.erRange = InpAcErRange;
   g_acCfg.floor = InpAcRiskFloor; g_acCfg.shockMul = InpAcShockMul; g_acCfg.allowProbe = InpAcAllowProbe; g_acCfg.fullProbeRisk = InpAcFullProbeRisk;
   /*P294*/{if(TsLogAllowed(1,228)) PrintFormat("TrueSMC AC_CFG | version=14.294 schema=1 mode=%d LIVE_ROUTING=%d entrySec=%d structureSec=%d bigSec=%d slowSec=900 confirm=%d enter=%.6f exit=%.6f probe=%.6f erTrend=%.6f erRange=%.6f floor=%.6f shockMul=%.6f allowProbe=%d fullProbeRisk=%d logEvery=%d",
               InpAcMode, AcIsActive() ? 1 : 0, PeriodSeconds(InpEntryTF), PeriodSeconds(InpStructTF), PeriodSeconds(InpBigTF),
               InpAcConfirmBars, InpAcEnter, InpAcExit, InpAcProbe, InpAcErTrend, InpAcErRange, InpAcRiskFloor, InpAcShockMul, InpAcAllowProbe ? 1 : 0, InpAcFullProbeRisk ? 1 : 0, InpAcLogEvery);}
   /*P294*/{if(TsLogAllowed(1,229)) Print("TrueSMC AC_CFG | weights fast=0.65 slow=0.25 prior=0.10 | closed price bars plus observed spread; heuristic scores, not calibrated probabilities; active direction unchanged; fixed role/stage sizing; context/shock/DD volume scaling OFF; adaptive exit is per-position");}
   return true;
  }
void AcFinish()
  {
   if(InpAcMode == 0) return;
   /*P294*/{if(TsLogAllowed(1,230)) PrintFormat("TrueSMC AC_SUMMARY | version=14.294 mode=%d bars=%I64d changes=%I64d disagree=%I64d invalid=%I64d candidates=%I64d takenBuy=%I64d takenSell=%I64d early=%I64d | sym=%s",
               InpAcMode, g_acSeq, g_acChanges, g_acDisagree, g_acInvalid, g_acCandidates, g_acTakenBuy, g_acTakenSell, g_acEarly, _Symbol);}
  }
#endif
