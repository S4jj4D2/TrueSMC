//346 Shared normal-entry accounting and broker volume-room helpers; no hedge sender.
#ifndef TSMC_ENTRY_FINANCE346_MQH
#define TSMC_ENTRY_FINANCE346_MQH
bool TsEntryCommission(const string symbol,double &roundtrip)
  {
   roundtrip=MathMax(0.,InpRkCommLot);int n=PositionsTotal();
   for(int i=0;i<n;i++)
     {
      ulong ticket=PositionGetTicket(i);if(ticket==0) return false;
      if(!TsBasketOwned() || PositionGetString(POSITION_SYMBOL)!=symbol) continue;
      double v=PositionGetDouble(POSITION_VOLUME);int k=TsNlFind(ticket);
      if(v<=0 || k<0 || !MathIsValidNumber(g_nl[k].entryAllowance)) return false;
      roundtrip=MathMax(roundtrip,2*MathMax(0.,g_nl[k].entryAllowance)/v);
     }
   return PositionsTotal()==n && MathIsValidNumber(roundtrip);
  }
bool TsEntryBrokerRoom(const string symbol,const int dir,const double wanted,double &room)
  {
   room=0;double limit=SymbolInfoDouble(symbol,SYMBOL_VOLUME_LIMIT);
   if(!MathIsValidNumber(limit) || limit<0 || !MathIsValidNumber(wanted) || wanted<0) return false;
   if(limit==0) {room=wanted;return true;} // broker publishes no aggregate directional limit
   double occupied=0;int pn=PositionsTotal(),on=OrdersTotal();
   for(int i=0;i<pn;i++)
     {
      if(PositionGetTicket(i)==0) return false;
      if(PositionGetString(POSITION_SYMBOL)!=symbol) continue;
      long t=PositionGetInteger(POSITION_TYPE);
      if((dir==1 && t==POSITION_TYPE_BUY) || (dir==-1 && t==POSITION_TYPE_SELL)) occupied+=PositionGetDouble(POSITION_VOLUME);
     }
   // Broker limits apply to ALL magic numbers, even though financial ownership does not.
   for(int i=0;i<on;i++)
     {
      if(OrderGetTicket(i)==0) return false;
      if(OrderGetString(ORDER_SYMBOL)!=symbol) continue;
      long t=OrderGetInteger(ORDER_TYPE);
      bool buy=t==ORDER_TYPE_BUY || t==ORDER_TYPE_BUY_LIMIT || t==ORDER_TYPE_BUY_STOP || t==ORDER_TYPE_BUY_STOP_LIMIT;
      bool sell=t==ORDER_TYPE_SELL || t==ORDER_TYPE_SELL_LIMIT || t==ORDER_TYPE_SELL_STOP || t==ORDER_TYPE_SELL_STOP_LIMIT;
      if((dir==1 && buy) || (dir==-1 && sell)) occupied+=OrderGetDouble(ORDER_VOLUME_CURRENT);
     }
   if(PositionsTotal()!=pn || OrdersTotal()!=on || !MathIsValidNumber(occupied) || occupied<0) return false;
   room=MathMin(wanted,MathMax(0.,limit-occupied));return true;
  }
bool TsOwnedNetNow(const string symbol,double &net)
  {
   net=0;int total=PositionsTotal();
   for(int i=0;i<total;i++)
     {
      if(PositionGetTicket(i)==0) return false;
      if(!TsBasketOwned() || PositionGetString(POSITION_SYMBOL)!=symbol) continue;
      long type=PositionGetInteger(POSITION_TYPE);double v=PositionGetDouble(POSITION_VOLUME);
      if(!MathIsValidNumber(v) || v<=0 || (type!=POSITION_TYPE_BUY && type!=POSITION_TYPE_SELL)) return false;
      net+=(type==POSITION_TYPE_BUY?v:-v);
     }
   return total==PositionsTotal() && MathIsValidNumber(net);
  }
#endif
