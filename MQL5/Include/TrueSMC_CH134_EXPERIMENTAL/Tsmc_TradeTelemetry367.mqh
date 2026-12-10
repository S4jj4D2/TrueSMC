#ifndef TSMC_TRADE_TELEMETRY367_MQH
#define TSMC_TRADE_TELEMETRY367_MQH
double TsObservedRR367(const int dir,const double entry,const double stop,const double tp)
  {
   double risk=(entry-stop)*dir,reward=(tp-entry)*dir;
   if((dir!=1 && dir!=-1) || !MathIsValidNumber(risk) || !MathIsValidNumber(reward) || risk<=0 || reward<=0 || tp<=0) return 0;
   return reward/risk;
  }
void TsObservedPeak367(const int dir,const double entry,const double stop,const double executable,double &peak)
  {
   double risk=(entry-stop)*dir;
   if((dir!=1 && dir!=-1) || risk<=0 || !MathIsValidNumber(risk) || !MathIsValidNumber(executable) || executable<=0) return;
   double r=(executable-entry)*dir/risk;if(MathIsValidNumber(r) && r>peak) peak=r;
  }
#endif
