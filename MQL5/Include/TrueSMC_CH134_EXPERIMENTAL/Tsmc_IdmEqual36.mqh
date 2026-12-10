//36 User-selected IDM near-equality: inclusive THREE minimum TRADE ticks of this symbol.
// Not _Point, a pip, spread, ATR or a fixed gold-price distance. Never alter stored prices.
#ifndef TSMC_IDMEQUAL36_MQH
#define TSMC_IDMEQUAL36_MQH
bool TsIdmNear36(const double a,const double b,const double tick)
  {
   if(!MathIsValidNumber(a) || !MathIsValidNumber(b) || IsNa(a) || IsNa(b)) return false;
   if(a==b) return true;
   // Missing/invalid broker tick: preserve exact-only behavior; never guess another unit.
   if(!MathIsValidNumber(tick) || tick<=0 || IsNa(tick)) return false;
   double gap=MathAbs(a-b),limit=3.0*tick;
   if(!MathIsValidNumber(gap) || !MathIsValidNumber(limit)) return false;
   // Binary subtraction can turn 0.03 into 0.0300000000002. Correct numerical
   // roundoff ONLY, capped at one MILLIONTH of a tick: a fourth tick NEVER qualifies.
   double ulp=4.0*DBL_EPSILON*MathMax(MathAbs(a),MathAbs(b));
   double roundoff=MathMin(tick*0.000001,ulp);
   return gap<=limit || gap-limit<=roundoff;
  }
#endif
