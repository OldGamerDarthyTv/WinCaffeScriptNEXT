// GPL-3.0. OGD Productions / Codex, 2026. Transparent managed PowerShell support.
using System;
using System.Collections.Concurrent;
using System.Diagnostics;
using System.IO;
using System.IO.Pipes;
using System.Text;
using System.Security.Principal;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
// Logger recursion boundary: these internals must not log themselves.
public static class WinCaffeScriptTrace
{
    private static readonly ConcurrentQueue<string> queue=new ConcurrentQueue<string>();
    private static readonly AutoResetEvent signal=new AutoResetEvent(false);
    public static string LastTransportError {get;private set;}
    private static int count;private static int inFlight;private static long dropped;
    private static readonly string pipe=Environment.GetEnvironmentVariable("WINCAFFE_DIAGNOSTIC_PIPE");
    private static readonly string inbox=Environment.GetEnvironmentVariable("WINCAFFE_DIAGNOSTIC_INBOX");
    private static readonly string logFile=Environment.GetEnvironmentVariable("WINCAFFE_DIAGNOSTIC_FILE");
    private static readonly bool enabled=!String.IsNullOrEmpty(pipe)&&Regex.IsMatch(pipe,"^WinCaffe-[0-9a-f]{32}$")&&!String.IsNullOrEmpty(inbox)||!String.IsNullOrEmpty(logFile);
    static WinCaffeScriptTrace(){if(enabled){var thread=new Thread(WriteLoop);thread.IsBackground=true;thread.Start();AppDomain.CurrentDomain.ProcessExit+=delegate{Flush(400);};}}
    public static void Flush(int milliseconds)
    {
        if(!enabled)return;milliseconds=Math.Max(0,Math.Min(milliseconds,1000));signal.Set();var clock=Stopwatch.StartNew();
        while((Volatile.Read(ref count)>0||Volatile.Read(ref inFlight)>0)&&clock.ElapsedMilliseconds<milliseconds)Thread.Sleep(5);
    }
    public static long Dropped {get{return Interlocked.Read(ref dropped);}}
    public static void Enqueue(string line)
    {
        if(!enabled)return;
        if(line==null||line.Length>16384){Interlocked.Increment(ref dropped);return;}
        if(Interlocked.Increment(ref count)>256){Interlocked.Decrement(ref count);Interlocked.Increment(ref dropped);return;}
        queue.Enqueue(line);signal.Set();
    }
    public static string Redact(string value)
    {
        if(value==null)return "";if(value.Length>8192)value=value.Substring(0,8192)+" [truncated]";
        try {
            const string sensitiveValue=@"(?:""(?:\\.|[^""\\])*(?:""|$)|'[^']*(?:'|$)|[^\s;,}]+)";
            value=Regex.Replace(value,@"(?i)(\bAuthorization\b[""']?\s*[:=]\s*)(?:(?:Basic|Bearer)\s+)?"+sensitiveValue,"$1[REDACTED]",RegexOptions.None,TimeSpan.FromMilliseconds(50));
            value=Regex.Replace(value,@"(?i)(\b[\w-]*(?:password|passwd|token|secret|api[_-]?key)\b[""']?\s*[:=]\s*)"+sensitiveValue,"$1[REDACTED]",RegexOptions.None,TimeSpan.FromMilliseconds(50));
            value=Regex.Replace(value,@"(?i)(--?[\w-]*(?:password|token|secret|api[_-]?key)\s+)"+sensitiveValue,"$1[REDACTED]",RegexOptions.None,TimeSpan.FromMilliseconds(50));
            value=Regex.Replace(value,@"(?i)Bearer\s+[A-Za-z0-9._~+/=-]+","Bearer [REDACTED]",RegexOptions.None,TimeSpan.FromMilliseconds(50));
            value=Regex.Replace(value,@"(?i)[A-Z]:\\Users\\[^\\\r\n]+","%USERPROFILE%",RegexOptions.None,TimeSpan.FromMilliseconds(50));
            return Regex.Replace(value,@"(?i)[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}","[EMAIL]",RegexOptions.None,TimeSpan.FromMilliseconds(50));
        }catch{return "[REDACTED: processing limit]";}
    }
    private static string Quote(string value)
    {
        var text=new StringBuilder("\"");foreach(char c in value){if(c=='"'||c=='\\'){text.Append('\\');text.Append(c);}else if(c<32){text.Append("\\u");text.Append(((int)c).ToString("x4"));}else text.Append(c);}return text.Append('"').ToString();
    }
    public static void Event(string source,string message)
    {
        Enqueue("{\"operation\":"+Quote(source)+",\"phase\":\"output\",\"message\":"+Quote(Redact(message))+",\"operationId\":"+Quote(Environment.GetEnvironmentVariable("WINCAFFE_OPERATION_ID")??"")+",\"transportDropped\":"+Dropped+"}");
    }
    private static void WriteLoop()
    {
        while(true){signal.WaitOne(100);string line;
            if(!queue.TryDequeue(out line))continue;
            Interlocked.Increment(ref inFlight);Interlocked.Decrement(ref count);
            string temporary=null;int records=1;
            try {
                // Atomic bounded batches, consumed by the app on its background worker.
                // Producers never wait for the UI and never perform file IO on an engine thread.
                if(!String.IsNullOrEmpty(inbox)&&(!Directory.Exists(inbox)||Directory.GetFiles(inbox,"*.jsonl").Length>=32)){Interlocked.Increment(ref dropped);continue;}
                var batch=new StringBuilder();batch.AppendLine(line);
                for(int i=1;i<16&&queue.TryDequeue(out line);i++){Interlocked.Decrement(ref count);records++;batch.AppendLine(line);}
                if(String.IsNullOrEmpty(inbox)){
                    Directory.CreateDirectory(Path.GetDirectoryName(logFile));
                    if(File.Exists(logFile)&&new FileInfo(logFile).Length>=4*1024*1024){string previous=logFile+".previous";if(File.Exists(previous))File.Delete(previous);File.Move(logFile,previous);}
                    File.AppendAllText(logFile,batch.ToString(),new UTF8Encoding(false));continue;
                }
                string name=Guid.NewGuid().ToString("N");temporary=Path.Combine(inbox,name+".tmp");
                File.WriteAllText(temporary,batch.ToString(),new UTF8Encoding(false));
                File.Move(temporary,Path.Combine(inbox,name+".jsonl"));temporary=null;
            }catch(Exception ex){LastTransportError=Redact(ex.Message);Interlocked.Add(ref dropped,records);}
            finally{if(temporary!=null){try{File.Delete(temporary);}catch{}}Interlocked.Decrement(ref inFlight);if(Volatile.Read(ref count)>0)signal.Set();}
        }
    }

}
public sealed class WinCaffeUtilityResult
{
    public int ExitCode;public bool TimedOut;public bool Truncated;public string Output;public string Error;
}
public static class WinCaffeNativeUtility
{
    public static string QuoteArgument(string value)
    {
        WinCaffeScriptTrace.Event("NativeUtility.QuoteArgument","phase=enter");
        var result=new StringBuilder("\"");int slashes=0;
        foreach(char c in value){if(c=='\\'){slashes++;continue;}if(c=='"'){result.Append('\\',slashes*2+1);result.Append(c);}else{result.Append('\\',slashes);result.Append(c);}slashes=0;}
        result.Append('\\',slashes*2);return result.Append('"').ToString();
    }
    private sealed class Capture {public readonly StringBuilder Text=new StringBuilder();public bool Truncated;}
    private static Capture Drain(StreamReader reader)
    {
        WinCaffeScriptTrace.Event("NativeUtility.Drain","phase=enter");var result=new Capture();var buffer=new char[2048];
        try {int n;while((n=reader.Read(buffer,0,buffer.Length))>0){int take=Math.Min(n,65536-result.Text.Length);if(take>0)result.Text.Append(buffer,0,take);if(take<n)result.Truncated=true;}}
        catch(IOException){result.Truncated=true;}catch(ObjectDisposedException){result.Truncated=true;}
        WinCaffeScriptTrace.Event("NativeUtility.Drain","phase=exit");return result;
    }
    public static WinCaffeUtilityResult Run(string file,string arguments,int timeoutMs)
    {
        WinCaffeScriptTrace.Event("NativeUtility.Run","phase=enter; executable="+Path.GetFileName(file));
        if(timeoutMs<1||timeoutMs>120000)throw new ArgumentOutOfRangeException("timeoutMs");
        using(var process=new Process()){
            process.StartInfo=new ProcessStartInfo(file,arguments){UseShellExecute=false,CreateNoWindow=true,RedirectStandardOutput=true,RedirectStandardError=true};
            if(!process.Start())throw new InvalidOperationException("Utility did not start");
            var outputReader=process.StandardOutput;var errorReader=process.StandardError;
            var stdout=Task.Factory.StartNew(()=>Drain(outputReader));var stderr=Task.Factory.StartNew(()=>Drain(errorReader));
            bool timedOut=!process.WaitForExit(timeoutMs);if(timedOut){try{process.Kill();}catch{}process.WaitForExit(1000);}
            bool drained=Task.WaitAll(new Task[]{stdout,stderr},1000);
            if(!drained){outputReader.Dispose();errorReader.Dispose();}
            var a=stdout.IsCompleted?stdout.Result:new Capture();var b=stderr.IsCompleted?stderr.Result:new Capture();
            var result=new WinCaffeUtilityResult{ExitCode=process.HasExited?process.ExitCode:-1,TimedOut=timedOut||!drained,Truncated=!drained||a.Truncated||b.Truncated,Output=a.Text.ToString(),Error=b.Text.ToString()};
            WinCaffeScriptTrace.Event("NativeUtility.Run","phase=exit; code="+result.ExitCode+"; timeout="+result.TimedOut);return result;
        }
    }
}
