//82 Exact user-specified major triggered-CH ladder. Not a minimum-duration rule.
#ifndef TSMC_SOURCE_POLICY82_MQH
#define TSMC_SOURCE_POLICY82_MQH
ENUM_TIMEFRAMES TsMajorPrimary82(const ENUM_TIMEFRAMES child)
  {
   switch(child)
     {
      case PERIOD_M1:return PERIOD_M15;
      case PERIOD_M5:return PERIOD_H1;
      case PERIOD_M15:return PERIOD_D1;
      case PERIOD_H1:return PERIOD_D1;
      case PERIOD_H4:return PERIOD_W1;
      case PERIOD_D1:return PERIOD_MN1;
      case PERIOD_W1:return PERIOD_MN1;
     }
   return PERIOD_CURRENT;
  }
ENUM_TIMEFRAMES TsMajorSecondary82(const ENUM_TIMEFRAMES child)
  {
   if(child==PERIOD_M15) return PERIOD_H4;
   if(child==PERIOD_H4 || child==PERIOD_D1) return PERIOD_D1==child?PERIOD_W1:PERIOD_D1;
   return PERIOD_CURRENT;
  }
ENUM_TIMEFRAMES TsMajorOther82(const ENUM_TIMEFRAMES child,const ENUM_TIMEFRAMES chosen)
  {
   ENUM_TIMEFRAMES p=TsMajorPrimary82(child),s=TsMajorSecondary82(child);
   if(chosen==p) return s;
   if(chosen==s && s!=PERIOD_CURRENT) return p;
   return PERIOD_CURRENT;
  }
bool TsMajorAllowed82(const ENUM_TIMEFRAMES child,const ENUM_TIMEFRAMES source,const bool monthlySeen)
  {
   if(source==PERIOD_CURRENT) return false;
   if(source==TsMajorPrimary82(child)) return true;
   //90 The listed secondary stays readable for D1 after the first monthly ZONE touch (monthlySeen).
   // The latch now only ends the FORCED W1 phase (MajorMtf82); afterwards W1 is chosen solely by an
   // opposite-direction W1 POI/liquidity contact on a bar where MN1 has no contact (user rule 90).
   return source==TsMajorSecondary82(child);
  }
#endif
