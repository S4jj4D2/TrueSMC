//14.342 session-only registry; no daily-price/Open setup, no per-ticket profit manager.
#ifndef TSMC_SESSIONTICKETS_MQH
#define TSMC_SESSIONTICKETS_MQH
ulong g_sesTicket342[];int g_sesSource342[];
void SesTicketReg342(const datetime t0,const int src)
  {
   for(int k=PositionsTotal()-1;k>=0;k--)
     {
      ulong tk=PositionGetTicket(k);
      if(tk==0 || PositionGetString(POSITION_SYMBOL)!=_Symbol || PositionGetInteger(POSITION_MAGIC)!=InpMagic) continue;
      if((datetime)PositionGetInteger(POSITION_TIME)<t0-3) continue;
      bool known=false;for(int z=0;z<ArraySize(g_sesTicket342);z++) if(g_sesTicket342[z]==tk) known=true;
      if(known) continue;
      int n=ArraySize(g_sesTicket342);ArrayResize(g_sesTicket342,n+1);ArrayResize(g_sesSource342,n+1);
      g_sesTicket342[n]=tk;g_sesSource342[n]=src;
     }
  }
void SesTicketClose342(const int src,const bool buy,const string why)
  {
   for(int z=ArraySize(g_sesTicket342)-1;z>=0;z--)
     {
      if(g_sesSource342[z]!=src || !PositionSelectByTicket(g_sesTicket342[z])) continue;
      if((PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY)!=buy) continue;
      TsClose(trade,g_sesTicket342[z]); // unchanged central AUTO-only exit fences; session remains disabled.
     }
  }
#endif
