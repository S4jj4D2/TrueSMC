// POI vs own EX/MPL: require a visible two-MT5-point clearance; exact 1-point spacing is considered attached.
// XAU two decimals: 0.01 gap (one point) is suppressed; minimum admitted clearance is 0.02.
#ifndef TSMC_DPGAP19_MQH
#define TSMC_DPGAP19_MQH
//132 Minimum separation between two POI zones (DP vs own EX/MPL), in PRICE POINTS (same I19 user unit).
// Change to 10 ONLY if "1 pip" must mean 10 points; MPL bounds already guarantee >= 1 point by construction.
#define TSMC_POI_GAP_POINTS134 2
bool TsDpGapClear19(const double idm,const double top,const double bot,const bool bear,const double point)
  {
   if(!MathIsValidNumber(idm) || !MathIsValidNumber(top) || !MathIsValidNumber(bot) || !MathIsValidNumber(point)
      || idm<=0 || bot<=0 || top<=bot || idm>=EMPTY_VALUE || top>=EMPTY_VALUE || point<=0) return false;
   double gap=bear?bot-idm:idm-top;
   // Tiny roundoff tolerance ONLY; never the previous 10*_Point adjacency convention.
   return gap>0 && gap+point*1.0e-7>=point;
  }
#endif
