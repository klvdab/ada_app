using System; using System.IO; using System.Text; using System.Collections.Generic; using System.Security.Cryptography;
// 공유 폴더 안의 묶음(폴더나 파일)을 다른 자리로 옮김. 덮어쓰지 않음. 잠긴 파일과 안내문은 보관 자리로. 다른 공유 폴더면 복사하고 내용이 같을 때만 원래 것을 걷음
public static class Omgim2 {
  static readonly char Q=Path.DirectorySeparatorChar;
  static string Lp(string p){ if(Q!='\\'||p.Length<240||p.StartsWith("\\\\?\\")) return p; return p.StartsWith("\\\\")?"\\\\?\\UNC\\"+p.Substring(2):"\\\\?\\"+p; }
  static string N(string s){ return s.Normalize(NormalizationForm.FormC); }
  static bool Jamgin(string n){ return n.EndsWith(".L0CK3D")||n=="read-me3.txt"; }
  static string Chatgi(string dir,string ireum){ foreach(var e in new DirectoryInfo(Lp(dir)).EnumerateFileSystemInfos()) if(N(e.Name)==N(ireum)) return e.Name; return null; }
  static List<string> Pail(string root){ var r=new List<string>(); if(File.Exists(Lp(root))){ r.Add(root); return r; } var st=new Stack<string>(); st.Push(root);
    while(st.Count>0){ string d=st.Pop(); foreach(var e in new DirectoryInfo(Lp(d)).EnumerateFileSystemInfos()){ if((e.Attributes&FileAttributes.ReparsePoint)!=0) throw new IOException("묶음 안에 바로가기가 있음"); string fp=d+Q+e.Name; if(e is FileInfo) r.Add(fp); else st.Push(fp); } } return r; }
  static long Keugi(List<string> l){ long z=0; foreach(var p in l) z+=new FileInfo(Lp(p)).Length; return z; }
  static string Jimun(string p){ using(var m=SHA256.Create()) using(var f=new FileStream(Lp(p),FileMode.Open,FileAccess.Read,FileShare.ReadWrite,1<<20,FileOptions.SequentialScan)) return BitConverter.ToString(m.ComputeHash(f)); }
  // 돌려주는 말: "됨 …", "있음 …", "못 함 …"
  public static string Il(string bu,string gongA,string ol,string gongB,string[] gal,string ireum,string boRel){
    try{
      string src=bu+Q+gongA+Q+ol, dd=bu+Q+gongB; foreach(var g in gal){ string c=Chatgi(dd,g); if(c==null) return "못 함 갈 곳 폴더가 없음: "+g; dd+=Q+c; }
      string sn=Chatgi(src,ireum), dn=Chatgi(dd,ireum);
      if(sn==null) return dn!=null?"있음 이미 옮겨져 있음":"못 함 올리기에서 찾지 못함";
      if(dn!=null) return "못 함 같은 이름이 이미 있어 그대로 둠";
      string s=src+Q+sn, t=dd+Q+sn; bool dir=Directory.Exists(Lp(s)); int bo=0;
      foreach(var p in Pail(s)) if(Jamgin(Path.GetFileName(p))){ if(!dir) return "못 함 잠긴 파일임"; string b=bu+Q+gongA+Q+boRel+p.Substring(src.Length); Directory.CreateDirectory(Lp(Path.GetDirectoryName(b))); if(File.Exists(Lp(b))) b+="."+DateTime.Now.Ticks; File.Move(Lp(p),Lp(b)); bo++; }
      var a=Pail(s); int n=a.Count; long z=Keugi(a); if(n==0) return "못 함 살아 있는 파일이 없어 그대로 둠";
      if(gongA==gongB){ if(dir) Directory.Move(Lp(s),Lp(t)); else File.Move(Lp(s),Lp(t)); var b=Pail(t); if(b.Count!=n||Keugi(b)!=z) return "못 함 옮긴 뒤 수나 크기가 다름 — 확인 필요"; }
      else {
        foreach(var p in a){ string u=t+p.Substring(s.Length); Directory.CreateDirectory(Lp(Path.GetDirectoryName(u))); if(!File.Exists(Lp(u))) File.Copy(Lp(p),Lp(u),false); if(Jimun(p)!=Jimun(u)) return "못 함 복사한 내용이 달라 원래 것을 그대로 둠"; }
        if(Pail(t).Count!=n) return "못 함 복사한 수가 달라 원래 것을 그대로 둠";
        foreach(var p in a) File.Delete(Lp(p)); if(dir) Directory.Delete(Lp(s),true); }
      return "됨 파일 "+n+"개, "+(z/1048576)+"MB"+(bo>0?", 잠긴 파일·안내문 "+bo+"개는 보관 자리로":"");
    }catch(Exception e){ return "못 함 "+e.GetType().Name+": "+e.Message; } }
}
