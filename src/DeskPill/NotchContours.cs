using System;
using System.Windows;
using System.Windows.Media;

namespace DeskPill
{
    // Shared shell, rim and content clip; no extra visual layers or hover effects.
    static class NotchContours
    {
        public static Geometry Build(double w,double h,bool floating,string shape)
        {
            double left=(IslandMotion.CanvasWidth-w)*.5,right=left+w;
            double top=floating?IslandMotion.FloatingTopOffset:0,bottom=top+h;
            double u=Math.Max(0,Math.Min(1,(h-6)/24));
            bool taper=shape=="Tapered",squircle=shape=="Soft square";
            double radius=Math.Min(Math.Min(w*.25,h*.5),squircle?60:taper?28:48);
            double k=squircle?.82:.55228475;
            double inset=taper?Math.Min(20,w*.045)*u:0;
            double ear=Math.Min(h*.36,squircle?12:taper?20:17)*u;
            double drop=Math.Min(ear,h-radius);
            double r=radius;
            var g=new StreamGeometry();
            using(var c=g.Open()) {
                if(floating) {
                    c.BeginFigure(new Point(left+r,top),true,true);
                    c.LineTo(new Point(right-r,top),true,false);
                    c.BezierTo(new Point(right-r+k*r,top),new Point(right,top+r-k*r),new Point(right,top+r),true,false);
                } else {
                    c.BeginFigure(new Point(left-ear,top),true,true);
                    c.LineTo(new Point(right+ear,top),true,false);
                    c.BezierTo(new Point(right+ear*.35,top),new Point(right,top+drop*.25),new Point(right,top+drop),true,false);
                }
                double start=floating?r:drop;
                c.BezierTo(new Point(right,top+start+(h-r-start)*.45),new Point(right-inset,bottom-r-(h-r-start)*.22),new Point(right-inset,bottom-r),true,false);
                c.BezierTo(new Point(right-inset,bottom-r+k*r),new Point(right-inset-r+k*r,bottom),new Point(right-inset-r,bottom),true,false);
                c.LineTo(new Point(left+inset+r,bottom),true,false);
                c.BezierTo(new Point(left+inset+r-k*r,bottom),new Point(left+inset,bottom-r+k*r),new Point(left+inset,bottom-r),true,false);
                c.BezierTo(new Point(left+inset,bottom-r-(h-r-start)*.22),new Point(left,top+start+(h-r-start)*.45),new Point(left,top+start),true,false);
                if(floating)
                    c.BezierTo(new Point(left,top+r-k*r),new Point(left+r-k*r,top),new Point(left+r,top),true,false);
                else
                    c.BezierTo(new Point(left,top+drop*.25),new Point(left-ear*.35,top),new Point(left-ear,top),true,false);
            }
            g.Freeze();return g;
        }
    }
}
