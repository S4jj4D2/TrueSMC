//357 pure origin permission; no trading/geometry/financial APIs.
#ifndef TSMC_CHORIGIN357_MQH
#define TSMC_CHORIGIN357_MQH
bool ChOriginAllowed357(const bool enabled,const int origin) { return !enabled || origin==1; }
#endif
