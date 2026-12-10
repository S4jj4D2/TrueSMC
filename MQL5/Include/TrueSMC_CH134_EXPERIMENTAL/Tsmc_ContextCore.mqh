// 14.283 portable causal context state machine. No terminal, quotes, or order API.
#ifndef TSMC_CONTEXT_CORE_MQH
#define TSMC_CONTEXT_CORE_MQH
#define AC_WARMUP 0
#define AC_UP 1
#define AC_DOWN 2
#define AC_RANGE 3
#define AC_TRANSITION 4
struct AcConfig
  {
   int confirm;
   double enter, leave, probe, erTrend, erRange, floor, shockMul;
   bool allowProbe, fullProbeRisk;
  };
struct AcFeature
  {
   bool valid, shock;
   double fast, slow, prior, er, impulse;
  };
struct AcMemory
  {
   int phase, committed, pending, count, rangeCount, direction, probeDir;
   double priorTrust, score, quality, risk;
  };
double AcClip(const double x, const double lo, const double hi)
  {
   return x < lo ? lo : (x > hi ? hi : x);
  }
int AcSign(const double x)
  {
   return x > 0.0 ? 1 : (x < 0.0 ? -1 : 0);
  }
void AcReset(AcMemory &m)
  {
   m.phase = AC_WARMUP; m.committed = 0; m.pending = 0; m.count = 0;
   m.rangeCount = 0; m.direction = 0; m.probeDir = 0;
   m.priorTrust = 1.0; m.score = 0.0; m.quality = 0.0; m.risk = 0.0;
  }
void AcStep(const AcConfig &c, const AcFeature &f, AcMemory &m)
  {
   if(!f.valid)
     {
      m.phase = AC_WARMUP; m.direction = 0; m.probeDir = 0;
      m.pending = 0; m.count = 0; m.rangeCount = 0;
      m.quality = 0.0; m.risk = 0.0; m.score = 0.0;
      return;
     }
   double fast = AcClip(f.fast, -1.0, 1.0), slow = AcClip(f.slow, -1.0, 1.0);
   double prior = AcClip(f.prior, -1.0, 1.0), er = AcClip(f.er, 0.0, 1.0);
   // Forget the large-timeframe prior as fast evidence contradicts it; recover more slowly.
   if(fast * prior < -0.05) m.priorTrust = AcClip(m.priorTrust - 0.12 * MathAbs(fast), 0.10, 1.0);
   else if(fast * prior > 0.05) m.priorTrust = AcClip(m.priorTrust + 0.03, 0.10, 1.0);
   m.score = 0.65 * fast + 0.25 * slow + 0.10 * m.priorTrust * prior;
   m.quality = AcClip(MathAbs(m.score) / 0.70, 0.0, 1.0) * AcClip(er / 0.45, 0.0, 1.0);
   int vote = (MathAbs(m.score) >= c.enter && er >= c.erTrend && fast * m.score > 0.0 && f.impulse*m.score>=-0.25*MathAbs(m.score)) ? AcSign(m.score) : 0;
   if(vote != 0)
     {
      if(vote == m.pending) m.count = (m.count < c.confirm) ? m.count + 1 : c.confirm;
      else { m.pending = vote; m.count = 1; }
     }
   else { m.pending = 0; m.count = 0; }
   bool low = er < c.erRange && MathAbs(fast) < c.enter;
   m.rangeCount = low ? ((m.rangeCount < c.confirm) ? m.rangeCount + 1 : c.confirm) : 0;
   bool wasTrend = m.phase == AC_UP || m.phase == AC_DOWN;
   bool hold = wasTrend && m.committed != 0 && m.score * m.committed >= c.leave
               && fast * m.committed > 0.0 && f.impulse*m.committed>=-0.25 && er >= c.erRange;
   if(vote != 0 && m.count >= c.confirm)
     {
      m.committed = vote; m.phase = vote > 0 ? AC_UP : AC_DOWN;
     }
   else if(hold) m.phase = m.committed > 0 ? AC_UP : AC_DOWN;
   else if(m.rangeCount >= c.confirm) m.phase = AC_RANGE;
   else m.phase = AC_TRANSITION;
   // Probe direction requires both fast evidence and observed directional impulse.
   m.probeDir = (MathAbs(fast) >= c.probe && MathAbs(f.impulse) >= 0.25 && fast * f.impulse > 0.0) ? AcSign(fast) : 0;
   bool trend = m.phase == AC_UP || m.phase == AC_DOWN;
   m.direction = trend ? m.committed : (c.allowProbe ? m.probeDir : 0);
   // 14.288 probe status alone no longer discounts nominal context risk by default.
   m.risk = trend ? c.floor + (1.0 - c.floor) * m.quality : (c.fullProbeRisk ? 1.0 : c.floor);
   if(f.shock) m.risk *= c.shockMul;
   m.risk = m.direction == 0 ? 0.0 : AcClip(m.risk, 0.01, 1.0);
  }
#endif
