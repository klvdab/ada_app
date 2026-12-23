// 내려 걸으심 판단(NaerimPandan) 흉내 시험 — kotlinc main.kt NaerimPandan.kt
package kr.or.ada.app.gilnun
import kotlin.math.*
fun lat(m:Double)=37.58+m/111195
var ok=0; var no=0
fun chk(n:String,b:Boolean){ println((if(b)"맞음 " else "틀림 ")+n); if(b)ok++ else no++ }
/** 1초마다: (빠르기, 1초 걸음, 감지기 걷기) */
fun run(sec:Int,f:(Int)->Triple<Double,Double,Boolean>):Int{ val p=NaerimPandan(); var m=0.0; var g=1000.0
  for(t in 0..sec){ val (v,s,k)=f(t); m+=v; g+=s; if(p.neoki(t.toDouble(),lat(m),127.07,v,g.toInt(),k)) return t }; return -1 }
fun main(){
  val a=run(400){t-> if(t<30) Triple(8.0,0.0,false) else Triple(0.9,1.6,t>45)}; println("  내려 걷기 시작 30초, 알아챔 ${a}초"); chk("겸재교처럼 0.9m/s로 걸음", a in 88..110)
  chk("막힌 차 안에서 폰만 흔들림(제자리)", run(600){Triple(0.05,1.5,true)}==-1)
  chk("막힌 차가 기어감(걸음 없음)", run(600){Triple(1.2,0.0,false)}==-1)
  chk("기어가는 차에서 흔들림 조금", run(600){t->Triple(1.2,0.3,t%60>40)}==-1)
  chk("보통 달리는 버스", run(600){t->Triple(if(t%90<30)0.0 else 9.0,0.2,false)}==-1)
  chk("버스 안에서 자리 옮기며 20걸음", run(600){t->Triple(if(t%90<30)0.0 else 9.0,if(t%90<15)1.4 else 0.0,t%90<15)}==-1)
  chk("신호등에 40초 섰다 걸음", run(400){t-> if(t in 40..80) Triple(0.0,0.0,false) else Triple(1.1,1.7,true)} in 60..200)
  fun d(jik:Double,eo:Double,ss:Double)= eo<=1000&&eo<jik&&eo+ss<=jik*1.8+100
  chk("오늘: 센터 59m, 시작점 640m → 들르지 않음", !d(59.0,640.0,600.0))
  chk("멀리서 출발(6km) → 목적지 유지", !d(6000.0,5700.0,600.0))
  chk("역 출구 앞에서 출발 → 들름", d(620.0,120.0,600.0))
  println("맞음 $ok 틀림 $no")
}
