//363 retired percent target/profit-armed basket BE. Execution-boundary hard fence.
#ifndef TSMC_BASKET_BE340_MQH
#define TSMC_BASKET_BE340_MQH
bool TsGuardExitReached(const string key,const double realized,const double floating)
  {
   return false; //368 only Separate368 may liquidate the AUTO basket; legacy triggers cannot preempt
  }
#endif
