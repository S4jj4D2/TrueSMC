//+------------------------------------------------------------------+
//| Tsmc_Poi.mqh — بخشی از TrueSMC_Engine.mqh (v3.17 + MPL گرب سخت‌گیر)
//| Copyright © S4jj4D_Finance
//| نواحی POI: EX / MPL / ENG / DP (اوردربلاک، FVG، IFC، Layer3)
//| مستقل کامپایل نمی‌شود: فقط از طریق TrueSMC_Engine.mqh (#include)
//| 3.20: گرب MPL: گرب کندل قبل فقط وقتی معتبر است که آن کندل خودش قله/دره محلی باشد
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| [8] ماژول ۳ — نواحی POI: EX / MPL / ENG / DP                       |
//+------------------------------------------------------------------+
//--- [8.0] باکس
void CTsmcEngine::BoxNew(TBox &bx,int b1,double top,int b2,double bot,color c,string txt)
  {
   bx.b1=b1; bx.b2=b2; bx.top=top; bx.bot=bot; bx.r=""; bx.t="";
   if(!draw || SameMajBox(top,bot)) return;
   //146: validate all anchors before touching the time array. The old path
   //indexed T[] directly and ignored ObjectCreate() results, leaving stale
   //non-empty handles when either chart object failed to be created.
   if(!DrawCheck75("BoxNew",b1,b2,top,bot)) return;
   int mid=(int)MathRound((b1+b2)/2.0);
   if(mid<0 || mid>=ArraySize(T) || T[mid]<=0)
     { DrawFault75("BoxNew.label","TIME",b1,b2,0); return; }
   string rect=NewName();
   ResetLastError();
   if(!ObjectCreate(0,rect,OBJ_RECTANGLE,0,T[b1],top,T[b2],bot))
     { DrawFault75("BoxNew.rect","OBJECT_CREATE",b1,b2,GetLastError()); return; }
   ObjectSetInteger(0,rect,OBJPROP_COLOR,c);
   ObjectSetInteger(0,rect,OBJPROP_FILL,true);
   ObjectSetInteger(0,rect,OBJPROP_BACK,true);
   ObjectSetInteger(0,rect,OBJPROP_SELECTABLE,false);
   string label=NewName();
   ResetLastError();
   if(!ObjectCreate(0,label,OBJ_TEXT,0,T[mid],(top+bot)/2.0))
     {
      int err=GetLastError(); ObjectDelete(0,rect);
      DrawFault75("BoxNew.text","OBJECT_CREATE",b1,b2,err); return;
     }
   ObjectSetString(0,label,OBJPROP_TEXT,txt);
   ObjectSetInteger(0,label,OBJPROP_COLOR,st.poiTxt);
   ObjectSetInteger(0,label,OBJPROP_FONTSIZE,st.fontSize);
   ObjectSetInteger(0,label,OBJPROP_ANCHOR,ANCHOR_CENTER);
   ObjectSetInteger(0,label,OBJPROP_SELECTABLE,false);
   bx.r=rect; bx.t=label;
  }
void CTsmcEngine::BoxPos(TBox &bx)
  {
   if(!draw || bx.r=="") return;
   ObjectMove(0,bx.r,0,T[bx.b1],bx.top);
   ObjectMove(0,bx.r,1,T[bx.b2],bx.bot);
   ObjectMove(0,bx.t,0,T[(int)MathRound((bx.b1+bx.b2)/2.0)],(bx.top+bx.bot)/2.0);
  }
// 8.0 پایان ناحیه: حالت تمرین → بستن در کندل جاری + کم‌رنگ + برچسب | وگرنه حذف
void CTsmcEngine::ZoneEnd(TBox &bx,string base,string why)
  {
   if(st.keepDel)
     {
      BoxSetRight(bx,cur);
      if(draw && bx.r!="") { ObjectSetInteger(0,bx.r,OBJPROP_COLOR,st.delCol); ObjectSetString(0,bx.t,OBJPROP_TEXT,base+" · "+why); }
     }
   else BoxDel(bx);
  }
//--- 2.55 پایان ENG: اگر همین کندل تاچش کرد → تاچ‌شده تا همین کندل؛ وگرنه تاچ‌نشده (کم‌رنگ/حذف)
void CTsmcEngine::EngClose(const int i,const bool touchNow)
  {
   if(!touchNow) { EngEnd(true); return; }
   eTch=true; eTB=i;
   if(eLine=="") return;
   SetX2(eLine,i,eLvl);
   TextSetBar(eLbl,(int)MathRound((eLineB1+i)/2.0),eLvl);
   if(draw) {HistoryKeep32(eLine);HistoryKeep32(eLbl);} //95 touched in its closing candle = history (caller clears eOn now)
  }
void CTsmcEngine::EngEnd(bool faded)
  {
   if(eLine=="") return;
   if(faded && !st.keepDel) { Del(eLine); Del(eLbl); }
   else
     {
      SetX2(eLine,cur,eLvl);
      TextSetBar(eLbl,(int)MathRound((eLineB1+cur)/2.0),eLvl);
      if(faded && draw) { ObjectSetInteger(0,eLine,OBJPROP_COLOR,st.engFade); ObjectSetInteger(0,eLbl,OBJPROP_COLOR,st.engFade); }
     }
  }
// جدول اکستریم پسوندی: suf[k] = Max(High)/Min(Low) از xB+k تا brk
void CTsmcEngine::BuildSuf(int xB,int brk,bool isBear,double &suf[])
  {
   int n=brk-xB+1;
   ArrayResize(suf,n+1);
   suf[n]=NA_D;
   for(int k=n-1; k>=0; k--)
     {
      double v=isBear?H[xB+k]:L[xB+k];
      double nx=suf[k+1];
      suf[k]=IsNa(nx)?v:(isBear?MathMax(v,nx):MathMin(v,nx));
     }
  }
// 8.1 اوردربلاک معتبر بعد از FVG (نزولی؛ صعودی معکوس)
int CTsmcEngine::ObJ(int i,int brk,bool isBear,double &suf[],int xB,bool prov,bool fvgReq)
  {
   int j=NA_I;
   for(int b=i+1; b<=brk; b++)
      if(!(H[b]<=H[i] && L[b]>=L[i])) { j=b; break; }
   if(j==NA_I) return NA_I;
   bool exitOk=isBear?C[j]<L[i]:C[j]>H[i];
   //--- 2.59 خروج FVG بدون Close (2.40) حذف شد: خروج فقط با بدنه کندل بعدی
   if(!exitOk) return NA_I;
   //--- 2.95 فلیپ: FVG لازم نیست — خروج با بدنه کافی است؛ فقط بعد از کندل خروج تا کندل جاری تاچ نشده باشد
   if(!fvgReq)
     {
      if(j+1<=brk) { double ex2=suf[j+1-xB]; if(isBear?ex2>=L[i]:ex2<=H[i]) return NA_I; }
      return j;
     }
   //--- 2.76 FVG: ناحیه‌ای که فقط بدنه کندل j است و نه سایه OB (چپ) نه سایه j+1 (راست) به آن نفوذ کرده
   if(j+1>brk) return prov?j:NA_I;         // کندل راست هنوز نیامده → FVG معلوم نیست (2.85: ① موقت)
   double fbT=MathMax(O[j],C[j]), fbB=MathMin(O[j],C[j]);
   bool fvg=isBear?(MathMin(fbT,L[i])>MathMax(fbB,H[j+1])):(MathMin(fbT,L[j+1])>MathMax(fbB,H[i]));
   if(!fvg) return NA_I;
   if(j+1<=brk)
     {
      double ext=suf[j+1-xB];
      if(isBear?ext>=L[i]:ext<=H[i]) return NA_I;
     }
   return j;
  }
//354 IFC at the structural extreme: the sweep candle is RIGHT, not the OB itself.
// Cache chronological effective references; inside siblings do not replace their mother.
// Only candles STRICTLY BEFORE right are read. No arbitrary 30/100-bar ancestry cutoff.
int CTsmcEngine::ObLeftMother354(int right)
  {
   if(right<1 || right>cur || right>=ArraySize(H) || right>=ArraySize(L)) return NA_I;
   int n=ArraySize(obLeft354);
   if(n<=right)
     {
      if(ArrayResize(obLeft354,right+1)<right+1) return NA_I;
      if(n==0) { obLeft354[0]=NA_I; n=1; }
      for(int k=n; k<=right; k++)
        {
         int ref=obLeft354[k-1];
         if(ref==NA_I || !(H[k-1]<=H[ref] && L[k-1]>=L[ref])) ref=k-1;
         obLeft354[k]=ref;
        }
     }
   return obLeft354[right];
  }
// An IFC is a strict directional wick sweep plus BODY exit across the entire mother.
// Zone = full left mother + right sweep wick; not full right candle, not left child.
// Independent IFC path: no extra three-candle FVG required. Retest and IDM rules remain.
bool CTsmcEngine::IfcExtreme354(int right,int brk,bool isBear,double lim,int limB,double &t,double &b,int &mother)
  {
   t=NA_D; b=NA_D; mother=NA_I;
   if(brk<right || brk>cur || brk>=ArraySize(H) || brk>=ArraySize(L) || right>=ArraySize(C)) return false;
   int m=ObLeftMother354(right);
   if(m==NA_I) return false;
   bool sweep=isBear?H[right]>H[m]:L[right]<L[m];
   bool exitOk=isBear?C[right]<L[m]:C[right]>H[m];
   if(!sweep || !exitOk || !LimOk(m,right,isBear,lim,limB)) return false;
   // The sweep itself and its inside bars are formation, not subsequent retests.
   for(int k=right+1; k<=brk; k++)
      if(isBear?H[k]>=L[m]:L[k]<=H[m]) return false;
   t=isBear?H[right]:H[m]; b=isBear?L[m]:L[right]; mother=m;
   return true;
  }
//--- 2.88 محدوده هر اوردربلاک (EX / DP؛ ماژور، مینور، ساب‌مینور):
//     کندل OB کامل | IFC: کندل خروج j بلافاصله بعد از OB سایه آن را گرفت → + سایه کندل j
//     3.13: IFC با کندل داخلی بین OB و خروج فقط برای فلیپ (داخل Flip)
void CTsmcEngine::ObZone(int i,int j,bool isBear,double &t,double &b)
  {
   t=H[i]; b=L[i];
   if(j==i+1 && j<ArraySize(H) && (isBear?H[j]>H[i]:L[j]<L[i])) { if(isBear) t=H[j]; else b=L[j]; }
  }
//--- 2.84 عیب‌یابی: چرا کندل i اوردربلاک معتبر نیست (همان مراحل ObJ + شرط IDM)
string CTsmcEngine::ObWhy(int i,int brk,bool isBear,double lim,int limB)
  {
   if(i<1 || i>=brk) return "-";
   int j=NA_I;
   for(int b=i+1; b<=brk; b++) if(!(H[b]<=H[i] && L[b]>=L[i])) { j=b; break; }
   if(j==NA_I) return "کندل خروج هنوز نیامده";
   if(!(isBear?C[j]<L[i]:C[j]>H[i])) return "خروج بدون Close (کندل "+Tm(j)+")";
   if(j+1>brk) return "کندل بعد از خروج هنوز نیامده (FVG نامعلوم)";
   double bT=MathMax(O[j],C[j]), bB=MathMin(O[j],C[j]);
   double gTop=isBear?MathMin(bT,L[i]):MathMin(bT,L[j+1]);
   double gBot=isBear?MathMax(bB,H[j+1]):MathMax(bB,H[i]);
   if(!(gTop>gBot))
      return StringFormat("بدون FVG: بدنه %s [%s–%s] | سایه OB %s | سایه کندل %s = %s",Tm(j),DoubleToString(bB,_Digits),DoubleToString(bT,_Digits),
                          DoubleToString(isBear?L[i]:H[i],_Digits),Tm(j+1),DoubleToString(isBear?H[j+1]:L[j+1],_Digits));
   for(int b=j+1; b<=brk; b++)
      if(isBear?H[b]>=L[i]:L[b]<=H[i]) return "تاچ‌شده (کندل "+Tm(b)+")";
   if(!LimOk(i,j,isBear,lim,limB)) return "آن‌سوی IDM (IDM "+(IsNa(lim)?"-":DoubleToString(lim,_Digits))+")";
   return "معتبر";
  }
// ۳.۱۰ شرط IDM برای اکستریم
bool CTsmcEngine::LimOk(int i,int j,bool isBear,double lim,int limB)
  {
   return IsNa(lim) || (isBear?L[i]>lim:H[i]<lim) || (limB!=NA_I && j!=NA_I && limB>i && limB<j);
  }
// 8.1.1 سایه کندل xB یک سوینگ قبلی را گرب کرده؟
bool CTsmcEngine::SwGrab(CPool *pl,int xB,bool isBear)
  {
   for(int k=pl.Size()-1; k>=0; k--)
     {
      int b=pl.b[k];
      if(b<xB-200) break;   // 12.40
      if(b<xB)
        {
         double p=pl.p[k];
         if(isBear?(H[xB]>p && C[xB]<p):(L[xB]<p && C[xB]>p))
            {   // 12.40 گرب فقط روی نقدینگی دست‌نخورده (بین سوینگ و کندل گرب هیچ سایه‌ای از p نگذشته)
             bool okL=true;
             for(int q=b+1; q<xB; q++) if(isBear?(H[q]>p):(L[q]<p)) { okL=false; break; }
             if(okL) return true;
            }
        }
     }
   return false;
  }
// 2.20 مثل SwGrab ولی فقط سوینگ نزدیک (حداکثر maxBack کندل قبل) — شرط MPL مینور
bool CTsmcEngine::SwGrabNear(CPool *pl,int xB,bool isBear,int maxBack)
  {
   for(int k=pl.Size()-1; k>=0; k--)
     {
      int b=pl.b[k];
      if(b<xB-maxBack) break;
      if(b<xB)
        {
         double p=pl.p[k];
         if(isBear?(H[xB]>p && C[xB]<p):(L[xB]<p && C[xB]>p))
            {   // 12.40 گرب فقط روی نقدینگی دست‌نخورده (بین سوینگ و کندل گرب هیچ سایه‌ای از p نگذشته)
             bool okL=true;
             for(int q=b+1; q<xB; q++) if(isBear?(H[q]>p):(L[q]<p)) { okL=false; break; }
             if(okL) return true;
            }
        }
     }
   return false;
  }
//92 MPL sweep target = an untouched CANDLE pivot, not only the previous candle (3.20)
// and not only the structural pools. A strict-close major pool can lack a real
// candle low/high (Gold D1 2026-11-20 low 3502.76, swept by the 11-25 MPL wick).
// Pivot: beyond its left candle, and the first later non-inside candle, confirmed
// strictly BEFORE the sweep candle. Untouched (12.40): no wick beyond it in between.
// Sweep: wick beyond it and CLOSE back inside, exactly as SwGrab. Previous candle
// stays on the original 3.20 path. No other MPL rule changes.
bool CTsmcEngine::CandlePivGrab92(const int i,const bool isBear,const int maxBack)
  {
   if(i<3 || i>=ArraySize(H) || i>=ArraySize(C)) return false;
   double run92=NA_D; // deepest wick of candles strictly between pivot and sweep
   for(int q=i-1;q>=MathMax(1,i-maxBack);q--)
     {
      double p=isBear?H[q]:L[q];
      bool touched=!IsNa(run92) && (isBear?run92>p:run92<p);
      if(q<=i-2 && !touched && (isBear?(H[i]>p && C[i]<p):(L[i]<p && C[i]>p))
         && (isBear?H[q]>H[q-1]:L[q]<L[q-1]))
        {
         int r=q+1; while(r<i && H[r]<=H[q] && L[r]>=L[q]) r++;
         if(r<i && (isBear?H[r]<H[q]:L[r]>L[q])) return true;
        }
      run92=IsNa(run92)?p:(isBear?MathMax(run92,p):MathMin(run92,p));
      if(isBear?run92>=H[i]:run92<=L[i]) return false; // older pivots lie beyond the sweep wick
     }
   return false;
  }
// 8.2 جستجوی ناحیه → نوع (0 هیچ، 1 EX، 2 MPL)
//43 One MPL validator for source and fallback. Existing sweep, doji42, half-wick,
// IDM and right-pivot rules retained; fallback is now available to ALL3 roles.
//130 MPL geometry uses raw chronological OHLC only from the wick candle
// through the CURRENT CLOSED decision bar. Raw inside candles count for physical
// penetration of a wick, not as structure/gap/CH/grob events. No trading gates change.
//132 PERFORMANCE/COVERAGE (same result as the 130 full raw scan, proven by the ingestion invariant):
// Ts71Compact drops ONLY raw bars that are inside the LAST KEPT bar, and TC2 rewrites C[] only, so every
// kept bar's H/L is raw. A raw bar after candle i whose mother is a kept bar k in (i,brk] is dominated by
// H[k]/L[k] (already in the effective suffix). The ONLY raw bars that can reach beyond the effective suffix
// are the inside children of candle i itself, i.e. raw bars strictly between T[i] and T[i+1].
// 130 copied T[i]..T[brk] for EVERY candidate (O(leg) bars per candidate, inside a per-candidate loop).
// 132 copies only the children window, and only when one can exist (time gap > one period).
// Missing/partial history still REJECTS the candidate (never a fabricated untouched box).
bool Ts132MplChildFrontier(const string symbol,const ENUM_TIMEFRAMES tf,const datetime from,const datetime next,const bool bear,double &frontier)
  {
   frontier=NA_D;
   int ps=PeriodSeconds(tf);
   if(from<=0 || next<=from || ps<=0) return false;
   if(next-from<=ps) return true;                       // adjacent bars: no raw child can exist
   MqlRates raw132[]; ArraySetAsSeries(raw132,false);
   int n132=CopyRates(symbol,tf,from,next,raw132);
   if(n132<2 || raw132[0].time!=from || raw132[n132-1].time!=next) return false;   // incomplete history
   datetime last132=from;
   for(int j132=1;j132<n132-1;j132++)                  // strictly between candle i and the next kept bar
     {
      if(raw132[j132].time<=last132 || raw132[j132].time>=next ||
         !MathIsValidNumber(raw132[j132].high) || !MathIsValidNumber(raw132[j132].low) ||
         raw132[j132].low<=0 || raw132[j132].high<raw132[j132].low) return false;
      double p132=bear?raw132[j132].high:raw132[j132].low;
      frontier=IsNa(frontier)?p132:(bear?MathMax(frontier,p132):MathMin(frontier,p132));
      last132=raw132[j132].time;
     }
   return true;
  }
//130 Exactly half touched is VALID. Only more than half is invalid.
// Tiny numeric tolerance addresses binary price rounding, not an extra point.
//132 TRULY untouched part only: the frontier price itself WAS traded by a later candle, so when the
// wick is reached the box starts ONE price point beyond the frontier (bear: frontier+_Point | bull:
// frontier-_Point). An unreached wick keeps the body edge. This also makes any later candle whose
// extreme defines the frontier (typically the DP order-block candle) geometrically DISTINCT from the
// MPL by >= 1 price point (I19 user unit), instead of sharing the frontier price (glued DP/MPL).
// The 50% validity test is unchanged and still measured at the real frontier.
bool Ts130MplBounds(const bool bear,const double topBody,const double bottomBody,const double hi,const double lo,const double frontier,double &top,double &bottom)
  {
   top=NA_D;bottom=NA_D;
   if(IsNa(frontier) || !MathIsValidNumber(frontier) || !MathIsValidNumber(topBody) ||
      !MathIsValidNumber(bottomBody) || !MathIsValidNumber(hi) || !MathIsValidNumber(lo)) return false;
   double wick=bear?hi-topBody:bottomBody-lo;
   if(wick<=0) return false;
   double eps130=MathMax(0.0000000001,_Point*0.00000001);
   if(bear ? frontier>topBody+0.5*wick+eps130 : frontier<bottomBody-0.5*wick-eps130) return false;
   bool reached132=bear?frontier>=topBody-eps130:frontier<=bottomBody+eps130;
   top=bear?hi:(reached132?NormalizeDouble(frontier-_Point,_Digits):bottomBody);
   bottom=bear?(reached132?NormalizeDouble(frontier+_Point,_Digits):topBody):lo;
   return top>bottom;
  }
bool CTsmcEngine::MplCandidate43(int i,int xB,int brk,bool isBear,bool mplBear,double lim,CPool *pA,CPool *pR,double &suf[],bool needPivot,double &t,double &b)
  {
   t=NA_D; b=NA_D;
   double bt=MathMax(O[i],C[i]), bb=MathMin(O[i],C[i]);
   double body=bt-bb, wick=mplBear?H[i]-bt:bb-L[i];
   double range42=H[i]-L[i];
   bool doji42=range42>0 && body<=0.10*range42;
   if(!(wick>0 && wick>=st.wickR*body && (!doji42 || wick>=2.0*body))) return false;
   double pc=mplBear?H[i-1]:L[i-1];
   bool pcPiv=false;
   if(i>=3)
     {
      if(mplBear) pcPiv=H[i-1]>H[i-2] && H[i-1]>=H[i-3];
      else       pcPiv=L[i-1]<L[i-2] && L[i-1]<=L[i-3];
     }
   bool grab=pcPiv && (mplBear?(pc<H[i] && C[i]<pc):(pc>L[i] && C[i]>pc));
   if(!grab) grab=SwGrab(pA,i,mplBear) || SwGrab(pR,i,mplBear);
   if(!grab) grab=CandlePivGrab92(i,mplBear,200); //92 untouched older candle pivot (3.20 generalized)
   if(!grab) return false;
   //130 Do not use the compacted effective-bar suffix for wick penetration:
   // inside candles can still physically touch this shadow. Missing raw history
   // rejects only this MPL candidate; it cannot manufacture an untouched box.
   double m=NA_D;
   //132 frontier over raw (i,brk] = effective suffix (i,brk] (+) raw inside children of candle i.
   // suf[] matches this candidate wick direction; brk is the current CLOSED bar (no lookahead).
   if(i<0 || i<xB || brk<=i || brk>=ArraySize(T) || i+1-xB>=ArraySize(suf)) return false;
   double child132=NA_D;
   if(!Ts132MplChildFrontier(_Symbol,tf,T[i],T[i+1],mplBear,child132)) return false;
   m=suf[i+1-xB];
   if(!IsNa(child132)) m=IsNa(m)?child132:(mplBear?MathMax(m,child132):MathMin(m,child132));
   if(IsNa(m)) return false;
   if(needPivot)
     {
      int r=i+1; while(r<=brk && H[r]<=H[i] && L[r]>=L[i]) r++;
      if(r<=brk && !(mplBear?H[r]<H[i]:L[r]>L[i])) return false;
     }
   double mt=NA_D,mb=NA_D;
   if(!Ts130MplBounds(mplBear,bt,bb,H[i],L[i],m,mt,mb)) return false;
   if(!(IsNa(lim) || (mplBear?mb>lim:mt<lim))) return false;
   t=mt; b=mb; return true;
  }
//43 Candidate ordering: full untouched EX first; then native IFC, either the
// candidate is the right sweep or it is the left mother of the next effective bar.
// Confirmed terminal extreme MPL uses the opposite wick-side orientation; all other candidates retain trend orientation.
bool CTsmcEngine::ExCandidate43(int i,int xB,int brk,bool isBear,double lim,int limB,double &suf[],bool allowProv,double &t,double &b,int &origin,bool &provisional)
  {
   t=NA_D; b=NA_D; origin=NA_I; provisional=false;
   int j=ObJ(i,brk,isBear,suf,xB,allowProv);
   if(j!=NA_I && LimOk(i,j,isBear,lim,limB))
     {
      // A directional sweep of the entire candle belongs to IFC, not full-candle EX.
      bool sweep=isBear?H[j]>H[i]:L[j]<L[i];
      if(!sweep)
        {
         t=H[i]; b=L[i]; origin=i;
         provisional=allowProv && j==brk;
         return true;
        }
     }
   if(IfcExtreme354(i,brk,isBear,lim,limB,t,b,origin)) return true;
   int right=i+1;
   while(right<=brk && H[right]<=H[i] && L[right]>=L[i]) right++;
   if(right<=brk)
     {
      double it,ib; int mother;
      if(IfcExtreme354(right,brk,isBear,lim,limB,it,ib,mother) && mother==i)
        { t=it; b=ib; origin=mother; return true; }
     }
   t=NA_D; b=NA_D; origin=NA_I; return false;
  }
//43 Explicit user sequence; doji42 retained; no thickness filter introduced.
int CTsmcEngine::FindPOI(int xB,int brk,bool isBear,double lim,int limB,CPool *pA,CPool *pR,double &zt,double &zb,int &zbr,int lastB)
  {
   zt=NA_D; zb=NA_D; zbr=NA_I; fpProv=false;
   if(xB==NA_I || xB>=brk || cur-xB>=4900 || xB<1) return 0;
   double suf[],sufOpp[]; BuildSuf(xB,brk,isBear,suf); BuildSuf(xB,brk,!isBear,sufOpp);
   // Ordered selection: at each candle test EX first, then valid untouched-wick MPL (including the confirmed extreme), then continue chronologically.
   int anchor=xB;
   int iEnd=brk-1;
   double t=NA_D,b=NA_D; int origin=NA_I;
   bool provisional=false;
   for(int i=anchor;i<=iEnd;i++)
     {
      bool anchorCandle=(i==anchor);
      if(ExCandidate43(i,xB,brk,isBear,lim,limB,suf,anchorCandle,t,b,origin,provisional))
        {
         zt=t;zb=b;zbr=(origin!=NA_I)?origin:i;fpProv=provisional;
         return 1;
        }
      bool extremeMpl=(lastB>=xB && i==lastB);
      bool mplBear=extremeMpl?!isBear:isBear;
      bool mplOk=false;
      if(mplBear==isBear) mplOk=MplCandidate43(i,xB,brk,isBear,mplBear,lim,pA,pR,suf,true,t,b);
      else                mplOk=MplCandidate43(i,xB,brk,isBear,mplBear,lim,pA,pR,sufOpp,true,t,b);
      if(mplOk)
        {
         zt=t;zb=b;zbr=i;fpProv=false;
         return 2;
        }
     }
   return 0;
  }
//64 Strict real-price separation helper. Since70 applied to ENG only; DP may overlap EX/MPL.
// No pip epsilon, time-overlap exception, layer priority, clipping or box displacement.
bool CTsmcEngine::PoiGapClear64(const double top,const double bot)
  {
   if(IsNa(top) || IsNa(bot) || top<bot) return false;
   double zt132=NA_D,zb132=NA_D; //132 ENG-only: contact-inclusive (v131) MPL edge, ENG behavior unchanged
   if(ZoneLegacy132(zt132,zb132) && !(top<zb132 || bot>zt132)) return false;
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *peer=gapPeer64[q]!=NULL?gapPeer64[q]:fPeer[q];
      if(peer==NULL || peer==GetPointer(this) || peer.tf!=tf || !peer.zOn
         || IsNa(peer.zTop) || IsNa(peer.zBot) || peer.zTop<=peer.zBot) continue;
      double pt132=NA_D,pb132=NA_D;
      if(!peer.ZoneLegacy132(pt132,pb132)) continue;
      if(!(top<pb132 || bot>pt132)) return false;
     }
   return true;
  }
//132 see declaration. EX zones and untouched-wick MPL zones are returned unchanged.
bool CTsmcEngine::ZoneLegacy132(double &top,double &bot)
  {
   top=NA_D; bot=NA_D;
   if(!zOn || IsNa(zTop) || IsNa(zBot) || zTop<=zBot) return false;
   top=zTop; bot=zBot;
   if(zTyp!=2 || (zDir!=1 && zDir!=-1) || zZB<0 || zZB>=ArraySize(O) || zZB>=ArraySize(C)) return true;
   double eps=_Point*1.0e-7;
   if(zDir==-1)
     {
      double body=MathMax(O[zZB],C[zZB]);
      if(zBot>body+eps) bot=NormalizeDouble(zBot-_Point,_Digits);   // bottom = frontier+1pt -> frontier
     }
   else
     {
      double body=MathMin(O[zZB],C[zZB]);
      if(zTop<body-eps) top=NormalizeDouble(zTop+_Point,_Digits);   // top = frontier-1pt -> frontier
     }
   return true;
  }
// 8.6 ENG: نزدیک‌ترین سوینگ تاچ‌نشده به اکستریم، بین ناحیه و IDM
void CTsmcEngine::FindENG(CPool *pl,int afterBar,double edge,double idm,int idmBar,bool isBear,double &bp,int &bb)
  {
   bp=NA_D; bb=NA_I;
   // ENG is subordinate to a confirmed IDM: it must be born strictly
   // after EX/MPL and strictly before the selected IDM swing.
   if(IsNa(idm) || IsNa(edge) || afterBar==NA_I || idmBar==NA_I ||
      cur-afterBar>=4900 || afterBar>=idmBar || idmBar>=cur) return;
   double suf[]; BuildSuf(afterBar,cur,isBear,suf);
   int seen=0;
   for(int i=pl.Size()-1; i>=0; i--)
     {
      int b=pl.b[i];
      if(cur-b>4900 || seen>400) break;
      seen++;
      // Pool may contain swings newer than IDM; they are not eligible ENG.
      if(b<=afterBar || b>=idmBar) continue;
      double run=suf[b+1-afterBar];
      double p=pl.p[i];
      bool between=isBear?(p>idm && p<edge):(p<idm && p>edge);
      bool fresh=IsNa(run) || (isBear?run<p:run>p);
      if(between && fresh && b!=idmBar && PoiGapClear64(p,p) && !InOneCandle(b,p,isBear,cur))   // 2.75
         if(IsNa(bp) || (isBear?p>bp:p<bp)) { bp=p; bb=b; }
     }
   //--- ۴.۲۷ سوینگ‌های جاافتاده از استخرها، از روی کندل‌ها
   int lastB=(idmBar==NA_I)?cur-1:MathMin(idmBar,cur-1);
   for(int b=afterBar+1; b<=lastB-1; b++)
     {
      if(b<1) continue;
      bool inPrev=H[b]<=H[b-1] && L[b]>=L[b-1];
      if(inPrev) continue;
      double pv=isBear?H[b]:L[b];
      bool leftOk=isBear?pv>H[b-1]:pv<L[b-1];
      int r=b+1;
      //--- 2.54 سقف/کف برابر (دابل تاپ/باتم) = همان سوینگ؛ از روی آن عبور می‌شود
      while(r<cur && ((H[r]<=H[b] && L[r]>=L[b]) || (isBear?H[r]==pv:L[r]==pv))) r++;
      bool rightOk=r<cur && (isBear?pv>H[r]:pv<L[r]);
      if(leftOk && rightOk)
        {
         double run=suf[b+1-afterBar];
         bool between=isBear?(pv>idm && pv<edge):(pv<idm && pv>edge);
         bool fresh=IsNa(run) || (isBear?run<pv:run>pv);
         if(between && fresh && b!=idmBar && PoiGapClear64(pv,pv) && !InOneCandle(b,pv,isBear,cur))   // 2.75
            if(IsNa(bp) || (isBear?pv>bp:pv<bp)) { bp=pv; bb=b; }
        }
     }
  }
// ۴.۱۴ فهرست سوینگ‌ها با محدوده: اکستریم تا مبدأ لگ چپ
void CTsmcEngine::SwList(CPool *pl,int fromB,bool isBear,int &lB[],double &lT[],double &lD[],double &lP[])
  {
   for(int k=pl.Size()-1; k>=0; k--)
     {
      int sb=pl.b[k];
      if(sb<fromB-500 || cur-sb>4900) break;
      if(sb<fromB) continue;
      double p=pl.p[k];
      double o=isBear?L[sb]:H[sb];
      for(int q=sb-1; q>=MathMax(sb-500,1); q--)
        {
         if(cur-q>4900) break;
         if(isBear?H[q]>p:L[q]<p) break;
         o=isBear?MathMin(o,L[q]):MathMax(o,H[q]);
        }
      ArrPushI(lB,sb); ArrPushD(lT,MathMax(p,o)); ArrPushD(lD,MathMin(p,o)); ArrPushD(lP,p);
     }
  }
// ۴.۲۸ شرط ②: نیمی از کندل درون محدوده یک سوینگ سمت چپ (به‌جز سوینگ خود IDM)
bool CTsmcEngine::InSwL(int i,double hi,double lo,bool isBear,int idB,double idm,int &lB[],double &lT[],double &lD[],double &lP[])
  {
   double ci=hi-lo;
   if(ci<=0) return false;
   for(int k=0; k<ArraySize(lB); k++)
     {
      int sq=lB[k];
      if(sq<=i+30)
        {
         double p=lP[k];
         bool idmSw=idB!=NA_I && sq>=idB && (isBear?p>=idm:p<=idm);
         if(!idmSw && MathMin(hi,lT[k])-MathMax(lo,lD[k])>=0.5*ci) return true;
        }
     }
   return false;
  }
// ۴.۳ نزدیک‌ترین سوینگ قبل از IDM که سطح IDM به محدوده (پایه) آن نفوذ کرده
void CTsmcEngine::ForbSw1(CPool *pl,int idB,double idm,bool isBear,double &fp,double &fz,int &fs)
  {
   fp=NA_D; fz=NA_D; fs=NA_I;
   if(idB==NA_I || IsNa(idm)) return;
   for(int k=pl.Size()-1; k>=0; k--)
     {
      int sb=pl.b[k];
      if(sb<idB-800) break;
      if(sb<idB-300) continue;
      if(sb<idB && k<ArraySize(pl.z))
        {
         double p=pl.p[k], z=pl.z[k];
         if(g_dpPre)   // 14.21 دامنه سوینگ فقط تا پایه‌ی پیش از خودش (نه تا کف/سقف بعد از سوینگ)
           {
            double o=isBear?L[sb]:H[sb];
            for(int q=sb-1; q>=MathMax(sb-500,1); q--)
              {
               if(isBear?H[q]>p:L[q]<p) break;
               o=isBear?MathMin(o,L[q]):MathMax(o,H[q]);
              }
            z=o;
           }
         bool contains=isBear?(z<=idm && p>=idm):(z>=idm && p<=idm);
         if(contains) { fp=p; fz=z; fs=sb; return; }
        }
     }
  }
// ۴.۱۰ هر سوینگ ساختار که IDM درون محدوده‌اش است → ممنوع
void CTsmcEngine::ForbList(CPool *pl,int xFrom,int idB,double idm,bool isBear,double &lt[],double &lb[])
  {
   if(idB==NA_I || IsNa(idm)) return;
   for(int k=pl.Size()-1; k>=0; k--)
     {
      int sb=pl.b[k];
      if(sb<=xFrom-500 || cur-sb>4900) break;
      if(sb<=xFrom) continue;
      if(sb<idB)
        {
         double p=pl.p[k];
         double o=isBear?L[sb]:H[sb];
         for(int q=sb-1; q>=MathMax(sb-500,1); q--)
           {
            if(cur-q>4900) break;
            if(isBear?H[q]>p:L[q]<p) break;
            o=isBear?MathMin(o,L[q]):MathMax(o,H[q]);
           }
         double tp=MathMax(p,o), bo=MathMin(p,o);
         if(bo<=idm && tp>=idm) { ArrPushD(lt,tp); ArrPushD(lb,bo); }
        }
     }
  }
bool CTsmcEngine::ForbIn(double bt,double bb,double &lt[],double &lb[])
  {
   for(int k=0; k<ArraySize(lt); k++)
      if(MathMin(bt,lt[k])-MathMax(bb,lb[k])>=0.5*(bt-bb)) return true;
   return false;
  }
//134 USER RULE: within one structure layer, DP must be strictly separated from its own EX/MPL by at least
// one MT5 Point. If a DP candidate touches, overlaps, or is closer than the minimum, REJECT DP outright.
// Never trim/move DP edges and never let it overwrite the independent EX/MPL source. Other layers remain independent.
bool CTsmcEngine::PoiGapDp134(const int cnd,const bool isBear,double &bt,double &bb)
  {
   if(!zOn || IsNa(zTop) || IsNa(zBot) || zTop<=zBot || zDir!=(isBear?-1:1)) return true;
   double gap=TSMC_POI_GAP_POINTS134*_Point, eps=_Point*1.0e-7;
   // Interval-to-interval distance, independent of orientation. Overlap => 0.
   double sep=0.0;
   if(bb>zTop) sep=bb-zTop;
   else if(bt<zBot) sep=zBot-bt;
   bool clear=(sep+eps>=gap);
   if(!clear && TsLogAllowed(2,534))
      PrintFormat("TrueSMC POI134_GAP_REJECT | tf=%s dir=%d dpSource=%s dp=[%.8f-%.8f] zone=%s[%.8f-%.8f] separation=%.8f need=%.8f action=REJECT_DP_KEEP_EX_OR_MPL",
                  tfNm,isBear?-1:1,(cnd>=0 && cnd<ArraySize(T))?Tm(cnd):"-",bb,bt,zTyp==1?"EX":"MPL",zBot,zTop,sep,gap);
   return clear;
  }
// 8.7 DP — نزدیک‌ترین اوردربلاک معتبر تاچ‌نشده به IDM، بین (ENG یا اکستریم) و IDM
// I19 a failed/touched DP does not revive after IDM moves again within the same POI leg.
void CTsmcEngine::DpGapContext19()
  {
   if(dGapOrigin19==zXB && dGapDir19==zDir) return;
   ArrayResize(dGapTop19,0);ArrayResize(dGapBot19,0);dGapOrigin19=zXB;dGapDir19=zDir;
  }
bool CTsmcEngine::DpGapBlocked19(const double top,const double bot)
  {
   for(int k=0;k<ArraySize(dGapTop19);k++) if(top==dGapTop19[k] && bot==dGapBot19[k]) return true;
   return false;
  }
void CTsmcEngine::DpGapRemember19(const double top,const double bot,const int b,const double idm)
  {
   if(IsNa(top) || IsNa(bot) || top<=bot || DpGapBlocked19(top,bot)) return;
   int n=ArraySize(dGapTop19);ArrayResize(dGapTop19,n+1);ArrayResize(dGapBot19,n+1);dGapTop19[n]=top;dGapBot19[n]=bot;
   if(TsLogAllowed(1,525)) PrintFormat("TrueSMC I19_DP_FAILED | tf=%s minor=%d subminor=%d bar=%d sourceBar=%d direction=%d IDM=%.8f top=%.8f bot=%.8f minGap=%.8f state=TOUCHED_FAILED reason=IDM_DP_LESS_THAN_ONE_PRICE_POINT",tfNm,(int)isMin,(int)(isMin && srcP!=NULL && srcP.isMin),cur,b,zDir,idm,top,bot,_Point);
  }
void CTsmcEngine::DpGapCheck19(const int i)
  {
   if(!dOn || IsNa(idLvl) || (zDir!=1 && zDir!=-1)) return;
   if(TsDpGapClear19(idLvl,dTop,dBot,zDir==-1,_Point) && !DpGapBlocked19(dTop,dBot)) return;
   DpGapRemember19(dTop,dBot,dX,idLvl);
   ZoneEnd(dBox,st.txtDP,"Failed IDM/DP");dBox.r="";dBox.t="";
   dTch=true;dTB=i;dOn=false;dBorn=NA_I;dScan=false;
  }
void CTsmcEngine::FindDP(int xFrom,double U,double idm,int idB,bool isBear,bool strict,int startI,CPool *pA,CPool *pR,double &dt,double &db,int &dB)
  {
   dt=NA_D; db=NA_D; dB=NA_I;
   double best=NA_D;
   if(!strict) startI=xFrom+1; //68 full-domain lastresort check, including suffix bounds
   if(xFrom==NA_I || IsNa(U) || IsNa(idm) || cur-xFrom>=1500 || MathMax(xFrom+1,startI)>cur-1) return;
   int xb=MathMax(xFrom,MathMax(xFrom+1,startI)-2);
   double suf[]; BuildSuf(xb,cur,isBear,suf);
   //--- 2.50 کش: فهرست‌ها فقط با تغییر استخر/IDM/مبدأ دوباره ساخته می‌شوند
   if(!(dcOk && dcX==xFrom && dcIB==idB && dcI==idm && dcBe==isBear && dcVA==pA.ver && dcVR==pR.ver && dcSA==pA.Size() && dcSR==pR.Size()))
     {
      ArrayResize(dcFt,0); ArrayResize(dcFb,0);
      ForbList(pA,xFrom,idB,idm,isBear,dcFt,dcFb);
      ForbList(pR,xFrom,idB,idm,isBear,dcFt,dcFb);
      ArrayResize(dcLB,0); ArrayResize(dcLT,0); ArrayResize(dcLD,0); ArrayResize(dcLP,0);
      SwList(pA,xFrom+1,isBear,dcLB,dcLT,dcLD,dcLP);   // 1.11 فقط سوینگ‌های داخل لگ ساختار
      SwList(pR,xFrom+1,isBear,dcLB,dcLT,dcLD,dcLP);
      ForbSw1(pA,idB,idm,isBear,dcPa,dcZa,dcSa);
      ForbSw1(pR,idB,idm,isBear,dcPr,dcZr,dcSr);
      dcOk=true; dcX=xFrom; dcIB=idB; dcI=idm; dcBe=isBear; dcVA=pA.ver; dcVR=pR.ver; dcSA=pA.Size(); dcSR=pR.Size();
     }
   //68 Temporal ownership replaces the old50%price/30bar proxy. Fallback MUST see whole source leg.
   int touchLeft68=NA_I,touchPivot68=NA_I;
   bool hasDirect68=false; //72 recomputed per candidate using BOTH full swing intervals
   dcLegV69=dpLegVer69; // includes OPPOSITE formed legs, not only completed candidate pools
   DpTouchScan94(idB,idm,isBear); //94 DP never in the swing DIRECTLY touched by the IDM (major/.i/.ii)
   int bestClass68=2;
   int st0=MathMax(xFrom+1,strict?startI:xFrom+1);
   int ref=st0-1;
   //--- ۴.۱۸ کندل مادر
   for(int b=ref-1; b>=MathMax(ref-100,xFrom); b--)
     { if(H[ref]<=H[b] && L[ref]>=L[b]) ref=b; else break; }
   int gB=NA_I; double gD=NA_D; string gWhy="";      // 2.49 عیب‌یابی
   //--- 3.01 اولین سوینگ مقابل بعد از کندل اکستریم (نزولی: سقف) — DP قبل از آن = همان سوینگ اکستریم → رد
   int fSw=INT_MAX;
   if(dpExChk)
     {
      if(isMin) { for(int b=xFrom+1; b<=cur-1; b++) if(Piv(b,isBear)) { fSw=b; break; } }
      else
         for(int pass=0; pass<2; pass++)
           {
            CPool *pl=isBear?((pass==0)?GetPointer(sh):GetPointer(rsh)):((pass==0)?GetPointer(sl):GetPointer(rsl));
            for(int k=pl.Size()-1; k>=0 && k>=pl.Size()-150; k--) { int b=pl.b[k]; if(b>xFrom && b<fSw) fSw=b; }
           }
     }
   for(int i=st0; i<=cur-1; i++)
     {
      if(i<2) continue;
      bool inside=H[i]<=H[ref] && L[i]>=L[ref];
      if(inside) continue;
      int prevRef=ref;
      ref=i;
      bool prevIn=H[i-1]<=H[i-2] && L[i-1]>=L[i-2];
      bool c1=!prevIn && (isBear?(H[i]>H[i-1] && C[i]<H[i-1]):(L[i]<L[i-1] && C[i]>L[i-1]));
      for(int opt=0; opt<=1; opt++)
        {
         double bt=NA_D,bb=NA_D; bool ok=false;
         if(opt==0)
           {
            int jj=ObJ(i,cur,isBear,suf,xb);
            if(jj!=NA_I) { ObZone(i,jj,isBear,bt,bb); ok=true; }   // 2.88 IFC برای DP هم
           }
         else if(c1 && prevRef==i-1 && i-1>xFrom && i-1>=xb && !ObValid(i,cur,isBear,suf,xb) &&
                 (ObValid(i-1,cur,isBear,suf,xb) ||
                  //--- 14.42 باگ ۲: IFC — کندل راست i سایه کندل چپ i-1 را گرب کرد (c1)، زیر همان سقف/کف Close داد و کل کندل چپ را انگولف کرد؛
                  //    ناحیه = کل کندل چپ + سایه کندل راست؛ تا کندل جاری تاچ نشده باشد
                  ((isBear?L[i]<=L[i-1]:H[i]>=H[i-1]) && i+1<=cur &&
                   !(isBear?suf[i+1-xb]>=L[i-1]:suf[i+1-xb]<=H[i-1]))))
           {
            bt=isBear?H[i]:H[i-1];
            bb=isBear?L[i-1]:L[i];
            ok=true;
           }
         if(!ok) continue;
         bool inRange=isBear?(bb>=idm && bt<=U):(bt<=idm && bb>=U); // I19 equality is classified FAILED below, never selected
         int cnd=(opt==1)?i-1:i;
         bool touched68=DpSwingOverlap72(cnd,idB,isBear,touchLeft68,touchPivot68);
         hasDirect68=touched68;
         bool forb=strict && touched68;
         bool c2=(c1 || opt==1)?true:InSwL(i,bt,bb,isBear,idB,idm,dcLB,dcLT,dcLD,dcLP);
         //--- 2.49 عیب‌یابی: نزدیک‌ترین OB معتبر (طرف درست IDM) با دلیل‌های رد
         if(st.debug && opt==0 && (isBear?bb>idm:bt<idm))
           {
            double d0=isBear?bb-idm:idm-bt;
            if(IsNa(gD) || d0<gD)
              {
               gD=d0; gB=i;
               gWhy=StringFormat("%s%s%s%s",inRange?"":"خارج محدوده (لبه "+DoubleToString(isBear?bt:bb,_Digits)+" از ENG/اکستریم "+DoubleToString(U,_Digits)+" گذشته) ",
                                 forb?"DP72: همپوشانی/لمس زمانی سوینگ DP و سوینگ IDM؛ فقط آخرین گزینه ":"",
                                 (c1||c2)?"":"نه شرط ① (گرب کندل قبل) نه شرط ② (۵۰٪ درون سوینگ چپ) ","");
              }
           }
         bool sameSw=dpExChk && cnd<fSw;   // 3.01 هم‌سوینگ با اکستریم
         if(st.debug && sameSw && opt==0 && inRange && !forb && (c1 || c2) && gB!=i)
            /*P294*/{if(TsLogAllowed(2,261)) PrintFormat("%s[%s] 3.01 کاندید DP کندل %s با اکستریم کندل %s در یک سوینگ است → رد (فقط اکستریم)",st.tag,Tm(cur),Tm(cnd),Tm(xFrom));}
         if(inRange && !forb && (c1 || c2) && !sameSw)
           {
            if(!PoiGapDp134(cnd,isBear,bt,bb)) continue; //134 DP vs same-layer EX/MPL >= 1 price point; resolved explicitly, logged
            if(!TsDpGapClear19(idm,bt,bb,isBear,_Point)) { DpGapRemember19(bt,bb,cnd,idm); continue; }
            if(DpGapBlocked19(bt,bb)) continue; //70 DP may overlap EX/MPL (user chose indicator parity); failed IDM/DP remains blocked
            double d=isBear?bb-idm:idm-bt;
            int cls68=touched68?1:0;
            if(IsNa(best) || cls68<bestClass68 || (cls68==bestClass68 && (d<best || (d==best && opt==1 && dB==i-1))))
              { bestClass68=cls68;best=d; dt=bt; db=bb; dB=(opt==1)?i-1:i; }
           }
        }
     }
   if(st.debug && gB!=NA_I && gB!=dB && gB!=dgK && gWhy!="")
     {
      dgK=gB;
      /*P294*/{if(TsLogAllowed(2,262)) PrintFormat("%s[%s] DP %s: نزدیک‌ترین OB به IDM کندل %s (%s–%s) رد شد → %s",st.tag,Tm(cur),strict?"سخت‌گیر":"ناچاری",Tm(gB),
                  DoubleToString(L[gB],_Digits),DoubleToString(H[gB],_Digits),gWhy);}
     }
   if(dB!=NA_I) hasDirect68=DpSwingOverlap72(dB,idB,isBear,touchLeft68,touchPivot68);
   if(st.debug && dB!=NA_I && dpTouchPiv94!=NA_I && TsLogAllowed(2,266)) PrintFormat("TrueSMC DP94_TOUCHED_SWING | owner=%s tf=%d minor=%d bear=%d idmBar=%d touchedPivot=%d touchedLeft=%d sourceBar=%d strict=%d rule=NEXT_HIGHER_SWING",st.tag,(int)tf,(int)isMin,(int)isBear,idB,dpTouchPiv94,dpTouchL94,dB,(int)strict);
   if(st.debug && dB!=NA_I && TsLogAllowed(2,266)) PrintFormat("TrueSMC DP75_SELECT | owner=%s tf=%d minor=%d bear=%d strict=%d sourceBar=%d idmBar=%d overlap=%d idSwingLeft=%d idSwingRight=%d lastResort=%d",st.tag,(int)tf,(int)isMin,(int)isBear,(int)strict,dB,idB,(int)hasDirect68,touchLeft68,touchPivot68,(int)hasDirect68);
   dpTouchOn94=false; //94 extension never leaks to any other caller

  }

//+------------------------------------------------------------------+
//| [8.5] چرخه عمر ناحیه، ENG و DP                                     |
//+------------------------------------------------------------------+
void CTsmcEngine::Layer3(const int i)
  {
   double high=H[i],low=L[i];
   bool engRetired24=false;
   if(zOn && EngSourceTouched24(i)) engRetired24=EngRetire24(egTB24);
   bool brkUp=evBullBOS || evBullCH;
   bool brkDn=evBearBOS || evBearCH;
   if(!(brkUp || brkDn)) { DpGapContext19(); DpGapCheck19(i); } // fixed and searching DP, after current IDM update

   //--- 8.5.1 فاز B: ناحیه ثابت — Failed / تاچ / امتداد
   if(zOn && !zSrch && i>zB0)
     {
      bool failed=(zDir==-1)?high>zTop:low<zBot;
      if(failed)
        {
         if(!zTch) BoxSetRight(zBox,i);
         zOn=false;
         if(eOn && !eTch) EngClose(i,(zDir==-1)?high>=eLvl:low<=eLvl);   // 2.55
         eOn=false;
        }
      else if(!zTch)
        {
         BoxSetRight(zBox,i);
         if((zDir==-1)?high>=zBot:low<=zTop) { zTch=true; zTB=i; }
        }
     }
   if(eOn && !zSrch && i>zB0 && !eTch)
     {
      SetX2(eLine,i,eLvl);
      TextSetBar(eLbl,(int)MathRound((eLineB1+i)/2.0),eLvl);
      if((zDir==-1)?high>=eLvl:low<=eLvl) { eTch=true; eTB=i; }
     }
   if(dOn && !zSrch && i>zB0)
     {
      bool dFail=(zDir==-1)?high>dTop:low<dBot;
      //96 A DP that fails in its first touching candle WAS touched: keep the drawing as history (like a touched DP).
      if(dFail) { if(!dTch) {BoxSetRight(dBox,i); if(draw) {HistoryKeep32(dBox.r);HistoryKeep32(dBox.t);}} dOn=false; dBorn=NA_I; }
      else if(!dTch)
        {
         BoxSetRight(dBox,i);
         if((zDir==-1)?high>=dBot:low<=dTop) { dTch=true; dTB=i; }
        }
     }

   //--- 8.5.2 شکست ماژور: پایان ناحیه/ENG/DP قبلی، شروع جستجوی لگ جدید
   if(brkUp || brkDn)
     {
      // A touched POI is no longer the active leg extreme. Remove its chart object
      // before starting the next leg; otherwise its old EX label survives as if current.
      if(zBox.r!="") { if(zTch) BoxDel(zBox); else ZoneEnd(zBox,zTyp==1?st.txtEX:"MPL","شکست"); }
      if(eOn && !eTch) EngClose(i,(zDir==-1)?high>=eLvl:low<=eLvl);   // 2.55
      if(dOn && !dTch) ZoneEnd(dBox,st.txtDP,"شکست");
      zOn=false; zBorn=NA_I; eOn=false; dOn=false; dBorn=NA_I;
      zSrch=true; zDir=brkDn?-1:1; zXB=brkDn?mHBar:mLBar; zNoEx=false; zFix=false;
     }
   //--- ۴.۱۶ دیتای ناقص: ساختار بدون هیچ شکستی → بدون اکستریم، فقط DP
   else if(!zSrch && zDir==0 && mTrend!=0 && (mTrend==1?mLBar:mHBar)!=NA_I)
     {
      zSrch=true; zDir=mTrend; zXB=(mTrend==1)?mLBar:mHBar; zZB=zXB; zNoEx=true;
     }

   DpGapContext19(); // new structural POI leg only; never reset on ordinary IDM replacement
   //143 A confirmed structural break starts the new EX/MPL search immediately; do not wait for the later IDM gate.
   // The endpoint candle (e.g. 02:30) becomes testable only when its swing/IDM
   // confirmation arrives later (e.g. 03:00). Search once more on that confirmation
   // bar before closing the leg; otherwise its wick can never qualify as MPL.
   bool legFinal=(evIDM && ((zDir==1 && mTrend==1 && mHOn) || (zDir==-1 && mTrend==-1 && mLOn)));
   bool legOpen=(brkUp||brkDn)||legFinal||((zDir==-1)?(mTrend==-1 && !mLOn):(zDir==1)?(mTrend==1 && !mHOn):false);
   if(zSrch && legOpen)
     {
      bool isBear=zDir==-1;
      bool touchedNow=zOn && (isBear?high>=zBot:low<=zTop);
      //--- 2.85 اکستریم موقت: کندل بعد آمد و تاچ نکرد → یک‌بار بازبینی سخت‌گیر
      bool reval=zProv && zOn && i>zProvJ && !touchedNow;
      if(zProv && i>zProvJ) zProv=false;
      bool idChg=IsNa(zLimP)?!IsNa(idLvl):(IsNa(idLvl) || idLvl!=zLimP);
      zLimP=idLvl;
      bool zChg=false;
      //--- 8.5.3 فاز A: ناحیه
      if(zNoEx) zChg=idChg;
      // A touch is NOT a lock: the prescribed sequence must re-check the touched
      // extreme for MPL, then continue to the next eligible candle if invalid.
      // Re-evaluate POI on every closed bar while this structural leg is open.
      else
        {
         zChg=true;
         double t1,b1; int br1;
         int lastB=(exBar!=NA_I && exBar>=zXB)?exBar:-1;   // 2.44 بازه کف تا سقف ساختار
         int ty=FindPOI(zXB,i,isBear,idLvl,idBar,isBear?GetPointer(sh):GetPointer(sl),isBear?GetPointer(rsh):GetPointer(rsl),t1,b1,br1,lastB);
         int zKey=(ty>0)?br1:-1;
         if((brkUp||brkDn||legFinal) && TsLogAllowed(1,543))
            PrintFormat("TrueSMC S144_POI_LATEST_SELECTION | tf=%s layer=%s at=%s dir=%d legOpen=1 trend=%d idmOn=%d idm=%s start=%s result=%s born=%s top=%.8f bot=%.8f",
                        tfNm,st.tag,Tm(i),zDir,mTrend,(int)(brkDn?mLOn:mHOn),IsNa(idLvl)?"-":DoubleToString(idLvl,_Digits),
                        (zXB>=0 && zXB<ArraySize(T))?Tm(zXB):"-",ty==1?"EX":ty==2?"MPL":"NONE",
                        (br1>=0 && br1<ArraySize(T))?Tm(br1):"-",ty>0?t1:0.0,ty>0?b1:0.0);
         if(st.debug && zKey!=zLogK)
           {
            zLogK=zKey;
            /*P294*/{if(TsLogAllowed(2,264)) PrintFormat("%s[%s] جستجوی ناحیه %s از کندل %s → %s | کندل سقف/کف ساختار: %s",st.tag,Tm(i),isBear?"نزولی":"صعودی",Tm(zXB),
                        ty>0?((ty==1?"EX":"MPL")+" کندل "+Tm(br1)+" ["+DoubleToString(b1,_Digits)+"–"+DoubleToString(t1,_Digits)+"]"):"پیدا نشد",
                        ObWhy(zXB,i,isBear,idLvl,idBar));}   // 2.84
           }
         if(ty>0)
           {
            // 14.224 زمان تولد ناحیه: ناحیه تازه/جابه‌جاشده یا ناحیه‌ای که با IDM جدید دوباره پیدا شد = تولد در همین کندل
            if(!zOn || idChg || zZB!=br1 || zTyp!=ty || zTop!=t1 || zBot!=b1) zBorn=i;
            // 145: recover an active EX/MPL box if chart cleanup removed its
            // rectangle or text but the engine retained stale object-name handles.
            bool poiRectAlive=(zBox.r!="" && ObjectFind(0,zBox.r)>=0);
            bool poiTextAlive=(zBox.t!="" && ObjectFind(0,zBox.t)>=0);
            if(zBox.r=="" || !zOn || !poiRectAlive || !poiTextAlive)
              {
               if(zBox.r!="" && poiRectAlive) ObjectDelete(0,zBox.r);
               if(zBox.t!="" && poiTextAlive) ObjectDelete(0,zBox.t);
               zBox.r=""; zBox.t="";
               BoxNew(zBox,br1,t1,i,b1,ty==1?st.exCol:st.mplCol,ty==1?st.txtEX:"MPL");
              }
            else
              {
               zBox.b1=br1; zBox.top=t1; zBox.b2=i; zBox.bot=b1; BoxPos(zBox);
               if(draw) { ObjectSetInteger(0,zBox.r,OBJPROP_COLOR,ty==1?st.exCol:st.mplCol); ObjectSetString(0,zBox.t,OBJPROP_TEXT,ty==1?st.txtEX:"MPL"); }
              }
            zOn=true; zTop=t1; zBot=b1; zZB=br1; zTyp=ty; zTch=false; zFix=false;
            zProv=(ty==1 && br1==zXB && fpProv); zProvJ=i;   // 2.85
           }
         else if(!zFix)
           {
            if(zOn || zBox.r!="") BoxDel(zBox);
            zOn=false; zBorn=NA_I;
           }
         //--- 2.75 جایگزینی برای اکستریم ثابت‌شده (2.71) پیدا نشد → همان تاچ‌شده می‌ماند
        }
      if(!zChg && !zTch) BoxSetRight(zBox,i);   // 2.75 تاچ‌شده جلو نمی‌رود

      //--- ENG: no new/replacement ENG after the FIRST source EX/MPL touch, all layers.
      bool engAllowed24=zOn && !EngSourceTouched24(i);
      if(!engAllowed24 && eOn) { if(EngRetire24(egTB24)) engRetired24=true; }
      int poolN=isBear?rsh.Size()+sh.Size():rsl.Size()+sl.Size();
      //120 Pools are capped at 300; their size can stay constant when Push replaces
      // the oldest swing. Track each pool version and direction, not just size.
      long verA120=isBear?rsh.ver:rsl.ver;
      long verB120=isBear?sh.ver:sl.ver;
      int dir120=isBear?-1:1;
      bool poolChg=poolN!=ePoolN || verA120!=ePoolVerA120 || verB120!=ePoolVerB120 || dir120!=ePoolDir120;
      ePoolN=poolN; ePoolVerA120=verA120; ePoolVerB120=verB120; ePoolDir120=dir120;
      bool eTouch=eOn && (isBear?high>=eLvl:low<=eLvl);
      bool needE=zChg || idChg || poolChg || eTouch;
      bool eChg=engRetired24;
      double eP=eOn?eLvl:NA_D; int eB=eOn?eBar:NA_I;
      if(needE) { eP=NA_D; eB=NA_I; }
      if(needE && engAllowed24 && !IsNa(idLvl))
        {
         double ep1,ep2; int eb1,eb2;
         double lt132=zTop,lb132=zBot; ZoneLegacy132(lt132,lb132); //132 ENG range uses the v131 contact-inclusive edge
         FindENG(isBear?GetPointer(rsh):GetPointer(rsl),zZB,isBear?lb132:lt132,idLvl,idBar,isBear,ep1,eb1);
         FindENG(isBear?GetPointer(sh):GetPointer(sl),zZB,isBear?lb132:lt132,idLvl,idBar,isBear,ep2,eb2);
         bool use2=!IsNa(ep2) && (IsNa(ep1) || (isBear?ep2>ep1:ep2<ep1));
         eP=use2?ep2:ep1; eB=use2?eb2:eb1;
         if(st.debug && (IsNa(eP)?eOn:(!eOn || eP!=eLvl)))
            /*P294*/{if(TsLogAllowed(2,265)) PrintFormat("[%s] ENG ← %s | لبه ناحیه %s | IDM %s",Tm(i),IsNa(eP)?"-":DoubleToString(eP,_Digits),
                        DoubleToString(isBear?zBot:zTop,_Digits),DoubleToString(idLvl,_Digits));}
        }
      if(!IsNa(eP))
        {
         eChg=!eOn || eP!=eLvl || eB!=eBar;
         if(!eOn || eLine=="")
           {
            eLine=Level(eB,i,eP,st.solid,st.majCol); eLineB1=eB;
            eLbl=Text(eB,i,eP,st.txtENG,isBear,st.majCol);
           }
         else if(draw)
           {
            ObjectMove(0,eLine,0,T[eB],eP); ObjectMove(0,eLine,1,T[i],eP); eLineB1=eB;
            TextSetBar(eLbl,(int)MathRound((eB+i)/2.0),eP);
           }
         eOn=true; eTch=false; eLvl=eP; eBar=eB;
        }
      else if(eOn)
        {
         Del(eLine); Del(eLbl); eLine=""; eLbl=""; eOn=false; eChg=true;
        }

      //--- DP
      double dpT=dOn?dTop:NA_D, dpB=dOn?dBot:NA_D; int dpX=dOn?dX:NA_I;
      bool dTouch=dOn && (isBear?high>=dBot:low<=dTop);
      bool fullD=zChg || idChg || eChg || dTouch || (!dOn && !dScan) || DpRescan69(isBear);
      dpExChk=zOn && !zNoEx;               // 3.01
      if((zOn || zNoEx) && !IsNa(idLvl))
        {
         double U=eOn?eLvl:((zNoEx && !zOn)?(isBear?mH:mL):(isBear?zBot:zTop));
         if(fullD)
           {
            FindDP(zZB,U,idLvl,idBar,isBear,true,zZB+1,isBear?GetPointer(sh):GetPointer(sl),isBear?GetPointer(rsh):GetPointer(rsl),dpT,dpB,dpX);
            dStr=true; dScan=true;
            if(dpX==NA_I)
              {
               FindDP(zZB,U,idLvl,idBar,isBear,false,zZB+1,isBear?GetPointer(sh):GetPointer(sl),isBear?GetPointer(rsh):GetPointer(rsl),dpT,dpB,dpX);
               dStr=false;
              }
           }
         else
           {
            double t4,b4; int x4;
            FindDP(zZB,U,idLvl,idBar,isBear,true,MathMax(zZB+1,i-10),isBear?GetPointer(sh):GetPointer(sl),isBear?GetPointer(rsh):GetPointer(rsl),t4,b4,x4);
            if(x4!=NA_I)
              {
               double dNew=isBear?b4-idLvl:idLvl-t4;
               double dOld=isBear?dpB-idLvl:idLvl-dpT;
               if(dpX==NA_I || !dStr || dNew<dOld) { dpT=t4; dpB=b4; dpX=x4; dStr=true; }
              }
           }
        }
      else { dpX=NA_I; dScan=false; }
      // I19 defense for retained/incremental selections as well as both full FindDP passes.
      // FINAL mandatory gate for both full-search and incremental/retained DP candidates.
      // FindDP's candidate filter alone is insufficient because incremental scans can keep an old x4.
      if(dpX!=NA_I && (!PoiGapDp134(dpX,isBear,dpT,dpB) || !TsDpGapClear19(idLvl,dpT,dpB,isBear,_Point) || DpGapBlocked19(dpT,dpB)))
        { DpGapRemember19(dpT,dpB,dpX,idLvl);dpX=NA_I;dTch=true;dTB=i; }
      //96 Search phase: the current DP was touched in THIS candle and the rescan drops/replaces it.
      // The touched DP is history: end it at this candle, retain it, and detach it so the rescan result
      // (new DP or none) cannot move/delete it (user H1: DP.i 24 Nov 16:00 touched 26 Nov, then vanished).
      if(dTouch && draw && dBox.r!="" && (dpX==NA_I || dpX!=dX || dpT!=dTop || dpB!=dBot))
        { BoxSetRight(dBox,i);HistoryKeep32(dBox.r);HistoryKeep32(dBox.t);dBox.r="";dBox.t=""; }
      if(st.debug && dpX!=NA_I && (!dOn || dpX!=dX))
         /*P294*/{if(TsLogAllowed(2,266)) PrintFormat("[%s] DP کندل %s (%s–%s) %s | IDM %s @ %s",Tm(i),Tm(dpX),DoubleToString(dpB,_Digits),DoubleToString(dpT,_Digits),
                     dStr?"سخت‌گیر":"ناچاری",DoubleToString(idLvl,_Digits),idBar==NA_I?"-":Tm(idBar));}
      if(dpX!=NA_I)
        {
         bool dpChanged=!dOn || dpX!=dX || dpT!=dTop || dpB!=dBot;
         if(dpChanged || idChg) dBorn=i;      // 14.224 IDM جدید = DP دوباره کشف شده             // زمان کشف واقعی DP، نه کندل تاریخی مبدأ باکس
         if(!dOn || dBox.r=="") BoxNew(dBox,dpX,dpT,i,dpB,st.exCol,st.txtDP);
         else { dBox.b1=dpX; dBox.top=dpT; dBox.b2=i; dBox.bot=dpB; BoxPos(dBox); }
         dOn=true; dTch=false; dTop=dpT; dBot=dpB; dX=dpX;
        }
      else if(dOn) { BoxDel(dBox); dOn=false; dBorn=NA_I; }
     }
   //--- 8.5.4 پایان فاز A (IDM تاچ شد) → ناحیه، ENG و DP ثابت می‌شوند
   if(zSrch && (!legOpen || legFinal) && !(brkUp || brkDn))
     {
      zSrch=false; zB0=i;
      bool bear2=zDir==-1;
      if(zOn && !zTch) { BoxSetRight(zBox,i); if(bear2?high>=zBot:low<=zTop) { zTch=true; zTB=i; } }   // 2.71 تاچ‌شده جلو نمی‌رود
      if(dOn && !dTch) { BoxSetRight(dBox,i); if(bear2?high>=dBot:low<=dTop) { dTch=true; dTB=i; } }
      if(eOn && !eTch)                    // 13.41 خط ENG تاچ‌شده دیگر امتداد ندارد
        {
         SetX2(eLine,i,eLvl);
         TextSetBar(eLbl,(int)MathRound((eLineB1+i)/2.0),eLvl);
         if(bear2?high>=eLvl:low<=eLvl) { eTch=true; eTB=i; }
        }
     }
  }
//+------------------------------------------------------------------+

// Capture what this layer actually saw at its scan boundary, not a lossy hash.
void CTsmcEngine::PoiGapCapture64()
  {
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *peer=gapPeer64[q]!=NULL?gapPeer64[q]:fPeer[q];
      gapOn64[q]=peer!=NULL && peer.tf==tf && peer.zOn;
      gapTop64[q]=gapOn64[q]?peer.zTop:NA_D;gapBot64[q]=gapOn64[q]?peer.zBot:NA_D;
     }
   gapCaptured64=true;
  }
//64 Run AFTER all three Steps and parent-priority cleanup, BEFORE snapshots/SCOB/orders.
// Later-layer EX/MPL changes can invalidate earlier-layer retained or new selections.
void CTsmcEngine::PoiGapRefresh64(const int i)
  {
   if(i!=cur) return;
   bool peersChanged=!gapCaptured64;
   for(int q=0;q<3;q++)
     {
      CTsmcEngine *peer=gapPeer64[q]!=NULL?gapPeer64[q]:fPeer[q];bool on=peer!=NULL && peer.tf==tf && peer.zOn;
      if(!gapCaptured64 || on!=gapOn64[q] || (on && (peer.zTop!=gapTop64[q] || peer.zBot!=gapBot64[q]))) peersChanged=true;
     }
   bool bear=zDir==-1;
   bool open=zSrch && ((zDir==-1 && mTrend==-1 && !mLOn) || (zDir==1 && mTrend==1 && !mHOn));
   bool eChanged=eOn && !PoiGapClear64(eLvl,eLvl);
   if(eChanged || (open && !eOn && peersChanged))
     {
      // Touched drawings remain history, never a live entry permission.
      if(eChanged && !eTch) {ObjectDelete(0,eLine);ObjectDelete(0,eLbl);}
      eLine="";eLbl="";eOn=false;
      if(open && zOn && !EngSourceTouched24(i) && !IsNa(idLvl))
        {
         double p1,p2;int b1,b2;
         double lt132=zTop,lb132=zBot; ZoneLegacy132(lt132,lb132); //132 ENG range uses the v131 contact-inclusive edge
         FindENG(bear?GetPointer(rsh):GetPointer(rsl),zZB,bear?lb132:lt132,idLvl,idBar,bear,p1,b1);
         FindENG(bear?GetPointer(sh):GetPointer(sl),zZB,bear?lb132:lt132,idLvl,idBar,bear,p2,b2);
         bool use2=!IsNa(p2) && (IsNa(p1) || (bear?p2>p1:p2<p1));
         double p=use2?p2:p1;int b=use2?b2:b1;
         if(!IsNa(p))
           {
            eLvl=p;eBar=b;eLineB1=b;eTch=false;eOn=true;
            eLine=Level(b,i,p,st.solid,st.majCol);eLbl=Text(b,i,p,st.txtENG,bear,st.majCol);
           }
        }
     }
   bool badD=dOn && (eChanged && (bear?dTop>(eOn?eLvl:zBot):dBot<(eOn?eLvl:zTop))); //70 overlap alone never deletes DP; native ENG range still enforced
   if(!badD && !(open && !dOn && peersChanged)) return;
   if(badD && !dTch) {ObjectDelete(0,dBox.r);ObjectDelete(0,dBox.t);}
   dBox.r="";dBox.t="";dOn=false;dBorn=NA_I;dScan=false;
   if(!open || !(zOn || zNoEx) || IsNa(idLvl)) return;
   double top,bot;int b;
   double U=eOn?eLvl:((zNoEx && !zOn)?(bear?mH:mL):(bear?zBot:zTop));
   dpExChk=zOn && !zNoEx;
   FindDP(zZB,U,idLvl,idBar,bear,true,zZB+1,bear?GetPointer(sh):GetPointer(sl),bear?GetPointer(rsh):GetPointer(rsl),top,bot,b);
   dStr=true;dScan=true;
   if(b==NA_I)
     {FindDP(zZB,U,idLvl,idBar,bear,false,zZB+1,bear?GetPointer(sh):GetPointer(sl),bear?GetPointer(rsh):GetPointer(rsl),top,bot,b);dStr=false;}
   if(b==NA_I) return;
   dOn=true;dTch=false;dBorn=i;dTop=top;dBot=bot;dX=b;
   BoxNew(dBox,b,top,i,bot,st.exCol,st.txtDP);
  }

/*DP68_BEGIN*/

bool CTsmcEngine::DpDirectSwing69(const int idB,const double idm,const bool dpBear,int &left,int &pivot)
  {
   left=NA_I;pivot=NA_I;
   if(idB<0 || idB>cur || IsNa(idm)) return false;
   int ix=NA_I;
   // Bullish DP is below an IDM LOW, which touches a preceding RISING/HIGH leg (and mirror).
   bool high=!dpBear;
   for(int k=ArraySize(dpLeg69)-1;k>=0;k--)
     {
      if(dpLeg69[k].high!=high || dpLeg69[k].pivot>=idB || dpLeg69[k].seen>idB) continue;
      if(pivot==NA_I || dpLeg69[k].pivot>pivot || (dpLeg69[k].pivot==pivot && dpLeg69[k].primary && !dpLeg69[ix].primary))
        {pivot=dpLeg69[k].pivot;ix=k;}
     }
   if(ix<0) return false;
   TDpLeg69 leg=dpLeg69[ix];
   if(leg.origin<0 || leg.origin>pivot || IsNa(leg.base) || IsNa(leg.peak) || (high?leg.base>leg.peak:leg.base<leg.peak)) return false;
   if(!(high?(idm>=leg.base && idm<=leg.peak):(idm<=leg.base && idm>=leg.peak))) return false;
   left=leg.origin;return true;
  }
bool CTsmcEngine::DpRescan69(const bool bear)
  {
   CPool *a=bear?GetPointer(sh):GetPointer(sl),*r=bear?GetPointer(rsh):GetPointer(rsl);
   return !dcOk || !dOn || !dStr || dcLegV69!=dpLegVer69 || dcX!=zZB || dcIB!=idBar || dcI!=idLvl || dcBe!=bear || dcVA!=a.ver || dcVR!=r.ver || dcSA!=a.Size() || dcSR!=r.Size();
  }

/*DP68_END*/

//72 Inclusive TIME intersection, NOT price intersection and NOT69's opposite-leg proxy.
// Prefer primary native provenance, raw only when primary has no receipt for that swing.
// The IDM swing may still be open: its known right edge is cur, never a future completion.
bool CTsmcEngine::DpSwingOverlapSlow74(const int source,const int idB,const bool dpBear,int &left,int &right)
  {
   left=NA_I;right=NA_I;
   if(source<0 || source>cur || idB<0 || idB>cur) return false;
   int id=NA_I,own=NA_I;
   for(int pass=0;pass<2;pass++)
     {
      bool primary=pass==0;
      for(int k=ArraySize(dpLeg69)-1;k>=0;k--)
        {
         if(dpLeg69[k].high!=dpBear || dpLeg69[k].primary!=primary || dpLeg69[k].seen>cur) continue;
         if(dpLeg69[k].nativeLeft72<0 || dpLeg69[k].nativeLeft72>dpLeg69[k].pivot) continue;
         if(id==NA_I && dpLeg69[k].pivot==idB) id=k;
        }
      if(id!=NA_I) break;
     }
   if(id==NA_I) return false; // no invented or future swing; source validity remains ObJ/c1/InSwL
   left=dpLeg69[id].nativeLeft72;
   right=dpLeg69[id].fullClose72==NA_I?cur:dpLeg69[id].fullClose72;
   if(dpTouchOn94 && dpTouchIdB94==idB && dpTouchBear94==dpBear && dpTouchL94!=NA_I && dpTouchL94<left) left=dpTouchL94; //94
   for(int pass=0;pass<2;pass++)
     {
      bool primary=pass==0;
      for(int k=ArraySize(dpLeg69)-1;k>=0;k--)
        {
         if(dpLeg69[k].high!=dpBear || dpLeg69[k].primary!=primary || dpLeg69[k].seen>cur || dpLeg69[k].superseded72) continue;
         int a=dpLeg69[k].nativeLeft72,b=dpLeg69[k].fullClose72;
         if(a<0 || b==NA_I || b>cur || a>dpLeg69[k].pivot || source<a || source>b) continue;
         if(own==NA_I || dpLeg69[k].pivot>dpLeg69[own].pivot) own=k;
        }
      if(own!=NA_I) break;
     }
   // A valid OB without an observed full owner is not assigned to an unrelated broad leg.
   // If its source itself lies in the known IDM swing it is necessarily touched/fallback.
   if(own==NA_I) return source>=left && source<=right;
   //87 The owner is the WHOLE native swing of its pivot, not only a nested primary leg:
   // a larger completed receipt of the same high/low touching the IDM swing makes it touched.
   int fa87,fb87;DpFamily87(own,dpBear,fa87,fb87);
   return fa87<=right && fb87>=left;
  }

//74 Exact memoization, no candle/rule/history reduction. Invalidated by native observer version.
void CTsmcEngine::DpReset74()
  {
   dpCacheCur74=dpCacheId74=dpCacheLeft74=dpCacheRight74=NA_I;dpCacheFrom74=0;
   dpCacheVer74=-1;dpCacheSize74=-1;dpCacheBear74=false;dpFast74=false;
   ArrayResize(dpOwn74,0);ArrayResize(dpNextMap74,0);ArrayResize(dpFamL87,0);ArrayResize(dpFamR87,0);
   dpTouchL94=dpTouchPiv94=dpTouchCur94=dpTouchIdB94=NA_I;dpTouchVer94=-1;dpTouchIdm94=NA_D;dpTouchBear94=false;dpTouchOn94=false;
  }
int CTsmcEngine::DpNext74(const int slot)
  {
   int p=slot;
   while(dpNextMap74[p]!=p) p=dpNextMap74[p];
   int q=slot;
   while(dpNextMap74[q]!=q) {int n=dpNextMap74[q];dpNextMap74[q]=p;q=n;}
   return p;
  }
bool CTsmcEngine::DpPrepare74(const int idB,const bool bear)
  {
   if(dpCacheCur74==cur && dpCacheVer74==dpLegVer69 && dpCacheId74==idB && dpCacheBear74==bear && dpCacheSize74==ArraySize(dpLeg69)) return dpFast74;
   dpCacheCur74=cur;dpCacheVer74=dpLegVer69;dpCacheId74=idB;dpCacheBear74=bear;dpCacheSize74=ArraySize(dpLeg69);
   dpCacheFrom74=MathMax(0,cur-1500);dpCacheLeft74=dpCacheRight74=NA_I;dpFast74=false;
   int n=ArraySize(dpLeg69),id=NA_I;
   for(int pass=0;pass<2 && id==NA_I;pass++)
      for(int k=n-1;k>=0;k--)
        {
         if(dpLeg69[k].high!=bear || dpLeg69[k].primary!=(pass==0) || dpLeg69[k].seen>cur) continue;
         if(dpLeg69[k].nativeLeft72<0 || dpLeg69[k].nativeLeft72>dpLeg69[k].pivot) continue;
         if(dpLeg69[k].pivot==idB) {id=k;break;}
        }
   if(id==NA_I) {dpFast74=true;return true;}
   dpCacheLeft74=dpLeg69[id].nativeLeft72;
   dpCacheRight74=dpLeg69[id].fullClose72==NA_I?cur:dpLeg69[id].fullClose72;
   // Production receipts append at cur and prune only prefixes. If supplied an unordered
   // external/test history, retain exact73 reference path rather than assuming sort order.
   for(int k=1;k<n;k++) if(dpLeg69[k].pivot<dpLeg69[k-1].pivot) return false;
   int w=cur-dpCacheFrom74+1;
   if(ArrayResize(dpOwn74,w)!=w || ArrayResize(dpNextMap74,w+1)!=w+1) return false;
   for(int q=0;q<w;q++) {dpOwn74[q]=NA_I;dpNextMap74[q]=q;}
   dpNextMap74[w]=w;
   // Descending pivot / descending insertion tie, PRIMARY before raw, identical to73.
   // Disjoint-set successor fills each source slot at most once across ALL receipts.
   for(int pass=0;pass<2;pass++)
      for(int k=n-1;k>=0;k--)
        {
         if(dpLeg69[k].high!=bear || dpLeg69[k].primary!=(pass==0) || dpLeg69[k].seen>cur || dpLeg69[k].superseded72) continue;
         int a=dpLeg69[k].nativeLeft72,b=dpLeg69[k].fullClose72;
         if(a<0 || b==NA_I || b>cur || a>dpLeg69[k].pivot) continue;
         a=MathMax(a,dpCacheFrom74);b=MathMin(b,cur);
         if(a>b) continue;
         int q=DpNext74(a-dpCacheFrom74),end=b-dpCacheFrom74;
         while(q<=end) {dpOwn74[q]=k;dpNextMap74[q]=DpNext74(q+1);q=dpNextMap74[q];}
        }
   //87 Same-pivot receipts are contiguous (pivot order checked above): one O(n) pass.
   if(ArrayResize(dpFamL87,n)!=n || ArrayResize(dpFamR87,n)!=n) return false;
   for(int g=0;g<n;)
     {
      int e=g,fa=NA_I,fb=NA_I;
      while(e<n && dpLeg69[e].pivot==dpLeg69[g].pivot) e++;
      for(int k=g;k<e;k++)
        {
         if(!DpFamilyOk87(k,bear)) continue;
         if(fa==NA_I || dpLeg69[k].nativeLeft72<fa) fa=dpLeg69[k].nativeLeft72;
         if(fb==NA_I || dpLeg69[k].fullClose72>fb) fb=dpLeg69[k].fullClose72;
        }
      for(int k=g;k<e;k++) {dpFamL87[k]=fa;dpFamR87[k]=fb;}
      g=e;
     }
   dpFast74=true;return true;
  }
bool CTsmcEngine::DpSwingOverlap72(const int source,const int idB,const bool dpBear,int &left,int &right)
  {
   left=NA_I;right=NA_I;
   if(source<0 || source>cur || idB<0 || idB>cur) return false;
   if(!DpPrepare74(idB,dpBear)) return DpSwingOverlapSlow74(source,idB,dpBear,left,right);
   left=dpCacheLeft74;right=dpCacheRight74;
   if(left==NA_I) return false;
   if(dpTouchOn94 && dpTouchIdB94==idB && dpTouchBear94==dpBear && dpTouchL94!=NA_I && dpTouchL94<left) left=dpTouchL94; //94
   if(source<dpCacheFrom74) return DpSwingOverlapSlow74(source,idB,dpBear,left,right);
   int own=dpOwn74[source-dpCacheFrom74];
   if(own==NA_I) return source>=left && source<=right;
   return dpFamL87[own]<=right && dpFamR87[own]>=left; //87 whole owner-pivot swing
  }

//94 User rule: a DP may not sit in the swing the inducement DIRECTLY touched; it belongs to the next
// higher swing. Directly touched swing = the72/87 same-side OWNER swing (completed, primary before raw,
// latest pivot, before the IDM pivot) of the FIRST candle left of the IDM swing native left whose range reaches
// the IDM level (bearish: High>=IDM).
// No owner -> no extra exclusion (72 M15 case). The excluded span runs from the earliest native LEFT of the
// same-side swings after the previous higher-or-equal swing (bearish: high>=) through the touched one, so lower
// internal swings never host the DP either. A higher swing completing ON that left turn candle is a handoff,
// not a touch (87 user W1 case): the span starts on the next candle. Pure observer: no pool, swing, IDM,
// liquidity, trade or finance state changes.
void CTsmcEngine::DpTouchScan94(const int idB,const double idm,const bool bear)
  {
   dpTouchOn94=true;
   if(dpTouchCur94==cur && dpTouchVer94==dpLegVer69 && dpTouchIdB94==idB && dpTouchIdm94==idm && dpTouchBear94==bear) return;
   dpTouchCur94=cur;dpTouchVer94=dpLegVer69;dpTouchIdB94=idB;dpTouchIdm94=idm;dpTouchBear94=bear;dpTouchL94=NA_I;dpTouchPiv94=NA_I;
   if(idB<1 || idB>cur || IsNa(idm)) return;
   int n=ArraySize(dpLeg69),own=NA_I,idL=NA_I;
   for(int pass=0;pass<2 && idL==NA_I;pass++)
      for(int k=n-1;k>=0;k--)
         if(dpLeg69[k].pivot==idB && dpLeg69[k].high==bear && dpLeg69[k].primary==(pass==0) && dpLeg69[k].seen<=cur
            && dpLeg69[k].nativeLeft72>=0 && dpLeg69[k].nativeLeft72<=idB) {idL=dpLeg69[k].nativeLeft72;break;}
   int h=NA_I,lim=MathMax(0,cur-1500);
   for(int b=(idL==NA_I?idB:idL)-1;b>=lim;b--) if(bear?H[b]>=idm:L[b]<=idm) {h=b;break;}
   if(h==NA_I) return;
   for(int pass=0;pass<2 && own==NA_I;pass++)
      for(int k=n-1;k>=0;k--)
        {
         if(dpLeg69[k].primary!=(pass==0) || dpLeg69[k].pivot>=idB || !DpFamilyOk87(k,bear)) continue;
         if(h<dpLeg69[k].nativeLeft72 || h>dpLeg69[k].fullClose72) continue;
         if(own==NA_I || dpLeg69[k].pivot>dpLeg69[own].pivot) own=k;
        }
   if(own==NA_I) return;
   //113 A completed opposite-leg receipt may include its completion candle,
   //whose full range can cross IDM *after* the old swing's price boundary.
   //A gap between the entire touched swing and IDM is not a direct touch.
   //Use only causal same-pivot full native receipts; preserve the 94 result
   //when price geometry is unavailable/invalid (conservative fallback).
   int tp=dpLeg69[own].pivot;bool hit113=false,unknown113=false;
   for(int k=ArraySize(dpLeg69)-1;k>=0;k--)
     {
      if(dpLeg69[k].pivot!=tp || !DpFamilyOk87(k,bear)) continue;
      double base113=dpLeg69[k].nativeBase72,peak113=dpLeg69[k].peak;
      if(IsNa(base113) || IsNa(peak113) || !MathIsValidNumber(base113) || !MathIsValidNumber(peak113)
         || (bear?base113>peak113:base113<peak113)) {unknown113=true;continue;}
      if(bear?(base113<=idm && idm<=peak113):(peak113<=idm && idm<=base113)) hit113=true;
     }
   if(!hit113 && !unknown113) return;
   int hp=NA_I,a=tp;double pk=dpLeg69[own].peak;
   for(int k=n-1;k>=0;k--)
      if(dpLeg69[k].pivot==tp && dpLeg69[k].high==bear && dpLeg69[k].seen<=cur && !IsNa(dpLeg69[k].peak) && (IsNa(pk) || (bear?dpLeg69[k].peak>pk:dpLeg69[k].peak<pk))) pk=dpLeg69[k].peak;
   for(int k=n-1;k>=0 && !IsNa(pk);k--)
     {
      if(dpLeg69[k].high!=bear || dpLeg69[k].seen>cur || dpLeg69[k].pivot>=tp || IsNa(dpLeg69[k].peak)) continue;
      if(!(bear?dpLeg69[k].peak>=pk:dpLeg69[k].peak<=pk)) continue;
      if(hp==NA_I || dpLeg69[k].pivot>hp) hp=dpLeg69[k].pivot;
     }
   for(int k=n-1;k>=0;k--)
     {
      if(dpLeg69[k].high!=bear || dpLeg69[k].seen>cur || dpLeg69[k].pivot>tp || (hp!=NA_I && dpLeg69[k].pivot<=hp)) continue;
      int q=dpLeg69[k].nativeLeft72;
      if(q<0 || q>dpLeg69[k].pivot || (hp!=NA_I && q<=hp)) continue;
      if(q<a) a=q;
     }
   dpTouchPiv94=tp;dpTouchL94=a<tp?a+1:tp;
  }
//87 Eligible owner receipts exactly as74/72 owner filter: same direction, formed, completed
// no later than cur, not superseded. Raw and primary receipts of one pivot describe one swing.
bool CTsmcEngine::DpFamilyOk87(const int k,const bool bear)
  {
   if(dpLeg69[k].high!=bear || dpLeg69[k].seen>cur || dpLeg69[k].superseded72) return false;
   int a=dpLeg69[k].nativeLeft72,b=dpLeg69[k].fullClose72;
   return !(a<0 || b==NA_I || b>cur || a>dpLeg69[k].pivot);
  }
void CTsmcEngine::DpFamily87(const int own,const bool bear,int &a,int &b)
  {
   a=dpLeg69[own].nativeLeft72;b=dpLeg69[own].fullClose72;
   for(int k=ArraySize(dpLeg69)-1;k>=0;k--)
     {
      if(dpLeg69[k].pivot!=dpLeg69[own].pivot || !DpFamilyOk87(k,bear)) continue;
      if(dpLeg69[k].nativeLeft72<a) a=dpLeg69[k].nativeLeft72;
      if(dpLeg69[k].fullClose72>b) b=dpLeg69[k].fullClose72;
     }
  }
