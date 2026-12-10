// 14.291 Explicit major CH exit; independent of hedge direction-change guards.
#ifndef TSMC_MAJOR_CH_EXIT_MQH
#define TSMC_MAJOR_CH_EXIT_MQH
struct McPending { ulong ticket; int dir; long event; datetime attempt; };
McPending g_mc[];
long g_mcSeen=0;
void McInit() { ArrayResize(g_mc,0);g_mcSeen=0; }
bool McPendingDir(const int dir) {return false;} //337 no automatic individual exit queue, no manual-position entry deadlock
void McRetry() {ArrayResize(g_mc,0);} //337 never manage manual/foreign positions
void McObserve() {} //337 CH signal generation remains in original309 entry code
#endif
