// WinCaffe - helper del punto di ripristino (NET11 BUILD_PROVA_01)
//
// Perche esiste: il PowerShell 7 del Microsoft Store e un processo impacchettato (MSIX) e Ripristino
// configurazione di sistema rifiuta le sue richieste (CIM: "Accesso negato" / "servizio disabilitato").
// Inoltre in qualsiasi PowerShell 7 la sicurezza COM e gia impostata all'avvio (RPC_E_TOO_LATE) e
// SRSetRestorePointW risponde "Accesso negato". Questo programma e un normale processo desktop che imposta
// la sicurezza COM per prima cosa, poi crea il punto con l'API nativa e lo legge con WMI.
//
// Comandi (una riga JSON su stdout, sempre):
//   create   --description <testo> [--wait <s>]        crea il punto (BEGIN/END_SYSTEM_CHANGE) e resta attivo finche
//                                                      Windows lo pubblica (default 180 s; 0 = non attendere)
//   find     --description <testo> [--sequence <n>]     elenca i punti con quella descrizione
//   selftest                                            prova COM + WMI senza modificare nulla
// Codici di uscita: 0 ok, 2 uso errato, 10 BEGIN rifiutato (nessun punto creato), 11 errore dopo BEGIN,
//                   12 sicurezza COM non impostabile, 13 lettura WMI non riuscita,
//                   14 punto creato ma non comparso nell'elenco entro l'attesa.
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.Json;

namespace WinCaffe.RestorePointHelper;

internal static class Program
{
    private const int ExitOk = 0, ExitUsage = 2, ExitBeginFailed = 10, ExitAfterBegin = 11, ExitSecurity = 12, ExitWmi = 13, ExitNotPublished = 14;

    private static int Main(string[] args)
    {
        Console.OutputEncoding = new UTF8Encoding(false);
        string command = args.Length > 0 ? args[0].ToLowerInvariant() : string.Empty;
        try
        {
            int hr = ComSecurity.Initialize();
            if (hr < 0)
                return Fail(command, ExitSecurity, "RestoreHelperSecurity", $"sicurezza COM non impostata (HRESULT 0x{hr:X8}).");

            switch (command)
            {
                case "create":
                {
                    string? description = Option(args, "--description");
                    if (string.IsNullOrWhiteSpace(description) || description.Length > 255)
                        return Fail(command, ExitUsage, "RestoreHelperUsage", "descrizione mancante o piu lunga di 255 caratteri.");
                    int waitSeconds = 180;
                    string? waitText = Option(args, "--wait");
                    if (waitText is not null && (!int.TryParse(waitText, out waitSeconds) || waitSeconds < 0 || waitSeconds > 600))
                        return Fail(command, ExitUsage, "RestoreHelperUsage", "--wait deve essere un numero di secondi tra 0 e 600.");
                    return Create(description, waitSeconds);
                }
                case "find":
                {
                    string? description = Option(args, "--description");
                    if (string.IsNullOrWhiteSpace(description))
                        return Fail(command, ExitUsage, "RestoreHelperUsage", "descrizione mancante.");
                    long sequence = 0;
                    string? sequenceText = Option(args, "--sequence");
                    if (sequenceText is not null && !long.TryParse(sequenceText, out sequence))
                        return Fail(command, ExitUsage, "RestoreHelperUsage", "numero di sequenza non valido.");
                    return Find(description, sequence);
                }
                case "selftest":
                    return SelfTest();
                default:
                    return Fail(command, ExitUsage, "RestoreHelperUsage", "comando sconosciuto. Uso: create|find|selftest.");
            }
        }
        catch (Exception ex)
        {
            return Fail(command, ExitAfterBegin, "RestoreHelperError", ex.Message);
        }
    }

    // HF2 (15/12/2026): dopo la creazione Windows completa il punto in background DENTRO il processo che l'ha chiesto
    // (eventi Microsoft-Windows-System-Restore 8300/8301/8302 "Scoping" della copia shadow). Se il processo si chiude
    // subito, l'operazione si interrompe (VSS 8193 "QueryFullProcessImageNameW ... Handle non valido") e Windows scarta il
    // punto: creazione "riuscita" (evento 8194) ma punto assente dall'elenco. Per questo l'helper resta vivo finche il punto
    // e nell'elenco e l'analisi risulta completata, entro un tempo massimo.
    private static int Create(string description, int waitSeconds)
    {
        DateTime startUtc = DateTime.UtcNow.AddSeconds(-2);
        SrClient.Result begin = SrClient.Begin(description);
        if (!begin.Ok)
        {
            string code = begin.Status == 1058 ? "RestoreDisabled" : "RestoreBeginFailed";
            string reason = begin.Status == 1058
                ? "Protezione sistema disattivata su C: o servizio non disponibile"
                : "Windows non ha creato il punto di ripristino";
            return Fail("create", ExitBeginFailed, code, $"{reason} ({Win32Message(begin.Status)}, codice {begin.Status}).", begin.Status);
        }
        SrClient.Result end = SrClient.End(begin.Sequence, description);
        if (!end.Ok)
            return Fail("create", ExitAfterBegin, "RestoreFailed", $"chiusura del punto di ripristino non riuscita (sequenza {begin.Sequence}, {Win32Message(end.Status)}, codice {end.Status}).", end.Status);
        if (begin.Sequence <= 0)
            return Fail("create", ExitAfterBegin, "RestoreUnconfirmed", "Windows non ha restituito un numero di sequenza valido.");

        // Attesa della pubblicazione: punto visibile in WMI + analisi (Scoping) completata.
        var clock = System.Diagnostics.Stopwatch.StartNew();
        bool listed = false;
        bool? scoped = null;
        double listedAt = 0;
        while (waitSeconds > 0 && clock.Elapsed.TotalSeconds < waitSeconds)
        {
            if (!listed)
            {
                try
                {
                    listed = Wmi.ReadRestorePoints().Any(p => p.Description == description && p.Sequence == begin.Sequence);
                    if (listed) listedAt = clock.Elapsed.TotalSeconds;
                }
                catch { /* WMI momentaneamente occupato: si riprova */ }
            }
            if (scoped != true) scoped = RestoreEvents.ScopingCompletedSince(startUtc);
            // Fine attesa: punto in elenco e analisi completata. Se il registro eventi non e leggibile,
            // si lascia comunque un margine di 20 secondi dopo la comparsa del punto.
            if (listed && (scoped == true || (scoped is null && clock.Elapsed.TotalSeconds - listedAt >= 20))) break;
            Thread.Sleep(1000);
        }
        if (waitSeconds > 0 && !listed)
            return Fail("create", ExitNotPublished, "RestoreNotPublished",
                $"Windows ha creato il punto (sequenza {begin.Sequence}) ma non lo mostra nell'elenco dopo {waitSeconds} secondi.");

        Write(w =>
        {
            w.WriteBoolean("Ok", true);
            w.WriteString("Command", "create");
            w.WriteNumber("Sequence", begin.Sequence);
            w.WriteString("Description", description);
            w.WriteBoolean("Listed", listed);
            if (scoped is null) w.WriteNull("Scoped"); else w.WriteBoolean("Scoped", scoped.Value);
            w.WriteNumber("WaitedSeconds", Math.Round(clock.Elapsed.TotalSeconds, 1));
        });
        return ExitOk;
    }

    private static int Find(string description, long sequence)
    {
        List<Wmi.RestorePoint> points;
        try { points = Wmi.ReadRestorePoints(); }
        catch (Exception ex) { return Fail("find", ExitWmi, "RestoreQueryFailed", ex.Message, ex.HResult); }
        var matches = points.Where(p => p.Description == description && (sequence <= 0 || p.Sequence == sequence)).ToList();
        Write(w =>
        {
            w.WriteBoolean("Ok", true);
            w.WriteString("Command", "find");
            w.WriteNumber("Total", points.Count);
            w.WriteStartArray("Points");
            foreach (var p in matches)
            {
                w.WriteStartObject();
                w.WriteNumber("SequenceNumber", p.Sequence);
                w.WriteString("Description", p.Description);
                w.WriteString("CreationTime", p.CreationTime);
                w.WriteEndObject();
            }
            w.WriteEndArray();
        });
        return ExitOk;
    }

    private static int SelfTest()
    {
        string caption;
        try { caption = Wmi.ReadOperatingSystemCaption(); }
        catch (Exception ex) { return Fail("selftest", ExitWmi, "RestoreQueryFailed", ex.Message, ex.HResult); }
        Write(w =>
        {
            w.WriteBoolean("Ok", true);
            w.WriteString("Command", "selftest");
            w.WriteString("OperatingSystem", caption);
            w.WriteBoolean("Packaged", Packaging.IsPackaged());
            w.WriteBoolean("Elevated", Environment.IsPrivilegedProcess);
            bool? scoping = RestoreEvents.ScopingCompletedSince(DateTime.UtcNow.AddDays(-1));
            if (scoping is null) w.WriteNull("ScopingEventsLast24h"); else w.WriteBoolean("ScopingEventsLast24h", scoping.Value);
        });
        return ExitOk;
    }

    private static string? Option(string[] args, string name)
    {
        for (int i = 1; i < args.Length - 1; i++)
            if (string.Equals(args[i], name, StringComparison.OrdinalIgnoreCase)) return args[i + 1];
        return null;
    }

    private static string Win32Message(long code)
    {
        try { return new Win32Exception((int)code).Message.TrimEnd('.', ' '); } catch { return "errore " + code; }
    }

    private static int Fail(string command, int exitCode, string code, string message, long status = 0)
    {
        Write(w =>
        {
            w.WriteBoolean("Ok", false);
            w.WriteString("Command", command);
            w.WriteString("Code", code);
            w.WriteNumber("Status", status);
            w.WriteString("Message", message);
        });
        return exitCode;
    }

    private static void Write(Action<Utf8JsonWriter> body)
    {
        using var stream = new MemoryStream();
        using (var w = new Utf8JsonWriter(stream))
        {
            w.WriteStartObject();
            body(w);
            w.WriteEndObject();
        }
        Console.Out.WriteLine(Encoding.UTF8.GetString(stream.ToArray()));
        Console.Out.Flush();
    }
}

internal static class ComSecurity
{
    private const int RPC_E_TOO_LATE = unchecked((int)0x80010119);
    private const uint RPC_C_AUTHN_LEVEL_PKT_PRIVACY = 6, RPC_C_IMP_LEVEL_IMPERSONATE = 3, EOAC_DYNAMIC_CLOAKING = 0x40;

    [DllImport("ole32.dll")] private static extern int CoInitializeEx(IntPtr reserved, uint coInit);
    [DllImport("ole32.dll")]
    private static extern int CoInitializeSecurity(IntPtr securityDescriptor, int authServices, IntPtr authServicesList, IntPtr reserved1,
        uint authnLevel, uint impLevel, IntPtr authList, uint capabilities, IntPtr reserved3);

    // Come nell'esempio Microsoft per SRSetRestorePoint: COM inizializzato e sicurezza con impersonazione,
    // impostata prima di qualsiasi chiamata COM del processo. RPC_E_TOO_LATE qui non dovrebbe mai capitare.
    public static int Initialize()
    {
        int hr = CoInitializeEx(IntPtr.Zero, 0 /* COINIT_MULTITHREADED */);
        if (hr < 0 && hr != unchecked((int)0x80010106) /* RPC_E_CHANGED_MODE */) return hr;
        hr = CoInitializeSecurity(IntPtr.Zero, -1, IntPtr.Zero, IntPtr.Zero, RPC_C_AUTHN_LEVEL_PKT_PRIVACY,
            RPC_C_IMP_LEVEL_IMPERSONATE, IntPtr.Zero, EOAC_DYNAMIC_CLOAKING, IntPtr.Zero);
        return hr == RPC_E_TOO_LATE ? hr : (hr < 0 ? hr : 0);
    }
}

internal static class SrClient
{
    private const int BeginSystemChange = 100, EndSystemChange = 101, ModifySettings = 12, ApplicationInstall = 0;

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode, Pack = 1)]
    private struct RestorePointInfo
    {
        public int dwEventType;
        public int dwRestorePtType;
        public long llSequenceNumber;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 256)] public string szDescription;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 1)]
    private struct StateMgrStatus
    {
        public uint nStatus;
        public long llSequenceNumber;
    }

    [DllImport("srclient.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool SRSetRestorePointW(ref RestorePointInfo info, out StateMgrStatus status);

    public readonly record struct Result(bool Ok, uint Status, long Sequence);

    public static Result Begin(string description)
    {
        var info = new RestorePointInfo { dwEventType = BeginSystemChange, dwRestorePtType = ModifySettings, llSequenceNumber = 0, szDescription = description };
        bool ok = SRSetRestorePointW(ref info, out StateMgrStatus status);
        return new Result(ok && status.nStatus == 0, status.nStatus, status.llSequenceNumber);
    }

    public static Result End(long sequence, string description)
    {
        var info = new RestorePointInfo { dwEventType = EndSystemChange, dwRestorePtType = ApplicationInstall, llSequenceNumber = sequence, szDescription = description };
        bool ok = SRSetRestorePointW(ref info, out StateMgrStatus status);
        return new Result(ok && status.nStatus == 0, status.nStatus, sequence);
    }
}

// Registro eventi Application (wevtapi, nessun pacchetto NuGet): l'analisi della copia shadow del nuovo punto
// e conclusa quando Microsoft-Windows-System-Restore scrive 8301/8302 ("Scoping completed").
internal static class RestoreEvents
{
    private const int EvtQueryChannelPath = 0x1, ErrorNoMoreItems = 259;

    [DllImport("wevtapi.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern IntPtr EvtQuery(IntPtr session, string path, string query, int flags);

    [DllImport("wevtapi.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool EvtNext(IntPtr resultSet, int eventsSize, [Out] IntPtr[] events, int timeout, int flags, out int returned);

    [DllImport("wevtapi.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool EvtClose(IntPtr handle);

    /// <returns>true se l'analisi risulta completata, false se non ancora, null se il registro non e leggibile.</returns>
    public static bool? ScopingCompletedSince(DateTime sinceUtc)
    {
        string query = "*[System[Provider[@Name='Microsoft-Windows-System-Restore'] and (EventID=8301 or EventID=8302) and " +
                       "TimeCreated[@SystemTime>='" + sinceUtc.ToString("yyyy-MM-ddTHH:mm:ss.fffZ", System.Globalization.CultureInfo.InvariantCulture) + "']]]";
        IntPtr results = EvtQuery(IntPtr.Zero, "Application", query, EvtQueryChannelPath);
        if (results == IntPtr.Zero) return null;
        try
        {
            var events = new IntPtr[1];
            if (EvtNext(results, 1, events, 0, 0, out int returned) && returned > 0)
            {
                EvtClose(events[0]);
                return true;
            }
            return Marshal.GetLastWin32Error() == ErrorNoMoreItems ? false : null;
        }
        finally { EvtClose(results); }
    }
}

internal static class Packaging
{
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    private static extern int GetCurrentPackageFullName(ref int length, StringBuilder? name);

    public static bool IsPackaged()
    {
        int length = 0;
        return GetCurrentPackageFullName(ref length, null) != 15700; // APPMODEL_ERROR_NO_PACKAGE
    }
}

// Lettura WMI con le interfacce COM native (nessun pacchetto NuGet): IWbemLocator -> IWbemServices.ExecQuery.
internal static class Wmi
{
    public sealed record RestorePoint(long Sequence, string Description, string CreationTime);

    private const int WBEM_FLAG_RETURN_IMMEDIATELY = 0x10, WBEM_FLAG_FORWARD_ONLY = 0x20, WBEM_INFINITE = -1;

    [ComImport, Guid("4590f811-1d3a-11d0-891f-00aa004b2e24")]
    private class WbemLocatorClass { }

    [ComImport, Guid("dc12a687-737f-11cf-884d-00aa004b2e24"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IWbemLocator
    {
        [PreserveSig]
        int ConnectServer([MarshalAs(UnmanagedType.BStr)] string networkResource, [MarshalAs(UnmanagedType.BStr)] string? user,
            [MarshalAs(UnmanagedType.BStr)] string? password, [MarshalAs(UnmanagedType.BStr)] string? locale, int securityFlags,
            [MarshalAs(UnmanagedType.BStr)] string? authority, IntPtr context, [MarshalAs(UnmanagedType.Interface)] out IWbemServices services);
    }

    [ComImport, Guid("9556dc99-828c-11cf-a37e-00aa003240c7"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IWbemServices
    {
        // OpenNamespace ... CreateInstanceEnumAsync: 17 metodi prima di ExecQuery (ordine di wbemcli.h).
        void _VtblGap1_17();
        [PreserveSig]
        int ExecQuery([MarshalAs(UnmanagedType.BStr)] string language, [MarshalAs(UnmanagedType.BStr)] string query, int flags,
            IntPtr context, [MarshalAs(UnmanagedType.Interface)] out IEnumWbemClassObject enumerator);
    }

    [ComImport, Guid("027947e1-d731-11ce-a357-000000000001"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IEnumWbemClassObject
    {
        [PreserveSig] int Reset();
        [PreserveSig]
        int Next(int timeout, uint count, [MarshalAs(UnmanagedType.Interface)] out IWbemClassObject? obj, out uint returned);
    }

    [ComImport, Guid("dc12a681-737f-11cf-884d-00aa004b2e24"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IWbemClassObject
    {
        void _VtblGap1_1(); // GetQualifierSet
        [PreserveSig]
        int Get([MarshalAs(UnmanagedType.LPWStr)] string name, int flags, out object? value, out int type, out int flavor);
    }

    private static IEnumerable<IWbemClassObject> Query(string ns, string wql)
    {
        var locator = (IWbemLocator)new WbemLocatorClass();
        int hr = locator.ConnectServer(ns, null, null, null, 0, null, IntPtr.Zero, out IWbemServices services);
        if (hr < 0) throw new COMException($"connessione a {ns} non riuscita: {Describe(hr)}", hr);
        hr = services.ExecQuery("WQL", wql, WBEM_FLAG_RETURN_IMMEDIATELY | WBEM_FLAG_FORWARD_ONLY, IntPtr.Zero, out IEnumWbemClassObject items);
        if (hr < 0) throw new COMException($"interrogazione {ns} non riuscita: {Describe(hr)}", hr);
        while (true)
        {
            hr = items.Next(WBEM_INFINITE, 1, out IWbemClassObject? obj, out uint returned);
            if (hr < 0) throw new COMException($"lettura {ns} non riuscita: {Describe(hr)}", hr);
            if (returned == 0 || obj is null) yield break;
            yield return obj;
        }
    }

    private static object? Get(IWbemClassObject obj, string name)
    {
        int hr = obj.Get(name, 0, out object? value, out _, out _);
        return hr < 0 ? null : value;
    }

    public static List<RestorePoint> ReadRestorePoints()
    {
        var result = new List<RestorePoint>();
        foreach (var obj in Query(@"root\default", "SELECT SequenceNumber, Description, CreationTime FROM SystemRestore"))
        {
            long sequence = Convert.ToInt64(Get(obj, "SequenceNumber") ?? 0L);
            result.Add(new RestorePoint(sequence, Convert.ToString(Get(obj, "Description")) ?? string.Empty, Convert.ToString(Get(obj, "CreationTime")) ?? string.Empty));
        }
        return result;
    }

    public static string ReadOperatingSystemCaption()
    {
        foreach (var obj in Query(@"root\cimv2", "SELECT Caption FROM Win32_OperatingSystem"))
            return Convert.ToString(Get(obj, "Caption")) ?? string.Empty;
        return string.Empty;
    }

    private static string Describe(int hr) => hr switch
    {
        unchecked((int)0x80070005) => "accesso negato (serve un processo da amministratore non impacchettato)",
        unchecked((int)0x80041003) => "accesso negato da WMI (WBEM_E_ACCESS_DENIED)",
        unchecked((int)0x8004100E) => "spazio dei nomi WMI non trovato",
        _ => $"HRESULT 0x{hr:X8}"
    };
}
